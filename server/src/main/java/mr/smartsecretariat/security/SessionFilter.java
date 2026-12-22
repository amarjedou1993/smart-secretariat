package mr.smartsecretariat.security;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.Cookie;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.util.List;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.filter.OncePerRequestFilter;

/** Recognises the session: a cookie in the browser, a bearer token in the Android app. */
class SessionFilter extends OncePerRequestFilter {
  private final Sessions sessions;
  private final SessionCookie cookie;

  SessionFilter(Sessions sessions, SessionCookie cookie) {
    this.sessions = sessions;
    this.cookie = cookie;
  }

  /** Requests with a bearer token cannot be forged by another site: no CSRF check. */
  static boolean hasBearer(HttpServletRequest request) {
    var h = request.getHeader("Authorization");
    return h != null && h.startsWith("Bearer ");
  }

  @Override
  protected void doFilterInternal(
      HttpServletRequest request, HttpServletResponse response, FilterChain chain)
      throws ServletException, IOException {
    var token = token(request);
    if (token != null && token.length() < 200) {
      sessions
          .find(token)
          .ifPresent(
              user -> {
                sessions.touch(user.sessionId());
                var authentication =
                    UsernamePasswordAuthenticationToken.authenticated(
                        user,
                        null,
                        List.of(new SimpleGrantedAuthority("ROLE_" + user.role().name())));
                var context = SecurityContextHolder.createEmptyContext();
                context.setAuthentication(authentication);
                SecurityContextHolder.setContext(context);
              });
    }
    chain.doFilter(request, response);
  }

  /** A bearer header wins and the cookie is then ignored, so that a request
   * that skips the CSRF check can never act with the cookie's session. */
  private String token(HttpServletRequest request) {
    if (hasBearer(request)) return request.getHeader("Authorization").substring(7);
    if (request.getCookies() == null) return null;
    for (Cookie c : request.getCookies()) {
      if (c.getName().equals(cookie.name())) return c.getValue();
    }
    return null;
  }
}
