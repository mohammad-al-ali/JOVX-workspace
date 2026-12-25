package com.jovx.api.security.internal.config;

import com.jovx.api.security.api.LoginEligibility;
import com.jovx.api.security.internal.recovery.PinRecoveryService;
import com.jovx.api.security.internal.recovery.RecoveryCodes;
import com.jovx.api.security.internal.sessions.*;
import com.jovx.api.security.internal.web.ClientAddress;
import com.jovx.api.security.internal.web.DatabaseFailures;
import com.nimbusds.jose.jwk.JWKSet;
import com.nimbusds.jose.jwk.RSAKey;
import com.nimbusds.jose.jwk.source.ImmutableJWKSet;
import java.security.Signature;
import java.security.interfaces.RSAPrivateKey;
import java.security.interfaces.RSAPublicKey;
import java.time.Clock;
import java.time.Duration;
import java.util.List;
import java.util.UUID;
import javax.sql.DataSource;
import org.springframework.boot.autoconfigure.condition.ConditionalOnMissingBean;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.*;
import org.springframework.core.env.Environment;
import org.springframework.core.io.ResourceLoader;
import org.springframework.dao.DataAccessException;
import org.springframework.security.authentication.*;
import org.springframework.security.authentication.dao.DaoAuthenticationProvider;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configurers.AbstractHttpConfigurer;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.converter.RsaKeyConverters;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.oauth2.core.*;
import org.springframework.security.oauth2.jose.jws.SignatureAlgorithm;
import org.springframework.security.oauth2.jwt.*;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;

