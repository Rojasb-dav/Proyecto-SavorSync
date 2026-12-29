package co.edu.umb.foodies.backend.security.config;

import co.edu.umb.foodies.backend.security.RestSecurityErrors;
import co.edu.umb.foodies.backend.security.jwt.JwtAuthenticationFilter;
import lombok.RequiredArgsConstructor;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.web.servlet.FilterRegistrationBean;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import java.net.URI;
import java.util.Arrays;
import java.util.List;

@Configuration
@org.springframework.boot.autoconfigure.condition.ConditionalOnWebApplication(type =
        org.springframework.boot.autoconfigure.condition.ConditionalOnWebApplication.Type.SERVLET)
@RequiredArgsConstructor
public class SecurityConfig {

    private final JwtAuthenticationFilter jwtAuthenticationFilter;
    private final RestSecurityErrors securityErrors;

    @Bean
    public FilterRegistrationBean<JwtAuthenticationFilter> jwtFilterServletRegistration() {
        var registration = new FilterRegistrationBean<>(jwtAuthenticationFilter);
        registration.setEnabled(false);
        return registration;
    }

    @Bean
    public CorsConfigurationSource corsConfigurationSource(
            @Value("${app.cors.allowed-origins:http://localhost:8080,http://127.0.0.1:8080}") String allowedOrigins) {
        CorsConfiguration cfg = new CorsConfiguration();
        var origins = Arrays.stream(allowedOrigins.split(","))
                .map(String::trim)
                .filter(origin -> !origin.isBlank())
                .toList();
        if (origins.stream().anyMatch(origin -> !isExplicitOrigin(origin))) {
            throw new IllegalArgumentException("CORS origins must be exact HTTP(S) origins without paths or wildcards.");
        }
        cfg.setAllowedOrigins(origins);
        cfg.setAllowedMethods(List.of("GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"));
        cfg.setAllowedHeaders(List.of("Authorization", "Content-Type", "X-Platform", "Accept", "Origin"));
        cfg.setExposedHeaders(List.of("Authorization"));
        cfg.setAllowCredentials(true);
        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/**", cfg);
        return source;
    }

    private static boolean isExplicitOrigin(String origin) {
        try {
            URI uri = URI.create(origin);
            return ("https".equals(uri.getScheme()) || "http".equals(uri.getScheme()))
                    && uri.getHost() != null
                    && uri.getRawUserInfo() == null
                    && uri.getRawPath().isEmpty()
                    && uri.getRawQuery() == null
                    && uri.getRawFragment() == null;
        } catch (IllegalArgumentException invalidOrigin) {
            return false;
        }
    }

    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        http
            .cors(cors -> {})
            .csrf(AbstractHttpConfigurer::disable)
            .sessionManagement(session -> session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .exceptionHandling(exceptions -> exceptions
                .authenticationEntryPoint(securityErrors)
                .accessDeniedHandler(securityErrors)
            )
            .authorizeHttpRequests(auth -> auth
                .requestMatchers(HttpMethod.OPTIONS, "/**").permitAll()
                .requestMatchers(HttpMethod.GET, "/actuator/health").permitAll()
                .requestMatchers(HttpMethod.GET, "/api/v1/sync")
                        .hasAnyRole("FOODIE","RESTAURANT_ADMIN","MODERADOR","ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.POST, "/api/v1/sync/ticket")
                        .hasAnyRole("FOODIE","RESTAURANT_ADMIN","MODERADOR","ADMIN_SISTEMA")
                .requestMatchers("/api/v1/team/**").hasRole("FOODIE")
                .requestMatchers("/api/v1/social/**").hasRole("FOODIE")
                .requestMatchers("/api/v1/business/**").hasRole("RESTAURANT_ADMIN")
                .requestMatchers(HttpMethod.PUT, "/api/v1/staff/sanctions/*/lift").hasRole("ADMIN_SISTEMA")
                        .requestMatchers("/api/v1/staff/**").hasAnyRole("ADMIN_SISTEMA","MODERADOR")
                .requestMatchers("/api/v1/personnel/**").hasRole("ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.GET,"/api/v1/pqrs/*/history").hasAnyRole("FOODIE","MODERADOR","ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.GET,"/api/v1/restaurants/*/details").permitAll()
                .requestMatchers(HttpMethod.POST,"/api/v1/restaurants/*/visit").permitAll()
                .requestMatchers(HttpMethod.POST,"/api/v1/restaurants/*/menu/*/view").hasRole("FOODIE")
                .requestMatchers(HttpMethod.POST,
                        "/api/v1/auth/register",
                        "/api/v1/auth/login",
                        "/api/v1/auth/email/verification",
                        "/api/v1/auth/email/verify",
                        "/api/v1/auth/forgot-password",
                        "/api/v1/auth/reset-password").permitAll()
                .requestMatchers(HttpMethod.GET,
                        "/api/v1/posts",
                        "/api/v1/posts/user/*",
                        "/api/v1/posts/*/comments",
                        "/api/v1/restaurants",
                        "/api/v1/restaurants/*",
                        "/api/v1/restaurants/*/menu", "/api/v1/restaurants/*/promotions",
                        "/api/v1/users/*",
                        "/api/v1/users/username/*").permitAll()
                .requestMatchers(HttpMethod.GET, "/api/v1/favorites", "/api/v1/suggestions").hasRole("FOODIE")
                        .requestMatchers(HttpMethod.PUT, "/api/v1/favorites/*", "/api/v1/posts/*").hasRole("FOODIE")
                        .requestMatchers(HttpMethod.DELETE, "/api/v1/favorites/*", "/api/v1/posts/*/comments/*").hasRole("FOODIE")
                        .requestMatchers(HttpMethod.POST, "/api/v1/reports", "/api/v1/users/me/deactivate").hasRole("FOODIE")
                        .requestMatchers(HttpMethod.GET, "/api/v1/users")
                        .hasAnyRole("MODERADOR", "ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.GET, "/api/v1/reservations")
                        .hasAnyRole("FOODIE", "RESTAURANT_ADMIN")
                .requestMatchers(HttpMethod.PUT, "/api/v1/inbox/preferences")
                        .hasAnyRole("FOODIE","RESTAURANT_ADMIN","MODERADOR","ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.PUT, "/api/v1/inbox/devices/*").hasAnyRole("FOODIE","RESTAURANT_ADMIN")
                .requestMatchers(HttpMethod.DELETE, "/api/v1/inbox/devices/*").hasAnyRole("FOODIE","RESTAURANT_ADMIN")
                .requestMatchers(HttpMethod.GET, "/api/v1/notifications", "/api/v1/inbox/preferences")
                        .hasAnyRole("FOODIE","RESTAURANT_ADMIN","MODERADOR","ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.GET, "/api/v1/pqrs")
                        .hasAnyRole("FOODIE", "MODERADOR", "ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.GET, "/api/v1/auth/me")
                        .hasAnyRole("FOODIE", "RESTAURANT_ADMIN", "MODERADOR", "ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.POST, "/api/v1/auth/logout")
                        .hasAnyRole("FOODIE", "RESTAURANT_ADMIN", "MODERADOR", "ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.POST, "/api/v1/posts", "/api/v1/posts/*/comments",
                        "/api/v1/posts/*/like", "/api/v1/follows/*")
                        .hasRole("FOODIE")
                .requestMatchers(HttpMethod.DELETE, "/api/v1/posts/*", "/api/v1/follows/*")
                        .hasRole("FOODIE")
                .requestMatchers(HttpMethod.POST, "/api/v1/files/upload")
                        .hasAnyRole("FOODIE", "RESTAURANT_ADMIN")
                .requestMatchers(HttpMethod.PUT, "/api/v1/users/*", "/api/v1/users/*/avatar")
                        .hasAnyRole("FOODIE", "RESTAURANT_ADMIN")
                .requestMatchers(HttpMethod.PUT, "/api/v1/users/*/status", "/api/v1/users/*/toggle-active")
                        .hasAnyRole("MODERADOR", "ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.DELETE, "/api/v1/users/*").hasRole("ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.POST, "/api/v1/restaurants", "/api/v1/restaurants/*/menu")
                        .hasRole("RESTAURANT_ADMIN")
                .requestMatchers(HttpMethod.PUT, "/api/v1/restaurants/*")
                        .hasRole("RESTAURANT_ADMIN")
                .requestMatchers(HttpMethod.PUT, "/api/v1/restaurants/*/menu/*")
                        .hasRole("RESTAURANT_ADMIN")
                .requestMatchers(HttpMethod.DELETE, "/api/v1/restaurants/*/menu/*")
                        .hasRole("RESTAURANT_ADMIN")
                .requestMatchers(HttpMethod.PUT, "/api/v1/restaurants/*/status")
                        .hasAnyRole("MODERADOR", "ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.DELETE, "/api/v1/restaurants/*")
                        .hasAnyRole("RESTAURANT_ADMIN", "ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.POST, "/api/v1/reservations").hasRole("FOODIE")
                .requestMatchers(HttpMethod.PUT, "/api/v1/reservations/*").hasAnyRole("FOODIE", "RESTAURANT_ADMIN")
                .requestMatchers(HttpMethod.POST, "/api/v1/pqrs").hasRole("FOODIE")
                .requestMatchers(HttpMethod.PUT, "/api/v1/pqrs/*")
                        .hasAnyRole("MODERADOR", "ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.POST, "/api/v1/notifications").hasRole("ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.PUT, "/api/v1/notifications/*/read", "/api/v1/notifications/read-all")
                        .hasAnyRole("FOODIE","RESTAURANT_ADMIN","MODERADOR","ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.DELETE, "/api/v1/notifications/*","/api/v1/notifications")
                        .hasAnyRole("FOODIE","RESTAURANT_ADMIN","MODERADOR","ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.POST, "/api/v1/auth/moderators").hasRole("ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.POST, "/api/v1/auth/restaurant-admin/requests/*/approve")
                        .hasRole("ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.POST, "/api/v1/auth/restaurant-recovery/requests/*/approve",
                        "/api/v1/auth/restaurant-recovery/requests/*/reject")
                        .hasAnyRole("MODERADOR", "ADMIN_SISTEMA")
                .requestMatchers(HttpMethod.POST, "/api/v1/auth/restaurant-admin/request").hasRole("FOODIE")
                .requestMatchers("/error").permitAll()
                .anyRequest().denyAll()
            )
            .addFilterBefore(jwtAuthenticationFilter, UsernamePasswordAuthenticationFilter.class);
        return http.build();
    }
}