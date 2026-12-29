package com.jovx.api.support.controller;

import com.jovx.api.support.dto.SupportDtos.*;
import com.jovx.api.support.service.PartnerSupportService;
import io.swagger.v3.oas.annotations.Operation;
import jakarta.validation.Valid;
import java.util.List;
import java.util.UUID;
import org.springframework.context.annotation.Profile;
import org.springframework.http.HttpStatus;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;
import org.springframework.web.bind.annotation.*;

@RestController
@Profile("local-postgres")
@PreAuthorize("hasRole('PARTNER')")
public class PartnerSupportController {
  private static final String TICKETS = "/api/v1/partner/support/tickets";
  private static final String TICKET = TICKETS + "/{id}";
  private final PartnerSupportService support;

  public PartnerSupportController(PartnerSupportService support) {
    this.support = support;
  }

  @GetMapping(TICKETS)
  @Operation(summary = "List the signed-in partner's support tickets, newest activity first",
      description = "limit is 1 to 100. unreadCount counts support messages not yet marked read.")
  public List<SupportTicketSummaryView> listPartnerSupportTickets(
      JwtAuthenticationToken a,
      @RequestParam(defaultValue = "50") int limit,
      @RequestParam(defaultValue = "0") int offset) {
    return support.list(id(a), sid(a), limit, offset);
  }

  @PostMapping(TICKETS)
  @ResponseStatus(HttpStatus.CREATED)
  @Operation(summary = "Open a support ticket with its first message",
      description = "requestId makes retries safe: the same request returns the same ticket. subject is one line of"
          + " up to 120 characters once trimmed, without bidirectional formatting characters, body up to 4000 once surrounding blank space is trimmed and line endings are"
          + " turned into line feeds. 400 INVALID_REQUEST, SUPPORT_SUBJECT_INVALID or SUPPORT_MESSAGE_INVALID;"
          + " 409 SUPPORT_TICKET_LIMIT_REACHED (3 tickets not closed), SUPPORT_MESSAGE_LIMIT_REACHED (20 messages"
          + " in the last hour) or REQUEST_ID_REUSED.")
  public SupportPostView createPartnerSupportTicket(
      JwtAuthenticationToken a, @Valid @RequestBody CreateTicketRequest body) {
    return support.create(id(a), sid(a), body);
  }

  @GetMapping(TICKET)
  @Operation(summary = "Read one of the partner's tickets with its latest messages",
      description = "Messages are oldest first, up to limit (1 to 100); while hasMore is true pass before=<id of the"
          + " first message received> for older ones. Reading marks nothing as read. 400 INVALID_REQUEST for a before"
          + " that is not a message of this ticket; 404 SUPPORT_TICKET_NOT_FOUND, also for another account's ticket.")
  public SupportTicketDetailView readPartnerSupportTicket(
      JwtAuthenticationToken a,
      @PathVariable UUID id,
      @RequestParam(required = false) UUID before,
      @RequestParam(defaultValue = "50") int limit) {
    return support.ticket(id(a), sid(a), id, before, limit);
  }

  @PostMapping(TICKET + "/messages")
  @ResponseStatus(HttpStatus.CREATED)
  @Operation(summary = "Reply in one of the partner's tickets",
      description = "The ticket then waits for support. The same requestId returns the same message."
          + " 400 INVALID_REQUEST or SUPPORT_MESSAGE_INVALID; 404 SUPPORT_TICKET_NOT_FOUND; 409"
          + " SUPPORT_TICKET_CLOSED, SUPPORT_MESSAGE_LIMIT_REACHED or REQUEST_ID_REUSED.")
  public SupportPostView replyToPartnerSupportTicket(
      JwtAuthenticationToken a, @PathVariable UUID id, @Valid @RequestBody ReplyRequest body) {
    return support.reply(id(a), sid(a), id, body);
  }

  @PostMapping(TICKET + "/read")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(summary = "Mark the ticket's support messages as read by the partner",
      description = "Call it when the conversation is shown, with upToMessageId=<id of the newest message shown> so"
          + " that later ones stay unread; without it every message is marked. The notifications of the replies"
          + " marked this way become read too. Repeating it changes nothing."
          + " 400 INVALID_REQUEST for an id that is not a message of this ticket; 404 SUPPORT_TICKET_NOT_FOUND.")
  public void markPartnerSupportTicketRead(
      JwtAuthenticationToken a, @PathVariable UUID id, @RequestParam(required = false) UUID upToMessageId) {
    support.markRead(id(a), sid(a), id, upToMessageId);
  }

  @PostMapping(TICKET + "/closure")
  @Operation(summary = "Close one of the partner's tickets",
      description = "Closing a closed ticket returns it unchanged. 404 SUPPORT_TICKET_NOT_FOUND.")
  public SupportTicketView closePartnerSupportTicket(JwtAuthenticationToken a, @PathVariable UUID id) {
    return support.close(id(a), sid(a), id);
  }

  private static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  private static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }
}
