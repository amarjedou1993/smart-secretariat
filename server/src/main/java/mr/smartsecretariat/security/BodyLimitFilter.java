package mr.smartsecretariat.security;

import jakarta.servlet.FilterChain;
import jakarta.servlet.ServletException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import org.springframework.core.Ordered;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;
import org.springframework.web.filter.OncePerRequestFilter;

/** Refuses oversized requests before reading them (pictures have their own limit). */
@Component
@Order(Ordered.HIGHEST_PRECEDENCE)
class BodyLimitFilter extends OncePerRequestFilter {
  private static final long LIMIT = 512 * 1024;

  @Override
  protected void doFilterInternal(
      HttpServletRequest request, HttpServletResponse response, FilterChain chain)
      throws ServletException, IOException {
    var type = request.getContentType();
    var picture =
        request.getRequestURI().equals("/api/files")
            && type != null
            && type.startsWith("multipart/form-data");
    if (request.getHeader("Transfer-Encoding") != null) {
      // Its size is unknown; none of the apps sends such a request.
      response.setStatus(HttpServletResponse.SC_LENGTH_REQUIRED);
    } else if (!picture && request.getContentLengthLong() > LIMIT) {
      response.setStatus(HttpServletResponse.SC_REQUEST_ENTITY_TOO_LARGE);
    } else {
      chain.doFilter(request, response);
    }
  }
}
