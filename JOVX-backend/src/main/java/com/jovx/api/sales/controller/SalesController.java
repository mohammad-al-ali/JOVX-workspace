package com.jovx.api.sales.controller;

import com.jovx.api.sales.dto.SalesDtos.*;
import com.jovx.api.sales.service.SaleCancellationService;
import com.jovx.api.sales.service.SaleService;
import com.jovx.api.sales.service.SalesReadService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.Parameter;
import jakarta.validation.Valid;
import java.util.*;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

/** Partner point of sale; the services re-check every grant and store inside the transaction. */
@RestController
@Profile("local-postgres")
public class SalesController {
  private static final String PARTNER_SIDE = "hasRole('PARTNER') or hasRole('PARTNER_EMPLOYEE')";
  private static final String HOUSEHOLD = "hasRole('MEMBER') or hasRole('FAMILY_MEMBER')";
  private final SaleService sales;
  private final SalesReadService reads;
  private final SaleCancellationService cancellations;

  public SalesController(SaleService sales, SalesReadService reads, SaleCancellationService cancellations) {
    this.sales = sales; this.reads = reads; this.cancellations = cancellations;
  }

  @GetMapping("/api/v1/partner/sales/context")
  @PreAuthorize(PARTNER_SIDE)
  public SalesContext context(JwtAuthenticationToken a) {
    return sales.context(id(a), sid(a), role(a));
  }

  @GetMapping("/api/v1/partner/sales/stores/{storeId}/products")
  @PreAuthorize("hasRole('PARTNER') or hasAuthority('sale.confirm')")
  public List<SellableProductView> products(JwtAuthenticationToken a, @PathVariable UUID storeId) {
    return sales.sellable(id(a), sid(a), role(a), storeId);
  }

  @PostMapping("/api/v1/partner/sales/scans")
  @ResponseStatus(HttpStatus.CREATED)
  @PreAuthorize("hasRole('PARTNER') or hasAuthority('member.scan')")
  public ScanView scan(JwtAuthenticationToken a, @Valid @RequestBody ScanRequest body) {
    return sales.scan(id(a), sid(a), role(a), body);
  }

  @PostMapping("/api/v1/partner/sales")
  @ResponseStatus(HttpStatus.CREATED)
  @Operation(summary = "Make a sale",
      description = "A product sale may ask for more than the tracked stock holds (owner decision 2026-12-21): it is"
          + " accepted, the stock stops at 0 and never goes below it, and stockWarnings in the answer names every line"
          + " that went beyond the stock (productId, name, requested, available) so the app can warn the partner. The"
          + " list is empty when every line was covered, and empty on a retried requestId (the first answer carried"
          + " the warnings).")
  @PreAuthorize("hasRole('PARTNER') or hasAuthority('sale.confirm') or hasAuthority('sale.free')")
  public SaleView sell(JwtAuthenticationToken a, @Valid @RequestBody SaleRequest body) {
    return sales.sell(id(a), sid(a), role(a), body);
  }

  @GetMapping("/api/v1/partner/sales")
  @PreAuthorize("hasRole('PARTNER') or hasAuthority('sale.read.own') or hasAuthority('sale.read.branch')")
  @Operation(summary = "The sales the reader may see, newest first",
      description = "days (1, 7 or 30, Asia/Damascus days ending today) and status (COMPLETED or CANCELLED) narrow"
          + " the list; without them every sale is listed. Another days is INVALID_PERIOD, another status"
          + " INVALID_QUERY.")
  public List<SaleView> history(
      JwtAuthenticationToken a, @RequestParam(required = false) UUID storeId,
      @RequestParam(required = false) Integer days, @RequestParam(required = false) String status,
      @RequestParam(defaultValue = "0") int offset, @RequestParam(defaultValue = "30") int limit) {
    return reads.history(id(a), sid(a), role(a), storeId, days, status, offset, limit);
  }

  @GetMapping("/api/v1/partner/sales/summary")
  @PreAuthorize("hasRole('PARTNER') or hasAuthority('report.read.branch') or hasAuthority('report.read.partner')")
  public SalesSummary summary(
      JwtAuthenticationToken a, @RequestParam(required = false) UUID storeId, @RequestParam(defaultValue = "1") int days) {
    return reads.summary(id(a), sid(a), role(a), storeId, days);
  }

  @GetMapping("/api/v1/partner/sales/{saleId}")
  @PreAuthorize("hasRole('PARTNER') or hasAuthority('sale.read.own') or hasAuthority('sale.read.branch')")
  public SaleView receipt(JwtAuthenticationToken a, @PathVariable UUID saleId) {
    return reads.receipt(id(a), sid(a), role(a), saleId);
  }

