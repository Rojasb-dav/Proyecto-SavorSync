package co.edu.umb.foodies.backend.service;

import org.springframework.http.HttpStatus;
import org.springframework.web.server.ResponseStatusException;

public final class BookingFailure extends ResponseStatusException {
    public final String code;
    public final Long available;
    public BookingFailure(HttpStatus status,String code,String message){this(status,code,message,null);}
    public BookingFailure(HttpStatus status,String code,String message,Long available){
        super(status,message);
        this.code=code;
        this.available=available;
    }
}
