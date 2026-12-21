package co.edu.umb.foodies.backend.security;

import co.edu.umb.foodies.backend.controller.*;
import co.edu.umb.foodies.backend.dto.PostDTO;
import co.edu.umb.foodies.backend.dto.response.UserResponse;
import co.edu.umb.foodies.backend.model.Restaurant;
import co.edu.umb.foodies.backend.repository.*;
import co.edu.umb.foodies.backend.security.config.SecurityConfig;
import co.edu.umb.foodies.backend.security.jwt.JwtAuthenticationFilter;
import co.edu.umb.foodies.backend.security.jwt.JwtUtil;
import co.edu.umb.foodies.backend.service.UserService;
import co.edu.umb.foodies.backend.service.PostService;
import co.edu.umb.foodies.backend.service.ReservationService;
import co.edu.umb.foodies.backend.service.CloudinaryAssetRegistry;
import co.edu.umb.foodies.backend.service.CloudinaryService;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.Mockito.*;
import static org.springframework.security.test.web.servlet.request.SecurityMockMvcRequestPostProcessors.user;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;

@WebMvcTest(controllers = {UserController.class, ReservationController.class, RestaurantController.class,
        PqrsController.class, NotificationController.class, PostController.class, FileController.class},
        properties = "app.cors.allowed-origins=https://app.example.test, https://preview.example.test")
@Import({SecurityConfig.class, JwtAuthenticationFilter.class, RestSecurityErrors.class, ReservationService.class})
class AuthorizationMvcTest {

    @Autowired private MockMvc mvc;

    @MockitoBean private UserService userService;
    @MockitoBean private ClientSessionRepository sessions;
    @MockitoBean private EmployeeSessionRepository employeeSessions;
    @MockitoBean private JwtUtil jwtUtil;
    @MockitoBean private UserRepository users;
    @MockitoBean private EmployeeRepository employeeRepository;
    @MockitoBean private ReservationRepository reservations;
    @MockitoBean private RestaurantScheduleRepository restaurantSchedules;
    @MockitoBean private RestaurantRepository restaurants;
    @MockitoBean private MenuItemRepository menu;
    @MockitoBean private PqrsRepository pqrs;
    @MockitoBean private NotificationRepository notifications;
    @MockitoBean private org.springframework.jdbc.core.JdbcTemplate jdbc;
    @MockitoBean private co.edu.umb.foodies.backend.service.DeliveryEvents delivery;
    @MockitoBean private PostRepository posts;
    @MockitoBean private CommentRepository comments;
    @MockitoBean private PostService postService;
    @MockitoBean private CloudinaryService cloudinary;
    @MockitoBean private CloudinaryAssetRegistry assetRegistry;
    @MockitoBean private RestaurantImageRepository restaurantImageRepository;

    @Test
    void preflightAllowsExactOriginsAndExpectedMethodsAndHeaders() throws Exception {
        for (String origin : List.of("https://app.example.test", "https://preview.example.test")) {
            for (String method : List.of("GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS")) {
                mvc.perform(options("/api/v1/auth/me")
                                .header("Origin", origin)
                                .header("Access-Control-Request-Method", method)
                                .header("Access-Control-Request-Headers", "Authorization, Content-Type, X-Platform"))
                        .andExpect(status().isOk())
                        .andExpect(header().string("Access-Control-Allow-Origin", origin))
                        .andExpect(header().string("Access-Control-Allow-Credentials", "true"))
                        .andExpect(header().string("Access-Control-Allow-Methods", org.hamcrest.Matchers.containsString(method)))
                        .andExpect(header().string("Access-Control-Allow-Headers", org.hamcrest.Matchers.allOf(
                                org.hamcrest.Matchers.containsString("Authorization"),
                                org.hamcrest.Matchers.containsString("Content-Type"),
                                org.hamcrest.Matchers.containsString("X-Platform"))))
                        .andExpect(header().stringValues("Vary", org.hamcrest.Matchers.hasItem("Origin")));
            }
        }
    }

