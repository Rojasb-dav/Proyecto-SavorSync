package co.edu.umb.foodies.backend.service;

import co.edu.umb.foodies.backend.dto.PostDTO;
import co.edu.umb.foodies.backend.dto.CommentDTO;
import co.edu.umb.foodies.backend.model.Comment;
import co.edu.umb.foodies.backend.repository.CommentRepository;
import co.edu.umb.foodies.backend.model.Like;
import co.edu.umb.foodies.backend.model.Notification;
import co.edu.umb.foodies.backend.model.Post;
import co.edu.umb.foodies.backend.model.PostImage;
import co.edu.umb.foodies.backend.model.Restaurant;
import co.edu.umb.foodies.backend.model.User;
import co.edu.umb.foodies.backend.repository.LikeRepository;
import co.edu.umb.foodies.backend.repository.NotificationRepository;
import co.edu.umb.foodies.backend.repository.PostRepository;
import co.edu.umb.foodies.backend.repository.RestaurantRepository;
import co.edu.umb.foodies.backend.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.Set;
import java.util.UUID;
import static java.util.stream.Collectors.toMap;

@Service
@RequiredArgsConstructor
public class PostService {

    private final PostRepository postRepository;
    private final UserRepository userRepository;
    private final RestaurantRepository restaurantRepository;
    private final NotificationRepository notificationRepository;
    private final LikeRepository likeRepository;
    private final CloudinaryAssetRegistry assetRegistry;
    private final CommentRepository comments;
    private final DeliveryEvents delivery;
    private final org.springframework.jdbc.core.JdbcTemplate db;

    private void published(Post post, User user, Restaurant restaurant){
        if(restaurant!=null && !user.isPrivateAccount()) {
            delivery.queue(DeliveryEvents.Kind.REVIEW,restaurant.getOwnerId(),post.getId());
            notificationRepository.save(Notification.builder().clienteId(restaurant.getOwnerId())
                .type(Notification.NotificationType.respuesta_resena).resource("post").resourceId(post.getId())
                .title("Nueva reseña").body("Consulta la nueva reseña en tu establecimiento.").build());
        }
        for(String viewer:db.queryForList("""
            SELECT c.id FROM seguidores s JOIN clientes c ON c.id=s.seguidor_id
            WHERE s.seguido_id=? AND c.is_active AND c.email_verified AND c.rol='foodie'
            """,String.class,user.getId())){
            notificationRepository.save(Notification.builder().clienteId(viewer).resource("post").resourceId(post.getId())
                .type(Notification.NotificationType.seguidor).title("Nueva publicación")
                .body("Hay una novedad en tu feed de seguidos.").build());
            delivery.queue(DeliveryEvents.Kind.PUBLICATION,viewer,post.getId());
        }
    }

    @Transactional(readOnly = true)
    public List<PostDTO> getAllPosts(String currentUserId) {
        return readFeed(null, currentUserId);
    }

    @Transactional(readOnly = true)
    public List<PostDTO> getUserPosts(String userId, String currentUserId) {
        if (!userRepository.existsById(userId)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Usuario no encontrado");
        }
        return readFeed(userId, currentUserId);
    }

    private List<PostDTO> readFeed(String authorId, String viewerId) {
        List<Post> posts = postRepository.findVisibleFeed(authorId, viewerId, Post.PostStatus.publicada);
        return mapPosts(posts, viewerId);
    }

    @Transactional(readOnly = true)
    public List<PostDTO> page(String viewer,int page) { return page(viewer,page,null,null); }

    @Transactional(readOnly=true)
    public List<PostDTO> page(String viewer, int page, Double lat, Double lng) {
        if ((lat==null)!=(lng==null) || lat!=null && (!(Math.abs(lat)<=90) || !(Math.abs(lng)<=180)))
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        if (page < 0) throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        List<String> ids = postRepository.feedIds(viewer, 20L * page, lat, lng);
        if (ids.isEmpty()) return List.of();
        List<Post> rows = postRepository.loadPublicPage(ids, Post.PostStatus.publicada);
        rows.sort(java.util.Comparator.comparingInt(p -> ids.indexOf(p.getId())));
        return mapPosts(rows, viewer);
    }

