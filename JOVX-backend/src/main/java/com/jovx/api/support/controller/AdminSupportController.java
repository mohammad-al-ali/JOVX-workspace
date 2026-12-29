package com.jovx.api.support.controller;

import com.jovx.api.support.dto.SupportDtos.*;
import com.jovx.api.support.service.SupportAdministrationService;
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
@PreAuthorize("hasRole('SUPER_ADMIN') or hasAuthority('support.manage')")
public class AdminSupportController {
  private static final String TICKETS = "/api/v1/admin/support/tickets";
  private static final String TICKET = TICKETS + "/{id}";
  private final SupportAdministrationService support;

  public AdminSupportController(SupportAdministrationService support) {
    this.support = support;
  }

  @GetMapping(TICKETS)
  @Operation(summary = "List support tickets of all members and partners, newest activity first",
      description = "status filters by WAITING_SUPPORT, WAITING_MEMBER or CLOSED (otherwise 400 INVALID_REQUEST)."
          + " limit is 1 to 100. unreadCount counts member messages no administrator has marked read."
          + " customerType PARTNER: the member fields hold the partner's name and its owner's account and phone.")
  public List<AdminSupportTicketSummaryView> listMemberSupportTickets(
      JwtAuthenticationToken a,
      @RequestParam(required = false) String status,
      @RequestParam(defaultValue = "50") int limit,
      @RequestParam(defaultValue = "0") int offset) {
    return support.list(id(a), sid(a), status, limit, offset);
  }

  @GetMapping(TICKET)
  @Operation(summary = "Read a member's ticket with its latest messages",
      description = "Paged like the member's view. Reading marks nothing as read. 400 INVALID_REQUEST;"
          + " 404 SUPPORT_TICKET_NOT_FOUND.")
  public AdminSupportTicketDetailView readMemberSupportTicket(
      JwtAuthenticationToken a,
      @PathVariable UUID id,
      @RequestParam(required = false) UUID before,
      @RequestParam(defaultValue = "50") int limit) {
    return support.ticket(id(a), sid(a), id, before, limit);
  }

  @PostMapping(TICKET + "/messages")
  @ResponseStatus(HttpStatus.CREATED)
  @Operation(summary = "Answer a member's ticket",
      description = "The ticket then waits for the member, who is notified (kind SUPPORT_REPLY, without the text)."
          + " The same requestId returns the same message without notifying again. 400 INVALID_REQUEST or"
          + " SUPPORT_MESSAGE_INVALID; 404 SUPPORT_TICKET_NOT_FOUND; 409 SUPPORT_TICKET_CLOSED (reopen it first) or"
          + " REQUEST_ID_REUSED.")
  public AdminSupportPostView answerSupportTicket(
      JwtAuthenticationToken a, @PathVariable UUID id, @Valid @RequestBody ReplyRequest body) {
    return support.reply(id(a), sid(a), id, body);
  }

  @PostMapping(TICKET + "/read")
  @ResponseStatus(HttpStatus.NO_CONTENT)
  @Operation(summary = "Mark the ticket's member messages as read by support",
      description = "Shared by all administrators. upToMessageId=<id of the newest message shown> leaves later ones"
          + " unread; without it every message is marked. Repeating it changes nothing. 400 INVALID_REQUEST for an id"
          + " that is not a message of this ticket; 404 SUPPORT_TICKET_NOT_FOUND.")
  public void markMemberSupportTicketRead(
      JwtAuthenticationToken a, @PathVariable UUID id, @RequestParam(required = false) UUID upToMessageId) {
    support.markRead(id(a), sid(a), id, upToMessageId);
  }

  @PostMapping(TICKET + "/closure")
  @Operation(summary = "Close a member's ticket",
      description = "Closing a closed ticket returns it unchanged. 404 SUPPORT_TICKET_NOT_FOUND.")
  public AdminSupportTicketView closeMemberSupportTicket(JwtAuthenticationToken a, @PathVariable UUID id) {
    return support.close(id(a), sid(a), id);
  }

  @PostMapping(TICKET + "/reopening")
  @Operation(summary = "Reopen a closed ticket",
      description = "It waits for whoever did not write last. An open ticket is returned unchanged."
          + " 404 SUPPORT_TICKET_NOT_FOUND; 409 SUPPORT_TICKET_LIMIT_REACHED when the member already has 3 tickets"
          + " not closed.")
  public AdminSupportTicketView reopenMemberSupportTicket(JwtAuthenticationToken a, @PathVariable UUID id) {
    return support.reopen(id(a), sid(a), id);
  }

  private static UUID id(JwtAuthenticationToken a) {
    return UUID.fromString(a.getName());
  }

  private static UUID sid(JwtAuthenticationToken a) {
    return UUID.fromString(a.getToken().getClaimAsString("sid"));
  }
}
