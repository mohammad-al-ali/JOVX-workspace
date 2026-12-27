package com.jovx.api.security.internal.web;

import com.jovx.api.common.ApiError;
import com.jovx.api.security.api.WeakPinException;
import com.jovx.api.security.internal.sessions.AuthFailure;
import com.jovx.api.security.internal.accounts.InternationalPhone;
import org.springframework.context.annotation.Profile;
import org.springframework.dao.*;
import org.springframework.http.*;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.authentication.AuthenticationServiceException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.converter.HttpMessageNotReadableException;

@RestControllerAdvice
@Profile("local-postgres")
public class ApiErrors {
    @ExceptionHandler(AuthFailure.class) ResponseEntity<ApiError> auth(AuthFailure ex){return error(ex.status(),ex.code(),ex.retrySeconds());}
    /** A new PIN on the owner's weak list; raised by the creation policy on every path that sets a PIN. */
    @ExceptionHandler(WeakPinException.class)
    ResponseEntity<ApiError> weakPin(){return error(400,WeakPinException.CODE,0);}
    @ExceptionHandler(InternationalPhone.InvalidPhoneNumber.class)
    ResponseEntity<ApiError> phone(){return error(400,"INVALID_PHONE_NUMBER",0);}
    @ExceptionHandler({MethodArgumentNotValidException.class,HttpMessageNotReadableException.class,IllegalArgumentException.class})
    ResponseEntity<ApiError> input(Exception ex){return error(400,"INVALID_REQUEST",0);}
    @ExceptionHandler(DuplicateKeyException.class) ResponseEntity<ApiError> duplicate(){return error(409,"CONFLICT",0);}
    @ExceptionHandler({DataAccessException.class,AuthenticationServiceException.class})
    ResponseEntity<ApiError> database(Exception ex,jakarta.servlet.http.HttpServletRequest request){DatabaseFailures.log(request,ex);return error(503,"SERVICE_UNAVAILABLE",0);}
    @ExceptionHandler(AccessDeniedException.class) ResponseEntity<ApiError> denied(){return error(403,"FORBIDDEN",0);}
    /** The only place a business failure kind becomes an HTTP status. */
    @ExceptionHandler(com.jovx.api.common.DomainException.class)
    ResponseEntity<ApiError> business(com.jovx.api.common.DomainException ex){return error(status(ex.kind()),ex.code(),ex.retryAfterSeconds());}
    static int status(com.jovx.api.common.DomainException.Kind kind){
        return switch(kind){
            case INVALID -> 400; case FORBIDDEN -> 403; case NOT_FOUND -> 404; case CONFLICT -> 409;
            case RATE_LIMITED -> 429;
            case UPSTREAM_FAILED -> 502; case UNAVAILABLE -> 503;
        };
    }
    /** The servlet multipart ceiling; every multipart endpoint takes one image. Raised before any controller runs. */
    @ExceptionHandler(org.springframework.web.multipart.MaxUploadSizeExceededException.class)
    ResponseEntity<ApiError> uploadTooLarge(){return error(413,"IMAGE_TOO_LARGE",0);}
    /** Controllers may still reject malformed transport input (e.g. an unknown path value). */
    @ExceptionHandler(ResponseStatusException.class) ResponseEntity<ApiError> transport(ResponseStatusException ex){
        return error(ex.getStatusCode().value(),ex.getReason()==null?"REQUEST_FAILED":ex.getReason(),0);
    }
    private static ResponseEntity<ApiError> error(int status,String code,long retry){
        var builder=ResponseEntity.status(status).cacheControl(CacheControl.noStore());
        if(retry>0)builder.header("Retry-After",Long.toString(retry));
        return builder.body(new ApiError(code,status));
    }
}
