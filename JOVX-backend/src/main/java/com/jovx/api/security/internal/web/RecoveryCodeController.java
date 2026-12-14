package com.jovx.api.security.internal.web;

import com.jovx.api.security.api.IssuedRecoveryCode;
import com.jovx.api.security.internal.recovery.PinRecoveryService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.media.Content;
import io.swagger.v3.oas.annotations.media.Schema;
import io.swagger.v3.oas.annotations.responses.ApiResponse;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

/** The member's recovery code. The reset route is public: it is for someone who cannot sign in. */
@RestController @Profile("local-postgres")
public class RecoveryCodeController {
    /** The shared error schema, registered by the OpenAPI configuration. */
    private static final String API_ERROR="#/components/schemas/ApiError";
    private final PinRecoveryService recovery;
    public RecoveryCodeController(PinRecoveryService recovery){this.recovery=recovery;}

    @PostMapping("/api/v1/member/recovery-code/rotation") @PreAuthorize("hasRole('MEMBER')")
    @Operation(summary="Issue a new recovery code for the signed-in member",deprecated=true,
        description="Kept for app versions from before the recovery code was printed with the card; current apps"
            +" do not call it, because it retires the printed code. Retires any earlier code and returns the new one once. After a lost answer call it again."
            +" 400 CURRENT_PIN_INCORRECT or INVALID_REQUEST; 423 ACCOUNT_LOCKED (wrong PINs count toward the login"
            +" lockout); 401 INVALID_CREDENTIALS when the session ended during the call; 429 RATE_LIMITED after "
            +"5 calls by one member within an hour.")
    @ApiResponse(responseCode="200",description="OK",useReturnTypeSchema=true)
    @ApiResponse(responseCode="423",description="ACCOUNT_LOCKED, with Retry-After",
        content=@Content(mediaType="application/json",schema=@Schema(ref=API_ERROR)))
    @ApiResponse(responseCode="429",description="RATE_LIMITED, with Retry-After",
        content=@Content(mediaType="application/json",schema=@Schema(ref=API_ERROR)))
    public IssuedRecoveryCode rotateRecoveryCode(JwtAuthenticationToken actor,@Valid @RequestBody RotateRecoveryCodeRequest body){
        return recovery.rotate(UUID.fromString(actor.getName()),UUID.fromString(actor.getToken().getClaimAsString("sid")),body.currentPin());
    }

    @PostMapping("/api/v1/auth/pin-reset")
    @Operation(summary="Reset a forgotten member PIN with the recovery code",
        description="Public and rate limited. username is the phone or member number. On success every session"
            +" ends and the recovery code stays valid: it is the one printed with the card. recoveryCode in the"
            +" answer repeats that same code for app versions that expect one; new clients ignore it."
            +" 400 INVALID_RECOVERY for every refusal (unknown account, wrong or"
            +" missing code, account that cannot recover, recovery paused after repeated attempts);"
            +" 400 PIN_TOO_WEAK when the new PIN is too easy to guess (answered after the code was checked and the"
            +" attempt counted, and the same whether the code was right, so it says nothing about the code; the PIN"
            +" is not changed); 400 INVALID_REQUEST for a malformed body or PIN; 503 RECOVERY_BUSY, with Retry-After, when too"
            +" many resets are being checked at once.")
    @ApiResponse(responseCode="200",description="OK",useReturnTypeSchema=true)
    @ApiResponse(responseCode="413",description="REQUEST_TOO_LARGE: over 4 KB",
        content=@Content(mediaType="application/json",schema=@Schema(ref=API_ERROR)))
    @ApiResponse(responseCode="429",description="RATE_LIMITED, with Retry-After",
        content=@Content(mediaType="application/json",schema=@Schema(ref=API_ERROR)))
    @ApiResponse(responseCode="503",description="RECOVERY_BUSY, AUTH_UNAVAILABLE or SERVICE_UNAVAILABLE",
        content=@Content(mediaType="application/json",schema=@Schema(ref=API_ERROR)))
    public IssuedRecoveryCode recoverPin(@Valid @RequestBody RecoverPinRequest body,HttpServletRequest request){
        // The same address the request limiter counts; forwarding headers are not trusted here.
        return recovery.reset(body.username(),body.recoveryCode(),body.newPin(),request.getRemoteAddr());
    }

    public record RotateRecoveryCodeRequest(@NotNull @Pattern(regexp="[0-9]{6}") String currentPin){
        @Override public String toString(){return "RotateRecoveryCodeRequest[redacted]";}
    }
    public record RecoverPinRequest(@NotBlank @Size(max=64) String username,@NotBlank @Size(max=64) String recoveryCode,
        @NotNull @Pattern(regexp="[0-9]{6}") String newPin){
        @Override public String toString(){return "RecoverPinRequest[redacted]";}
    }
}