@Configuration(proxyBeanMethods=false)
@Profile("local-postgres")
@EnableMethodSecurity
@EnableConfigurationProperties({JwtSettings.class,AuthSettings.class,SessionCleanupSettings.class})
// Repeated on purpose (see KeepAliveConfiguration): SessionCleanup must not depend on another module enabling it.
@org.springframework.scheduling.annotation.EnableScheduling
public class LocalSessionSecurity {
    @Bean @ConditionalOnMissingBean(Clock.class) Clock identityClock(){return Clock.systemUTC();}
    @Bean AuthenticationManager authenticationManager(DaoAuthenticationProvider provider){return new ProviderManager(provider);}
    @Bean JwtEncoder jwtEncoder(JwtSettings settings,Environment env,ResourceLoader loader) throws Exception {
        RSAPublicKey publicKey; RSAPrivateKey privateKey;
        try(var in=settings.publicKey().getInputStream()){publicKey=RsaKeyConverters.x509().convert(in);}
        try(var in=loader.getResource(env.getRequiredProperty("jovx.security.jwt.private-key")).getInputStream()){
            privateKey=RsaKeyConverters.pkcs8().convert(in);
        }
        if(publicKey==null || privateKey==null || publicKey.getModulus().bitLength()<2048
            || !publicKey.getModulus().equals(privateKey.getModulus())) throw new IllegalArgumentException("Invalid signing key pair");
        var proof=Signature.getInstance("SHA256withRSA"); proof.initSign(privateKey); proof.update(new byte[]{1,2,3}); var signature=proof.sign();
        proof.initVerify(publicKey); proof.update(new byte[]{1,2,3});
        if(!proof.verify(signature)) throw new IllegalArgumentException("Mismatched signing keys");
        return new NimbusJwtEncoder(new ImmutableJWKSet<>(new JWKSet(new RSAKey.Builder(publicKey).privateKey(privateKey).build())));
    }
    @Bean JwtDecoder jwtDecoder(JwtSettings settings,Clock clock) throws Exception {
        RSAPublicKey key;
        try(var in=settings.publicKey().getInputStream()){key=RsaKeyConverters.x509().convert(in);}
        var decoder=NimbusJwtDecoder.withPublicKey(key).signatureAlgorithm(SignatureAlgorithm.RS256).build();
        var time=new JwtTimestampValidator(Duration.ZERO); time.setClock(clock);
        OAuth2TokenValidator<Jwt> contract = jwt -> {
            boolean valid;
            try {
                UUID.fromString(jwt.getSubject()); UUID.fromString(jwt.getClaimAsString("sid"));
                valid=jwt.getAudience().contains(settings.audience()) && jwt.getExpiresAt()!=null && jwt.getNotBefore()!=null
                    && jwt.getIssuedAt()!=null && !jwt.getIssuedAt().isAfter(clock.instant())
                    && jwt.getExpiresAt().isAfter(jwt.getIssuedAt()) && jwt.getExpiresAt().isAfter(clock.instant()) && jwt.getId()!=null
                    && "access".equals(jwt.getClaimAsString("token_use")) && jwt.getClaimAsString("role")!=null;
            } catch(RuntimeException ex){valid=false;}
            return valid ? OAuth2TokenValidatorResult.success() : OAuth2TokenValidatorResult.failure(new OAuth2Error("invalid_token"));
        };
        decoder.setJwtValidator(new DelegatingOAuth2TokenValidator<>(time,new JwtIssuerValidator(settings.issuer()),contract));
        return decoder;
    }
    @Bean AuthSessionService authSessions(DataSource source,AuthenticationManager manager,JwtEncoder signer,JwtSettings jwt,
        Clock clock,AuthSettings settings,List<LoginEligibility> policies,
        List<com.jovx.api.security.api.LoginIdentifier> identifiers,com.jovx.api.security.internal.accounts.SixDigitPinEncoder pins,
        List<com.jovx.api.security.api.SignInListener> listeners){
        return new AuthSessionService(source,manager,signer,jwt.issuer(),jwt.audience(),clock,settings,policies,identifiers,pins,listeners);
    }
    @Bean PinRecoveryService pinRecovery(DataSource source,com.jovx.api.security.api.OwnPinVerification ownPin,
        com.jovx.api.security.api.ActorAccess actors,RecoveryCodes codes,com.jovx.api.security.internal.accounts.SixDigitPinEncoder pins,
        Clock clock,AuthSettings settings,AttemptLimiter limiter,List<LoginEligibility> policies,
        List<com.jovx.api.security.api.LoginIdentifier> identifiers){
        return new PinRecoveryService(source,ownPin,actors,codes,pins,clock,settings,limiter,policies,identifiers);
    }
    /** The offline code validity is read as a plain setting, so security does not depend on the membership module. */
    @Bean SessionCleanup sessionCleanup(DataSource source,Clock clock,SessionCleanupSettings settings,
        @org.springframework.beans.factory.annotation.Value("${jovx.membership.offline-code.validity:7d}") Duration offlineValidity){
        return new SessionCleanup(source,clock,settings.retention(),offlineValidity,settings.enabled());
    }
    @Bean AttemptLimiter attemptLimiter(DataSource source,Clock clock,AuthSettings settings){return new AttemptLimiter(source,clock,settings);}
    @Bean ClientAddress clientAddress(Environment env){return new ClientAddress(env.getProperty("jovx.security.client-ip-header"));}
    @Bean SecurityFilterChain localApiSecurity(HttpSecurity http,AuthSessionService sessions,AttemptLimiter limiter,ClientAddress addresses) throws Exception {
        return http.csrf(AbstractHttpConfigurer::disable).httpBasic(AbstractHttpConfigurer::disable)
            .formLogin(AbstractHttpConfigurer::disable).logout(AbstractHttpConfigurer::disable)
            .requestCache(AbstractHttpConfigurer::disable).sessionManagement(s->s.sessionCreationPolicy(SessionCreationPolicy.STATELESS))
            .authorizeHttpRequests(a->a.dispatcherTypeMatchers(jakarta.servlet.DispatcherType.ERROR).permitAll()
                .requestMatchers("/actuator/health").permitAll()
                // The OpenAPI document only exists when springdoc is switched on (OPENAPI_ENABLED); otherwise 404.
                .requestMatchers(org.springframework.http.HttpMethod.GET,"/v3/api-docs","/v3/api-docs/**").permitAll()
                .requestMatchers(org.springframework.http.HttpMethod.POST,"/api/v1/auth/login","/api/v1/auth/refresh","/api/v1/auth/logout").permitAll()
                // Public update check: a required update may have to block before login.
                .requestMatchers(org.springframework.http.HttpMethod.GET,"/api/v1/app-updates").permitAll()
                // Guest browsing and first-PIN card claim (plan decision 44); the claim is rate limited.
                .requestMatchers(org.springframework.http.HttpMethod.GET,"/api/v1/public/partners","/api/v1/public/membership-plans","/api/v1/public/location-defaults",
                    "/api/v1/public/product-categories","/api/v1/public/products","/api/v1/public/products/by-partner","/api/v1/public/stores/*/products","/api/v1/public/images/products/*/*",
                    // Member pictures from local storage (owner approval 2026-11-25); R2 serves them directly in production.
                    "/api/v1/public/images/avatars/*/*").permitAll()
                // Home "Biggest discounts", shown to guests too (owner decision 2026-11-30).
                .requestMatchers(org.springframework.http.HttpMethod.GET,"/api/v1/public/home/top-discounts").permitAll()
                // Stores directory with partner tiers and the Home featured partners, public like the catalog (owner decision 2026-12-01).
                .requestMatchers(org.springframework.http.HttpMethod.GET,"/api/v1/public/stores","/api/v1/public/home/featured-partners").permitAll()
                // One store of that list, public like the list (the product page shows where a product is sold).
                .requestMatchers(org.springframework.http.HttpMethod.GET,"/api/v1/public/stores/*").permitAll()
                // Store categories of the member app and their icons, public like the stores list (owner decision 2026-12-04).
                .requestMatchers(org.springframework.http.HttpMethod.GET,"/api/v1/public/store-categories","/api/v1/public/images/store-categories/*/*","/api/v1/public/images/store-logos/*/*").permitAll()
                // Partner ratings with the raters' names and the reasons list, public like the stores list (owner decision 2026-12-04).
                .requestMatchers(org.springframework.http.HttpMethod.GET,"/api/v1/public/partners/*/ratings","/api/v1/public/rating-reasons").permitAll()
                // Terms and privacy policy, readable before signing in (owner approval, legal documents plan).
                .requestMatchers(org.springframework.http.HttpMethod.GET,"/api/v1/public/legal-documents/*").permitAll()
                // Ad places of the member app, shown to guests, and their view/click counts (owner decisions 2026-12-04).
                // The event route stores no personal data, counts each event id once and has a per-campaign ceiling.
                .requestMatchers(org.springframework.http.HttpMethod.GET,"/api/v1/public/ads","/api/v1/public/images/ads/*/*").permitAll()
                .requestMatchers(org.springframework.http.HttpMethod.POST,"/api/v1/public/ads/events").permitAll()
                // The administration's points store, visible to guests like the other store pages (owner decisions 2026-12-18);
                // reserving needs a MEMBER session.
                .requestMatchers(org.springframework.http.HttpMethod.GET,"/api/v1/public/rewards/products","/api/v1/public/rewards/products/*","/api/v1/public/images/rewards/*/*").permitAll()
                // The staff WhatsApp number a visitor or a family member asks about getting a card (owner decision 2026-12-19).
                .requestMatchers(org.springframework.http.HttpMethod.GET,"/api/v1/public/card-contact").permitAll()
                .requestMatchers(org.springframework.http.HttpMethod.POST,"/api/v1/member/claim").permitAll()
                // Sign-in by the scanned printed card (owner decision 2026-12-14): which screen the card opens, then the PIN.
                // Both are rate limited by AuthRequestFilter like the claim, and POST so the card code is never in a URL.
                .requestMatchers(org.springframework.http.HttpMethod.POST,"/api/v1/member/card-state","/api/v1/member/card-login").permitAll()
                // Forgotten member PIN, proven by the recovery code (owner-approved plan); rate limited.
                .requestMatchers(org.springframework.http.HttpMethod.POST,"/api/v1/auth/pin-reset").permitAll()
                // Release pipeline (owner decision 2026-11-24): no user session; the releases module
                // checks the pipeline's shared secret itself and can only publish the current manifest.
                .requestMatchers(org.springframework.http.HttpMethod.POST,"/api/v1/ci/app-releases/*/publish").permitAll()
                // Every other API route needs a valid session. Each controller still declares its own
                // role/permission with @PreAuthorize (enforced by ModularArchitectureTest), so adding an
                // endpoint never requires editing this security module.
                .requestMatchers("/api/v1/**").authenticated()
                .anyRequest().denyAll())
            .addFilterBefore(new AuthRequestFilter(limiter,addresses),UsernamePasswordAuthenticationFilter.class)
            .exceptionHandling(e->e.authenticationEntryPoint((q,r,x)->AuthRequestFilter.error(r,401,"UNAUTHENTICATED",0))
                .accessDeniedHandler((q,r,x)->AuthRequestFilter.error(r,403,"FORBIDDEN",0)))
            .oauth2ResourceServer(o->o.authenticationEntryPoint((q,r,x)->{
                boolean outage=x instanceof AuthenticationServiceException;
                if(outage)DatabaseFailures.log(q,x);
                AuthRequestFilter.error(r,outage?503:401,outage?"AUTH_UNAVAILABLE":"INVALID_TOKEN",0);})
                .jwt(j->j.jwtAuthenticationConverter(jwt->{
                    try {return new JwtAuthenticationToken(jwt,sessions.authorities(jwt).stream().map(SimpleGrantedAuthority::new).toList());}
                    catch(AuthFailure ex){throw new OAuth2AuthenticationException(new OAuth2Error("invalid_token"));}
                    catch(DataAccessException ex){throw new AuthenticationServiceException("AUTH_UNAVAILABLE",ex);}
                }))).build();
    }
}