    @Test
    void preflightRejectsUnconfiguredOriginMethodAndHeaders() throws Exception {
        for (String origin : List.of("https://other.example.test", "https://preview.example.test.evil.test", "null")) {
            mvc.perform(options("/api/v1/auth/me").header("Origin", origin)
                            .header("Access-Control-Request-Method", "GET"))
                    .andExpect(status().isForbidden())
                    .andExpect(header().doesNotExist("Access-Control-Allow-Origin"));
        }
        mvc.perform(options("/api/v1/auth/me").header("Origin", "https://preview.example.test")
                        .header("Access-Control-Request-Method", "TRACE"))
                .andExpect(status().isForbidden());
        mvc.perform(options("/api/v1/auth/me").header("Origin", "https://preview.example.test")
                        .header("Access-Control-Request-Method", "POST")
                        .header("Access-Control-Request-Headers", "X-Unapproved"))
                .andExpect(status().isForbidden());
    }

    @Test
    void rejectsWildcardAndNonOriginConfiguration() {
        var securityConfig = new SecurityConfig(null, null);
        for (String origin : List.of("*", "https://*.example.test", "https://app.example.test/path", "null")) {
            assertThatThrownBy(() -> securityConfig.corsConfigurationSource(origin))
                    .isInstanceOf(IllegalArgumentException.class);
        }
    }

    @Test
    void profileContactIsOnlyReturnedToItsOwner() throws Exception {
        when(userService.getById(eq("owner"), anyString())).thenAnswer(call -> {
            String viewerId = call.getArgument(1);
            boolean isOwner = "owner".equals(viewerId);
            return UserResponse.builder()
                .id("owner").email(isOwner ? "owner@example.test" : null).phone(isOwner ? "123" : null).build();
        });
        mvc.perform(get("/api/v1/users/owner").with(user("another").roles("FOODIE")))
                .andExpect(status().isOk()).andExpect(jsonPath("$.email").doesNotExist())
                .andExpect(jsonPath("$.phone").doesNotExist());
        mvc.perform(get("/api/v1/users/owner").with(user("owner").roles("FOODIE")))
                .andExpect(status().isOk()).andExpect(jsonPath("$.email").value("owner@example.test"));
    }

    @Test
    void postsUseAuthenticatedAuthorAndUploadsRequireAuthentication() throws Exception {
        mvc.perform(post("/api/v1/files/upload")).andExpect(status().isUnauthorized());
        mvc.perform(post("/api/v1/posts").with(user("author").roles("FOODIE"))
                        .contentType(MediaType.APPLICATION_JSON).content("{\"userId\":\"other\"}"))
                .andExpect(status().isCreated());
        verify(postService).createPost(any(PostDTO.class), eq("author"));
        verifyNoInteractions(cloudinary);
    }

    @Test
    void pqrsIsPrivateAndUsesTheCurrentAccount() throws Exception {
        mvc.perform(get("/api/v1/pqrs")).andExpect(status().isUnauthorized());
        mvc.perform(get("/api/v1/pqrs").param("userId", "another")
                        .with(user("owner").roles("FOODIE"))).andExpect(status().isForbidden());
        when(pqrs.findByClienteId("owner")).thenReturn(List.of());
        mvc.perform(get("/api/v1/pqrs").with(user("owner").roles("FOODIE")))
                .andExpect(status().isOk());
        verify(pqrs).findByClienteId("owner");
        verify(pqrs, never()).findAll();
    }

    @Test
    void governanceAndPqrsWritesRejectUnprivilegedRoles() throws Exception {
        mvc.perform(put("/api/v1/users/another/status").with(user("customer").roles("FOODIE")))
                .andExpect(status().isForbidden());
        mvc.perform(delete("/api/v1/users/another").with(user("moderator").roles("MODERADOR")))
                .andExpect(status().isForbidden());
        mvc.perform(put("/api/v1/pqrs/case").with(user("customer").roles("FOODIE"))
                        .contentType(MediaType.APPLICATION_JSON).content("{}"))
                .andExpect(status().isForbidden());
        verifyNoInteractions(userService, pqrs);
    }

