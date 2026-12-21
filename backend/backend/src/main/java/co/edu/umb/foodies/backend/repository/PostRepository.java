package co.edu.umb.foodies.backend.repository;

import co.edu.umb.foodies.backend.model.Post;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface PostRepository extends JpaRepository<Post, String> {
    @Query("""
            select p from Post p join fetch p.user author left join fetch p.images
            where p.deletedAt is null and author.isActive = true and author.emailVerified = true
              and ((p.isPublic = true and p.status = :publicStatus
                    and (author.privateAccount=false or exists (select f.id from Follow f
                    where f.followed=author and f.follower.id=:viewerId))) or author.id = :viewerId)
              and (:authorId is null or author.id = :authorId)
            order by p.createdAt desc
            """)
    List<Post> findVisibleFeed(String authorId, String viewerId, Post.PostStatus publicStatus);


    @Query(value = """
            SELECT p.id FROM publicaciones p JOIN clientes c ON c.id=p.cliente_id
            LEFT JOIN restaurantes r ON r.id=p.restaurante_id AND r.estado='activo'
            WHERE p.deleted_at IS NULL AND c.is_active=1 AND c.email_verified=1
              AND p.es_publica=1 AND p.estado='publicada'
              AND (c.private_account=0 OR c.id=:viewer OR EXISTS
                 (SELECT 1 FROM seguidores s WHERE s.seguidor_id=:viewer AND s.seguido_id=c.id))
            ORDER BY EXISTS (SELECT 1 FROM seguidores f WHERE f.seguidor_id=:viewer AND f.seguido_id=p.cliente_id) DESC,
                     EXISTS (SELECT 1 FROM cliente_restaurante_favorito f
                             WHERE f.cliente_id=:viewer AND f.restaurante_id=p.restaurante_id) DESC,
                     CASE WHEN :lat IS NOT NULL AND :lng IS NOT NULL THEN
                     COALESCE(POW(r.latitud-:lat,2)+POW((r.longitud-:lng)*COS(RADIANS(:lat)),2),1e8) ELSE 0 END,
                     p.created_at DESC,p.id DESC LIMIT 20 OFFSET :offsetRows
            """, nativeQuery = true)
    List<String> feedIds(String viewer, long offsetRows, Double lat, Double lng);

    @org.springframework.data.jpa.repository.Modifying
    @Query(value="""
          INSERT INTO revisiones_publicacion(publicacion_id,contenido,calificacion,fotos)
          SELECT p.id,p.contenido,p.calificacion,COALESCE((SELECT JSON_ARRAYAGG(
             JSON_OBJECT('url',i.url,'orden',i.orden,'asset',i.cloudinary_id))
             FROM imagenes_publicacion i WHERE i.publicacion_id=p.id),JSON_ARRAY())
          FROM publicaciones p WHERE p.id=:id AND p.deleted_at IS NULL
          """, nativeQuery=true)
    int snapshot(String id);

    @Query("""
            select p from Post p join fetch p.user author left join fetch p.images
            where p.id in :ids and p.deletedAt is null and author.isActive=true
            and author.emailVerified=true and p.isPublic=true and p.status=:status
            """)
    List<Post> loadPublicPage(List<String> ids, Post.PostStatus status);

    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select p from Post p where p.id = :id")
    Optional<Post> findByIdForUpdate(String id);

    @Query("""
            select count(p) from Post p
            where p.id = :postId and p.deletedAt is null
              and p.user.isActive = true
              and p.user.emailVerified = true
              and ((p.isPublic = true and p.status = :publicStatus
                    and (p.user.privateAccount=false or exists (select f.id from Follow f
                    where f.followed=p.user and f.follower.id=:viewerId))) or p.user.id = :viewerId)
            """)
    long countVisiblePost(@Param("postId") String postId, @Param("viewerId") String viewerId,
                          @Param("publicStatus") Post.PostStatus publicStatus);
}
