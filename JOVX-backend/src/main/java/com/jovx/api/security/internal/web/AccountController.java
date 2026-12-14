package com.jovx.api.security.internal.web;

import com.jovx.api.security.internal.sessions.AuthSessionService;
import io.swagger.v3.oas.annotations.Operation;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

/**
 * Own-PIN change. Approved for a member, a PARTNER and a family account; employees' PINs stay
 * owning-Partner-only. A member who forgot the PIN resets it with the recovery code instead.
 */
@RestController @Profile("local-postgres")
public class AccountController {
    private final AuthSessionService sessions;
    public AccountController(AuthSessionService sessions){this.sessions=sessions;}
    @PutMapping("/api/v1/account/pin") @ResponseStatus(HttpStatus.NO_CONTENT) @PreAuthorize("hasRole('MEMBER') or hasRole('PARTNER') or hasRole('FAMILY_MEMBER')")
    @Operation(summary="Change the signed-in account's own PIN",
        description="For a member, a partner and a family account. Checks the current PIN, stores the new one and"
            +" ends every session of the account, this one included: sign in again with the new PIN."
            +" 400 CURRENT_PIN_INCORRECT, PIN_UNCHANGED, PIN_TOO_WEAK (the new PIN is too easy to guess; it is"
            +" answered after the current PIN was checked and counted, and the same whether that PIN was right),"
            +" INVALID_PIN or INVALID_REQUEST; 423 ACCOUNT_LOCKED,"
            +" with Retry-After (wrong current PINs count toward the login lockout); 403 FORBIDDEN for other roles.")
    public void changePin(JwtAuthenticationToken actor,@Valid @RequestBody PinChange body){
        sessions.changeOwnPin(UUID.fromString(actor.getName()),UUID.fromString(actor.getToken().getClaimAsString("sid")),body.currentPin(),body.newPin());
    }
    public record PinChange(@NotNull @Pattern(regexp="[0-9]{6}") String currentPin,@NotNull @Pattern(regexp="[0-9]{6}") String newPin){
        @Override public String toString(){return "PinChange[redacted]";}
    }
}