  @PostMapping("/api/v1/partner/sales/{saleId}/cancellation")
  @ResponseStatus(HttpStatus.CREATED)
  @PreAuthorize("hasRole('PARTNER') or hasAuthority('sale.confirm') or hasAuthority('sale.free')")
  public SaleView requestCancellation(
      JwtAuthenticationToken a, @PathVariable UUID saleId, @Valid @RequestBody(required = false) CancelRequest body) {
    return cancellations.request(id(a), sid(a), role(a), saleId, body);
  }

  /** The card holder for every sale of the card, a family account for the sales it bought. */
  @GetMapping("/api/v1/member/cancellations")
  @PreAuthorize(HOUSEHOLD)
  @Operation(summary = "Sales with a cancellation request waiting for an answer",
      description = "The card holder reads every sale of the card, a family account the sales it bought.")
  public List<SaleView> awaitingCancellations(JwtAuthenticationToken a) {
    return cancellations.awaiting(id(a), sid(a), role(a));
  }

  @PostMapping("/api/v1/member/cancellations/{cancellationId}/accept")
  @PreAuthorize(HOUSEHOLD)
  @Operation(summary = "Accept a cancellation request",
      description = "By the card holder, or by the family account that bought; the first answer stands and the"
          + " points leave the card holder. 404 CANCEL_REQUEST_NOT_FOUND, also for a sale that is not the"
          + " caller's to answer; 409 CANCEL_REQUEST_CLOSED, CANCEL_REQUEST_EXPIRED or INSUFFICIENT_MEMBER_POINTS.")
  public SaleView acceptCancellation(JwtAuthenticationToken a, @PathVariable UUID cancellationId) {
    return cancellations.decide(id(a), sid(a), role(a), cancellationId, true);
  }

  @PostMapping("/api/v1/member/cancellations/{cancellationId}/reject")
  @PreAuthorize(HOUSEHOLD)
  @Operation(summary = "Reject a cancellation request",
      description = "By the card holder, or by the family account that bought; the first answer stands."
          + " 404 CANCEL_REQUEST_NOT_FOUND; 409 CANCEL_REQUEST_CLOSED or CANCEL_REQUEST_EXPIRED.")
  public SaleView rejectCancellation(JwtAuthenticationToken a, @PathVariable UUID cancellationId) {
    return cancellations.decide(id(a), sid(a), role(a), cancellationId, false);
  }

  @GetMapping("/api/v1/member/purchases")
  @PreAuthorize(HOUSEHOLD)
  @Operation(summary = "The reader's purchases, searched, filtered and sorted",
      description = "The card holder reads every sale of the card, a family account only the sales started by its"
          + " own QR code (as GET /member/savings); cancelled ones included. q matches the store name, the partner"
          + " name or a product name on the sale (Arabic normalization, as the public stores search); blank filters"
          + " nothing. from and to are Asia/Damascus calendar days (YYYY-MM-DD), both included, either alone."
          + " sort: NEWEST (default), SAVINGS_DESC (discountAmount) or AMOUNT_DESC (grossAmount); ties go newest"
          + " first. purchases, totalSavings and totalPoints are lifetime figures over the same sales, completed only;"
          + " matching counts the sales the filters keep, before paging (offset from 0, limit 1 to 100)."
          + " 400 INVALID_QUERY for text longer than 100, a malformed day or an unknown sort; 400 INVALID_PERIOD"
          + " when from is after to; 404 MEMBER_NOT_FOUND.")
  public MemberPurchases purchases(
      JwtAuthenticationToken a,
      @Parameter(description = "Search text, at most 100 characters.") @RequestParam(required = false) String q,
      @Parameter(description = "First Damascus day, YYYY-MM-DD, included.") @RequestParam(required = false)
          String from,
      @Parameter(description = "Last Damascus day, YYYY-MM-DD, included.") @RequestParam(required = false)
          String to,
      @Parameter(description = "NEWEST (default), SAVINGS_DESC or AMOUNT_DESC") @RequestParam(required = false)
          String sort,
      @RequestParam(defaultValue = "0") int offset, @RequestParam(defaultValue = "30") int limit) {
    return reads.memberPurchases(id(a), sid(a), role(a), q, from, to, sort, offset, limit);
  }

  @GetMapping("/api/v1/member/savings")
  @PreAuthorize(HOUSEHOLD)
  @Operation(summary = "The savings of the reader and of the household that shares the card",
      description = "Over every completed sale since the start; a cancelled sale is not counted. familySavings is"
          + " the household's total. personalSavings and purchases are the reader's own: a family account's are"
          + " the sales started by its own QR code, the card holder's every other sale. items (newest first, limit"
          + " 1 to 100) are a family account's own purchases, and for the holder every purchase of the card, so the"
          + " holder's purchases is not the length of items."
          + " 404 MEMBER_NOT_FOUND.")
  public MemberSavings savings(
      JwtAuthenticationToken a, @RequestParam(defaultValue = "0") int offset, @RequestParam(defaultValue = "30") int limit) {
    return reads.memberSavings(id(a), sid(a), role(a), offset, limit);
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
