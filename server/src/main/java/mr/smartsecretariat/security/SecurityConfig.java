package mr.smartsecretariat.security;

import jakarta.servlet.DispatcherType;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import mr.smartsecretariat.common.ErrorHandler;
import mr.smartsecretariat.common.ServerSettings;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.HttpMethod;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.security.authorization.AuthorizationDecision;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.core.userdetails.UserDetailsService;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.security.web.csrf.CookieCsrfTokenRepository;
import tools.jackson.databind.json.JsonMapper;

/**
 * First barrier: which kind of account may reach which address. The second,
 * finer one (which office, which person, which state) is in each action.
 */
@Configuration
class SecurityConfig {
  private final JsonMapper json;

  SecurityConfig(JsonMapper json) {
    this.json = json;
  }

  @Bean
  SecurityFilterChain api(
      HttpSecurity http, Sessions sessions, SessionCookie cookie, ServerSettings settings)
      throws Exception {
    var csrf = CookieCsrfTokenRepository.withHttpOnlyFalse();
    csrf.setCookieCustomizer(c -> c.secure(settings.secureCookies()).sameSite("Strict").path("/"));

    http.sessionManagement(s -> s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
        .csrf(
            c ->
                c.spa()
                    .csrfTokenRepository(csrf)
                    // These set no cookie and need a secret in the body, or a bearer token.
                    .ignoringRequestMatchers("/api/auth/token", "/api/auth/device/**")
                    .ignoringRequestMatchers(SessionFilter::hasBearer))
        .addFilterBefore(
            new SessionFilter(sessions, cookie), UsernamePasswordAuthenticationFilter.class)
        .formLogin(f -> f.disable())
        .httpBasic(b -> b.disable())
        .logout(l -> l.disable())
        .requestCache(r -> r.disable())
        .headers(
            h ->
                h.contentSecurityPolicy(
                    p ->
                        p.policyDirectives(
                            "default-src 'self'; img-src 'self' data: blob:; style-src 'self'"
                                + " 'unsafe-inline'; object-src 'none'; base-uri 'none';"
                                + " frame-ancestors 'none'; form-action 'self'")))
        .exceptionHandling(
            e ->
                e.authenticationEntryPoint(
                        (q, r, x) -> refuse(r, HttpStatus.UNAUTHORIZED, "signed-out"))
                    .accessDeniedHandler(
                        (q, r, x) ->
                            refuse(
                                r,
                                HttpStatus.FORBIDDEN,
                                x instanceof org.springframework.security.web.csrf.CsrfException
                                    ? "csrf"
                                    : "not-authorized")))
        .authorizeHttpRequests(
            a ->
                a.dispatcherTypeMatchers(DispatcherType.ERROR)
                    .permitAll()
                    .requestMatchers(
                        HttpMethod.POST,
                        "/api/auth/login",
                        "/api/auth/token",
                        "/api/auth/device/enrol",
                        "/api/auth/device/sign-in")
                    .permitAll()
                    .requestMatchers("/actuator/health")
                    .permitAll()
                    .requestMatchers("/api/accounts/**", "/api/audit/**", "/api/grants/**")
                    .hasRole(Role.superAdmin.name())
                    // All the lobby's TV may reach.
                    .requestMatchers(
                        "/api/auth/**", "/api/live", "/api/wall", "/api/devices/heartbeat")
                    .authenticated()
                    .requestMatchers(HttpMethod.GET, "/api/settings", "/api/files/*")
                    .authenticated()
                    .requestMatchers("/api/**")
                    .access(
                        (who, q) ->
                            new AuthorizationDecision(
                                who.get().getPrincipal() instanceof User u
                                    && u.role() != Role.wallScreen))
                    .anyRequest()
                    .denyAll());
    return http.build();
  }

  /** Sign-in is ours alone: no default user, no generated password. */
  @Bean
  UserDetailsService noDefaultUsers() {
    return name -> {
      throw new UsernameNotFoundException(name);
    };
  }

  private void refuse(HttpServletResponse r, HttpStatus status, String code) throws IOException {
    r.setStatus(status.value());
    r.setContentType(MediaType.APPLICATION_PROBLEM_JSON_VALUE);
    r.setCharacterEncoding("UTF-8");
    r.getWriter().write(json.writeValueAsString(ErrorHandler.problem(status, code)));
  }
}