    private List<PostDTO> mapPosts(List<Post> posts, String viewerId) {
        if (posts.isEmpty()) return List.of();

        List<String> restaurantIds = posts.stream().map(Post::getRestaurantId)
                .filter(Objects::nonNull).distinct().toList();
        Map<String, Restaurant> restaurants = restaurantRepository.findAllById(restaurantIds).stream()
                .filter(PostService::isPublicRestaurant)
                .collect(toMap(Restaurant::getId, restaurant -> restaurant));
        Set<String> likedPostIds = viewerId == null ? Set.of() : Set.copyOf(likeRepository.findLikedPostIds(
                viewerId, posts.stream().map(Post::getId).toList()));
        List<String> postsWithoutCount = posts.stream().filter(post -> post.getLikesCount() == null)
                .map(Post::getId).toList();
        Map<String, Long> counts = postsWithoutCount.isEmpty() ? Map.of() :
                likeRepository.countByPostIds(postsWithoutCount).stream()
                        .collect(toMap(LikeRepository.PostLikeCount::getPostId, LikeRepository.PostLikeCount::getTotal));

        return posts.stream().map(post -> {
            int likes = post.getLikesCount() != null
                    ? post.getLikesCount() : counts.getOrDefault(post.getId(), 0L).intValue();
            Restaurant restaurant = post.getRestaurantId() == null ? null : restaurants.get(post.getRestaurantId());
            return toDTO(post, restaurant, likes, likedPostIds.contains(post.getId()));
        }).toList();
    }

    @Transactional
    public PostDTO createPost(PostDTO dto, String targetUserId) {
        if (targetUserId == null || targetUserId.isBlank()) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Debes iniciar sesión");
        }
        User user = requireFoodieForUpdate(targetUserId);
        String attempt = attemptId(dto.getId());
        if (attempt != null) {
            Post previous = postRepository.findById(attempt).orElse(null);
            if (previous != null) {
                if (!user.getId().equals(previous.getUser().getId()) || previous.getDeletedAt() != null) {
                    throw new ResponseStatusException(HttpStatus.CONFLICT, "Este intento de publicación ya no está disponible.");
                }
                return mapPosts(List.of(previous), user.getId()).get(0);
            }
        }
        String restaurantId = resolveRestaurantId(dto);

