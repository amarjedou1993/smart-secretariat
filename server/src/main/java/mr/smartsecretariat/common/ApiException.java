package mr.smartsecretariat.common;

import org.springframework.http.HttpStatus;

/** A refusal the apps can explain: {@code code} is stable, they translate it. */
public class ApiException extends RuntimeException {
  private final HttpStatus status;
  private final String code;

  public ApiException(HttpStatus status, String code) {
    super(code);
    this.status = status;
    this.code = code;
  }

  public HttpStatus status() {
    return status;
  }

  public String code() {
    return code;
  }

  public static ApiException invalid(String code) {
    return new ApiException(HttpStatus.BAD_REQUEST, code);
  }

  public static ApiException unauthorized(String code) {
    return new ApiException(HttpStatus.UNAUTHORIZED, code);
  }

  public static ApiException forbidden() {
    return new ApiException(HttpStatus.FORBIDDEN, "not-authorized");
  }

  public static ApiException notFound() {
    return new ApiException(HttpStatus.NOT_FOUND, "not-found");
  }

  /** The record is no longer in a state that allows this action. */
  public static ApiException wrongState() {
    return new ApiException(HttpStatus.CONFLICT, "wrong-state");
  }

  /** Someone else changed the record since it was read. */
  public static ApiException stale() {
    return new ApiException(HttpStatus.CONFLICT, "stale");
  }

  public static ApiException tooMany() {
    return new ApiException(HttpStatus.TOO_MANY_REQUESTS, "locked");
  }
}
