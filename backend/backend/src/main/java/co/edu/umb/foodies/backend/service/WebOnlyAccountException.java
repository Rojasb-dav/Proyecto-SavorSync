package co.edu.umb.foodies.backend.service;

import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

/** La aplicación móvil solo admite cuentas foodie. */
public class WebOnlyAccountException extends ResponseStatusException {
    public static final String MESSAGE = "Esta cuenta se usa desde la aplicación web de SavorSync.";

    public WebOnlyAccountException() {
        super(HttpStatus.FORBIDDEN, MESSAGE);
    }
}
