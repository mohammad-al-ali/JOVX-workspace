package com.jovx.api.sales.controller;

import com.jovx.api.sales.dto.CartDtos.*;
import com.jovx.api.sales.service.CartService;
import io.swagger.v3.oas.annotations.Operation;
import jakarta.validation.Valid;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

/** The reader's own cart: the holder and every family account each have one. */
@RestController
@Profile("local-postgres")
public class CartController {
  private static final String HOUSEHOLD = "hasRole('MEMBER') or hasRole('FAMILY_MEMBER')";
  private final CartService carts;

  public CartController(CartService carts) {
    this.carts = carts;
  }

  @GetMapping("/api/v1/member/cart")
  @PreAuthorize(HOUSEHOLD)
  @Operation(summary = "The reader's cart, by store",
      description = "A request list, nothing is reserved. A store's part is removed a day after its last addition.")
  public CartView memberCart(JwtAuthenticationToken a) {
    return carts.cart(id(a), sid(a), role(a));
  }

  @PutMapping("/api/v1/member/cart/items/{productId}")
  @PreAuthorize(HOUSEHOLD)
  @Operation(summary = "Add a product to the cart or set its quantity",
      description = "404 PRODUCT_NOT_FOUND; 409 PRODUCT_NOT_AVAILABLE or CART_FULL (50 products a store).")
  public CartView putCartItem(
      JwtAuthenticationToken a, @PathVariable UUID productId, @Valid @RequestBody CartItemRequest body) {
    return carts.put(id(a), sid(a), role(a), productId, body.quantity());
  }

  @DeleteMapping("/api/v1/member/cart/items/{productId}")
  @PreAuthorize(HOUSEHOLD)
  @Operation(summary = "Remove a product from the cart")
  public CartView removeCartItem(JwtAuthenticationToken a, @PathVariable UUID productId) {
    return carts.remove(id(a), sid(a), role(a), productId);
  }

  private static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  private static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }

  private static String role(JwtAuthenticationToken a) {
    return a.getToken().getClaimAsString("role");
  }
}
