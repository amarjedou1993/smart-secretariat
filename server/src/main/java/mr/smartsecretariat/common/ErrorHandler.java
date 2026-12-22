package mr.smartsecretariat.common;

import java.util.List;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.http.HttpStatusCode;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.context.request.WebRequest;
import org.springframework.web.servlet.mvc.method.annotation.ResponseEntityExceptionHandler;

/** Every error leaves as application/problem+json with a stable {@code code}. */
@RestControllerAdvice
public class ErrorHandler extends ResponseEntityExceptionHandler {
  private static final Logger log = LoggerFactory.getLogger(ErrorHandler.class);

  public static ProblemDetail problem(HttpStatusCode status, String code) {
    var p = ProblemDetail.forStatus(status);
    p.setProperty("code", code);
    return p;
  }

  @ExceptionHandler
  ResponseEntity<ProblemDetail> refused(ApiException e) {
    return ResponseEntity.status(e.status()).body(problem(e.status(), e.code()));
  }

  @ExceptionHandler
  ResponseEntity<ProblemDetail> conflict(DataIntegrityViolationException e) {
    log.info("Refused by the database: {}", e.getMostSpecificCause().getMessage());
    return ResponseEntity.status(HttpStatus.CONFLICT)
        .body(problem(HttpStatus.CONFLICT, "conflict"));
  }

  @ExceptionHandler
  ResponseEntity<ProblemDetail> unexpected(Exception e) throws Exception {
    // Spring Security turns this one into a 403 itself.
    if (e instanceof AccessDeniedException) throw e;
    log.error("Unexpected error", e);
    return ResponseEntity.internalServerError()
        .body(problem(HttpStatus.INTERNAL_SERVER_ERROR, "failed"));
  }

  @Override
  protected ResponseEntity<Object> handleMethodArgumentNotValid(
      MethodArgumentNotValidException e, HttpHeaders h, HttpStatusCode s, WebRequest r) {
    var p = problem(HttpStatus.BAD_REQUEST, "invalid");
    List<String> fields =
        e.getBindingResult().getFieldErrors().stream().map(f -> f.getField()).distinct().toList();
    p.setProperty("fields", fields);
    return ResponseEntity.badRequest().body(p);
  }

  @Override
  protected ResponseEntity<Object> handleExceptionInternal(
      Exception e, Object body, HttpHeaders headers, HttpStatusCode status, WebRequest r) {
    var code = status.value() == 404 ? "not-found" : "invalid";
    return ResponseEntity.status(status).headers(headers).body(problem(status, code));
  }
}