    @Test
    void restaurantQueriesAndMenuWritesRequireOwnership() throws Exception {
        Restaurant other = Restaurant.builder().id("restaurant").ownerId("actual-owner").build();
        when(restaurants.findById("restaurant")).thenReturn(Optional.of(other));
        when(users.findByIdForUpdate("unrelated-admin")).thenReturn(Optional.of(co.edu.umb.foodies.backend.model.User.builder()
                .id("unrelated-admin").role(co.edu.umb.foodies.backend.model.User.Role.restaurant_admin)
                .isActive(true).emailVerified(true).build()));
        when(restaurants.findByIdForUpdate("restaurant")).thenReturn(Optional.of(other));
        mvc.perform(get("/api/v1/reservations").param("restaurantId", "restaurant")
                        .with(user("unrelated-admin").roles("RESTAURANT_ADMIN"))).andExpect(status().isForbidden());
        mvc.perform(post("/api/v1/restaurants/restaurant/menu").with(user("unrelated-admin").roles("RESTAURANT_ADMIN"))
                        .contentType(MediaType.APPLICATION_JSON).content("{}")).andExpect(status().isForbidden());
        mvc.perform(put("/api/v1/restaurants/restaurant/status").with(user("customer").roles("FOODIE"))
                        .contentType(MediaType.APPLICATION_JSON).content("{}")).andExpect(status().isForbidden());
        when(reservations.findByRestaurantId("restaurant")).thenReturn(List.of());
        mvc.perform(get("/api/v1/reservations").param("restaurantId", "restaurant")
                        .with(user("actual-owner").roles("RESTAURANT_ADMIN"))).andExpect(status().isOk());
        verify(reservations).findByRestaurantId("restaurant");
        verifyNoInteractions(menu);
    }

    @Test
    void customerReservationsUseTheAuthenticatedAccount() throws Exception {
        mvc.perform(get("/api/v1/reservations").param("userId", "another")
                        .with(user("customer").roles("FOODIE"))).andExpect(status().isForbidden());
        when(reservations.findByClienteId("customer")).thenReturn(List.of());
        mvc.perform(get("/api/v1/reservations").with(user("customer").roles("FOODIE")))
                .andExpect(status().isOk());
        verify(reservations).findByClienteId("customer");
        verifyNoMoreInteractions(reservations);
    }

    @Test
    void notificationsCannotBeReadOrMutatedByAnotherAccount() throws Exception {
        when(notifications.findByIdAndClienteId("notice", "another")).thenReturn(Optional.empty());
        mvc.perform(get("/api/v1/notifications").param("userId", "owner")
                        .with(user("another").roles("FOODIE"))).andExpect(status().isForbidden());
        mvc.perform(put("/api/v1/notifications/notice/read").with(user("another").roles("FOODIE")))
                .andExpect(status().isNotFound());
        mvc.perform(delete("/api/v1/notifications/notice").with(user("another").roles("FOODIE")))
                .andExpect(status().isNotFound());
        mvc.perform(post("/api/v1/notifications").with(user("another").roles("FOODIE"))
                        .contentType(MediaType.APPLICATION_JSON).content("{}")).andExpect(status().isForbidden());
        verify(notifications, times(2)).findByIdAndClienteId("notice", "another");
        verifyNoMoreInteractions(notifications);
    }

    @Test
    void internalAndUnverifiedAccountsCannotUseFoodieSocialWrites() throws Exception {
        for (String role : List.of("RESTAURANT_ADMIN", "MODERADOR", "ADMIN_SISTEMA", "UNVERIFIED")) {
            mvc.perform(post("/api/v1/posts").with(user("actor").roles(role))
                            .contentType(MediaType.APPLICATION_JSON).content("{}"))
                    .andExpect(status().isForbidden());
            mvc.perform(post("/api/v1/posts/post/comments").with(user("actor").roles(role))
                            .contentType(MediaType.APPLICATION_JSON).content("{}"))
                    .andExpect(status().isForbidden());
            mvc.perform(post("/api/v1/posts/post/like").with(user("actor").roles(role)))
                    .andExpect(status().isForbidden());
            mvc.perform(post("/api/v1/follows/target").with(user("actor").roles(role)))
                    .andExpect(status().isForbidden());
        }
        verifyNoInteractions(postService);
    }

    @Test
    void publicMenuReadsRequireAnApprovedRestaurant() throws Exception {
        when(restaurants.findById("approved")).thenReturn(Optional.of(Restaurant.builder()
                .id("approved").status(Restaurant.RestaurantStatus.activo).build()));
        when(restaurants.findById("pending")).thenReturn(Optional.of(Restaurant.builder()
                .id("pending").status(Restaurant.RestaurantStatus.pendiente).build()));
        when(menu.findByRestaurantId("approved")).thenReturn(List.of());

        mvc.perform(get("/api/v1/restaurants/approved/menu"))
                .andExpect(status().isOk()).andExpect(jsonPath("$").isArray());
        mvc.perform(get("/api/v1/restaurants/pending/menu"))
                .andExpect(status().isNotFound());
        verify(menu).findByRestaurantId("approved");
        verify(menu, never()).findByRestaurantId("pending");
    }
}