        if (dto.getContent() == null || dto.getContent().isBlank() || dto.getContent().length() > 500) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Escribe entre 1 y 500 caracteres.");
        }
        boolean draft = "borrador".equals(dto.getStatus());
        Double rating = dto.getRating();
        if (rating != null && (!Double.isFinite(rating) || rating < 1 || rating > 5 || rating != Math.rint(rating))) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "La calificación debe ser un entero de 1 a 5");
        }

        Post post = Post.builder()
                .id(attempt == null ? UUID.randomUUID().toString() : attempt)
                .user(user)
                .restaurantId(restaurantId)
                .contenido(dto.getContent().trim())
                .rating(dto.getRating() != null ? dto.getRating() : 5.0)
                .status(draft ? Post.PostStatus.borrador : Post.PostStatus.publicada)
                .isPublic(!draft)
                .likesCount(0)
                .commentsCount(0)
                .createdAt(LocalDateTime.now())
                .updatedAt(LocalDateTime.now())
                .build();

        List<String> urls = dto.getImageUrls() != null ? dto.getImageUrls()
                : dto.getImageUrl() == null || dto.getImageUrl().isBlank() ? List.of() : List.of(dto.getImageUrl());
        if (urls.size() > 5 || urls.stream().anyMatch(url -> url == null || url.isBlank() || url.length() > 500)
                || urls.stream().distinct().count() != urls.size()) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Selecciona hasta cinco imágenes diferentes.");
        }
        post.setImages(new ArrayList<>());
        for (String url : urls) {
            post.getImages().add(PostImage.builder().id(UUID.randomUUID().toString())
                    .postId(post.getId()).post(post).clientId(user.getId()).url(url)
                    .orderIndex(post.getImages().size()).createdAt(LocalDateTime.now()).build());
        }
        try {
            post = postRepository.saveAndFlush(post);
        } catch (org.springframework.dao.DataIntegrityViolationException collision) {
            // Dos cuentas no comparten bloqueo: la llave primaria decide si usan el mismo identificador.
            if (attempt == null) throw collision;
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Este intento de publicación ya no está disponible.");
        }
        for (String url : urls) {
            if (!assetRegistry.attachIfOwned("client", user.getId(), url, "post", post.getId())) {
                throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Imagen no disponible para esta cuenta.");
            }
        }

        Restaurant restaurant = restaurantId == null ? null :
                restaurantRepository.findById(restaurantId).filter(PostService::isPublicRestaurant).orElse(null);
        if(!draft) published(post,user,restaurant);
        return toDTO(post, restaurant, 0, false);
    }

    /** Identificador que el cliente genera una vez por intento y repite al reintentar. */
    private static String attemptId(String value) {
        if (value == null || value.isBlank()) return null;
        try {
            String id = UUID.fromString(value).toString();
            if (id.equalsIgnoreCase(value)) return id;
        } catch (IllegalArgumentException invalid) {
            // Misma respuesta que un UUID abreviado.
        }
        throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Identificador de intento no válido.");
    }

    private String resolveRestaurantId(PostDTO dto) {
        if (dto.getRestaurantId() != null && !dto.getRestaurantId().isBlank()) {
            return restaurantRepository.findByIdForUpdate(dto.getRestaurantId())
                    .filter(restaurant -> restaurant.getStatus() == Restaurant.RestaurantStatus.activo
                            && restaurant.getDeactivatedAt() == null)
                    .map(Restaurant::getId)
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND,
                            "Restaurante no encontrado o no disponible"));
        }
        if (dto.getRestaurantName() == null) return null;
        List<String> candidates = restaurantRepository.findActiveIdsByNameForUpdate(dto.getRestaurantName());
        return candidates.size() == 1 ? candidates.get(0) : null;
    }

    @Transactional(readOnly = true)
    public List<CommentDTO> getComments(String postId, String viewerId) {
        requireVisiblePost(postId, viewerId);
        return comments.findActiveWithAuthor(postId).stream()
                .map(row -> CommentDTO.from(row.getComment(), row.getAuthor()))
                .toList();
    }

    private void requireVisiblePost(String postId, String viewerId) {
        if (postRepository.countVisiblePost(postId, viewerId, Post.PostStatus.publicada) == 0) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Publicación no encontrada");
        }
    }

    private User requireFoodieForUpdate(String userId) {
        return userRepository.findByIdForUpdate(userId)
                .filter(user -> user.getRole() == User.Role.foodie && Boolean.TRUE.equals(user.getIsActive())
                        && Boolean.TRUE.equals(user.getEmailVerified()))
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.FORBIDDEN,
                        "Esta operación está disponible para cuentas Foodie verificadas."));
    }

    private boolean canView(Post post, String viewerId) {
        if (post.getDeletedAt() != null) return false;
        User author = post.getUser();
        if (author == null || !Boolean.TRUE.equals(author.getIsActive())
                || !Boolean.TRUE.equals(author.getEmailVerified())) {
            return false;
        }
        return (Boolean.TRUE.equals(post.getIsPublic()) && post.getStatus() == Post.PostStatus.publicada
                && (!author.isPrivateAccount() || postRepository.countVisiblePost(post.getId(), viewerId, Post.PostStatus.publicada)>0))
                || (viewerId != null && viewerId.equals(author.getId()));
    }

    @Transactional
    public void toggleLike(String postId, String userId) {
        User user = requireFoodieForUpdate(userId);
        Post post = lockVisiblePost(postId, userId);

        boolean exists = likeRepository.findIdForUpdate(postId, userId).isPresent();
        if (exists) {
            likeRepository.deleteByPostIdAndClienteId(postId, userId);
        } else {
            Like like = Like.builder()
                    .id(UUID.randomUUID().toString())
                    .postId(postId)
                    .clienteId(userId)
                    .createdAt(LocalDateTime.now())
                    .build();
            likeRepository.save(like);

            if (!post.getUser().getId().equals(userId)) {
                delivery.queue(DeliveryEvents.Kind.LIKE,post.getUser().getId(),post.getId());
                notifyAuthor(post, Notification.NotificationType.like, "Nuevo Me Gusta en tu reseña",
                        "@" + user.getUsername() + " le ha dado Me Gusta a tu reseña.");
            }
        }
        // The post lock serializes deltas, independently of the transaction's read snapshot.
        int previous = post.getLikesCount() == null ? 0 : post.getLikesCount();
        post.setLikesCount(exists ? Math.max(0, previous - 1) : previous + 1);
    }

    @Transactional
    public CommentDTO addComment(String postId, String userId, String content, String parentId) {
        if (content.isBlank() || content.length() > 200) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "El comentario debe contener entre 1 y 200 caracteres.");
        }
        User author = requireFoodieForUpdate(userId);
        Post post = lockVisiblePost(postId, userId);
        String ancestor = parentId;
        for (int level=1; ancestor!=null; level++) {
            if (level>2) throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Máximo dos niveles de respuesta.");
            Comment parent=comments.findById(ancestor)
                    .filter(c -> postId.equals(c.getPostId()) && "activo".equals(c.getStatus()))
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.BAD_REQUEST, "Comentario no disponible."));
            ancestor=parent.getParentId();
        }

        Comment saved = comments.save(Comment.builder()
                .id(UUID.randomUUID().toString())
                .postId(postId)
                .clienteId(author.getId())
                .parentId(parentId)
                .content(content)
                .status("activo")
                .createdAt(LocalDateTime.now())
                .updatedAt(LocalDateTime.now())
                .build());
        post.setCommentsCount((post.getCommentsCount() == null ? 0 : post.getCommentsCount()) + 1);
        if (!post.getUser().getId().equals(userId)) {
            delivery.queue(DeliveryEvents.Kind.COMMENT,post.getUser().getId(),post.getId());
            notifyAuthor(post, Notification.NotificationType.comentario, "Nuevo comentario en tu reseña",
                    "@" + author.getUsername() + " comentó: \"" + content + "\"");
        }
        return CommentDTO.from(saved, author);
    }

    @Transactional
    public void removeComment(String postId, String id, String actor) {
        requireFoodieForUpdate(actor);
        Post post = lockVisiblePost(postId, actor);
        Comment comment = comments.findById(id).filter(c -> postId.equals(c.getPostId())
                && "activo".equals(c.getStatus()) && actor.equals(c.getClienteId()))
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
        comment.setStatus("eliminado");
        post.setCommentsCount(Math.max(0, Objects.requireNonNullElse(post.getCommentsCount(), 0) - 1));
    }

    @Transactional
    public void updateOwn(String id, String actor, PostDTO body) {
        requireFoodieForUpdate(actor);
        Post post = lockVisiblePost(id, actor);
        if (!actor.equals(post.getUser().getId()) || post.getStatus() == Post.PostStatus.en_revision)
            throw new ResponseStatusException(HttpStatus.FORBIDDEN);
        if ("oculta".equals(body.getStatus()) && post.getStatus() == Post.PostStatus.publicada) {
            // La visibilidad del autor es independiente del estado de moderación.
            post.setIsPublic(false);
            return;
        }
        if ("publicada".equals(body.getStatus()) && post.getStatus()==Post.PostStatus.publicada
                && Boolean.FALSE.equals(post.getIsPublic())) {
            post.setIsPublic(true);
            return;
        }
        if (post.getStatus() == Post.PostStatus.oculta)
            throw new ResponseStatusException(HttpStatus.FORBIDDEN);
        boolean editing = body.getContent()!=null || body.getRating()!=null || body.getImageUrls()!=null;
        if (editing && post.getStatus() != Post.PostStatus.borrador &&
                !post.getCreatedAt().plusHours(24).isAfter(LocalDateTime.now()))
            throw new ResponseStatusException(HttpStatus.CONFLICT, "El plazo de edición terminó.");
        if (editing && postRepository.snapshot(id)!=1) throw new ResponseStatusException(HttpStatus.CONFLICT);
        if (body.getRating()!=null) {
            double rating=body.getRating();
            if (!(rating>=1 && rating<=5 && rating==Math.rint(rating)))
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
            post.setRating(rating);
        }
        if (body.getImageUrls()!=null) replacePhotos(post, actor, body.getImageUrls());
        if (body.getContent() != null) {
            if (body.getContent().isBlank() || body.getContent().length() > 500)
                throw new ResponseStatusException(HttpStatus.BAD_REQUEST);

            post.setContenido(body.getContent().trim());
        }
        if ("publicada".equals(body.getStatus()) && post.getStatus() == Post.PostStatus.borrador) {
            if (post.getRestaurantId() == null ||
                    restaurantRepository.findById(post.getRestaurantId()).filter(PostService::isPublicRestaurant).isEmpty())
                throw new ResponseStatusException(HttpStatus.CONFLICT);
            post.setStatus(Post.PostStatus.publicada);
            post.setIsPublic(true);
            post.setCreatedAt(LocalDateTime.now());
            published(post,post.getUser(),restaurantRepository.findById(post.getRestaurantId()).orElseThrow());
        } else if (body.getStatus() != null || !editing) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        }
    }

    private void replacePhotos(Post post, String actor, List<String> urls) {
        if (urls.size()>5 || urls.stream().distinct().count()!=urls.size() ||
                urls.stream().anyMatch(u -> u==null || u.isBlank() || u.length()>500))
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST);
        var images = post.getImages();
        images.removeIf(image -> !urls.contains(image.getUrl()));
        for (int i=0; i<urls.size(); i++) {
            String url = urls.get(i);
            var existing = images.stream().filter(img -> url.equals(img.getUrl())).findFirst();
            if (existing.isPresent()) {
                existing.get().setOrderIndex(i);
            } else {
                if (!assetRegistry.attachIfOwned("client", actor, url, "post", post.getId()))
                    throw new ResponseStatusException(HttpStatus.FORBIDDEN);
                images.add(PostImage.builder().id(UUID.randomUUID().toString()).clientId(actor)
                        .post(post).postId(post.getId()).url(url).orderIndex(i).build());
            }
        }
    }

    private void notifyAuthor(Post post, Notification.NotificationType type, String title, String body) {
        notificationRepository.save(Notification.builder()
                .id(UUID.randomUUID().toString())
                .clienteId(post.getUser().getId()).resource("post").resourceId(post.getId())
                .type(type)
                .title(title)
                .body(body)
                .read(false)
                .channel(Notification.Channel.in_app)
                .createdAt(LocalDateTime.now())
                .build());
    }

    private Post lockVisiblePost(String postId, String viewerId) {
        return postRepository.findByIdForUpdate(postId).filter(post -> canView(post, viewerId))
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Publicación no encontrada"));
    }

    @Transactional
    public void deletePost(String postId, String userId) {
        requireFoodieForUpdate(userId);
        Post post = postRepository.findByIdForUpdate(postId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Publicación no encontrada"));

        if (!post.getUser().getId().equals(userId)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "No tienes permiso para eliminar esta publicación");
        }
        if (post.getDeletedAt() == null) {
            post.setDeletedAt(LocalDateTime.now());
            post.setIsPublic(false);
            post.setStatus(Post.PostStatus.oculta);
        }
    }

    private static boolean isPublicRestaurant(Restaurant restaurant) {
        return restaurant.getStatus() == Restaurant.RestaurantStatus.activo && restaurant.getDeactivatedAt() == null;
    }

    private static PostDTO toDTO(Post post, Restaurant rest, int likesCount, boolean likedByMe) {
        String img = post.getImages().isEmpty() ? null : post.getImages().get(0).getUrl();

        return PostDTO.builder()
                .id(post.getId())
                .userId(post.getUser() != null ? post.getUser().getId() : "")
                .username(post.getUser() != null ? post.getUser().getUsername() : "")
                .fullName(post.getUser() != null ? post.getUser().getFullName() : "")
                .userAvatarUrl(post.getUser() != null ? post.getUser().getAvatarUrl() : null)
                .restaurantId(rest != null ? rest.getId() : null)
                .restaurantName(rest != null ? rest.getName() : null)
                .restaurantAddress(rest != null ? rest.getAddress() : null)
                .content(post.getContenido())
                .rating(post.getRating())
                .imageUrl(img)
                .publicVisible(post.getIsPublic())
                .imageUrls(post.getImages().stream().map(PostImage::getUrl).toList())
                .status(post.getStatus() == null ? null : post.getStatus().name())
                .likesCount(likesCount)
                .commentsCount(post.getCommentsCount() != null ? post.getCommentsCount() : 0)
                .likedByMe(likedByMe)
                .createdAt(post.getCreatedAt())
                .build();
    }
}
