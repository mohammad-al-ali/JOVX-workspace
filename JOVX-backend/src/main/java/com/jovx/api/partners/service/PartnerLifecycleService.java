package com.jovx.api.partners.service;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.partners.dto.PartnerDtos.*;
import com.jovx.api.partners.model.PartnerModels.*;
import com.jovx.api.partners.repository.PartnerRepository;
import com.jovx.api.security.api.*;
import java.time.Clock;
import java.time.Instant;
import java.util.*;
import org.springframework.beans.factory.annotation.Qualifier;
import com.jovx.api.partners.api.PartnerListingChanged;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.context.annotation.Profile;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Decisions 37, 38 (user answers 2026-11-22). SUSPENDED blocks the partner's and its employees'
 * login (eligibility is re-checked on every request), sales and wallet; ACTIVE restores all of it.
 * TERMINATED is final and SUPER_ADMIN only; records stay, the wallet stays frozen. Administration
 * (partner.suspend) may suspend a partner employee, and only administration lifts that suspension.
 */
@Service
@Profile("local-postgres")
public class PartnerLifecycleService {
  static final String SUSPEND = PartnerManagementService.SUSPEND;
  private final PartnerRepository repository;
  private final AdministrationAccess admin;
  private final ActorAccess actors;
  private final EmployeeAccounts accounts;
  private final AccountDirectory directory;
  private final TransactionTemplate tx;
  private final Clock clock;
  private final ApplicationEventPublisher events;

  public PartnerLifecycleService(PartnerRepository repository, AdministrationAccess admin, ActorAccess actors,
      EmployeeAccounts accounts, AccountDirectory directory,
      @Qualifier("partnerTransactions") TransactionTemplate tx, Clock clock, ApplicationEventPublisher events) {
    this.events = events;
    this.repository = repository; this.admin = admin; this.actors = actors; this.accounts = accounts;
    this.directory = directory; this.tx = tx; this.clock = clock;
  }

  public void setStatus(UUID actor, UUID sid, UUID partner, PartnerStatusRequest r) {
    tx.executeWithoutResult(s -> {
      admin.require(actor, sid, SUSPEND);
      var owner = owner(partner);
      if ("TERMINATED".equals(owner.status())) throw fail(Kind.CONFLICT, "PARTNER_TERMINATED");
      if ("PENDING".equals(owner.status())) throw fail(Kind.CONFLICT, "PARTNER_NOT_ACTIVATED");
      if (owner.status().equals(r.status())) return;
      boolean suspend = "SUSPENDED".equals(r.status());
      String reason = clean(r.reason());
      if (suspend && reason == null) throw fail(Kind.INVALID, "REASON_REQUIRED");
      Instant now = clock.instant();
      repository.setOwnerStatus(owner.id(), r.status(), suspend ? reason : null, actor, now);
      events.publishEvent(new PartnerListingChanged());
      repository.audit(owner.id(), actor, suspend ? "PARTNER_SUSPENDED" : "PARTNER_REACTIVATED", now);
    });
  }

  public void terminate(UUID actor, UUID sid, UUID partner, TerminationRequest r) {
    tx.executeWithoutResult(s -> {
      actors.requireRole(actor, sid, "SUPER_ADMIN");
      var owner = owner(partner);
      if ("TERMINATED".equals(owner.status())) return;
      String reason = clean(r.reason());
      if (reason == null) throw fail(Kind.INVALID, "REASON_REQUIRED");
      Instant now = clock.instant();
      repository.setOwnerStatus(owner.id(), "TERMINATED", reason, actor, now);
      events.publishEvent(new PartnerListingChanged());
      repository.audit(owner.id(), actor, "PARTNER_TERMINATED", now);
    });
  }

  /** Read-only list for administration (decision 37): no creation, grants or PIN here. */
  public List<EmployeeView> employees(UUID actor, UUID sid, UUID partner) {
    return tx.execute(s -> {
      admin.requireAny(actor, sid, PartnerManagementService.READERS);
      return EmployeeService.views(repository, accounts, directory, owner(partner).id());
    });
  }

  public void employeeStatus(UUID actor, UUID sid, UUID partner, UUID employee, EmployeeAdminStatusRequest r) {
    tx.executeWithoutResult(s -> {
      admin.require(actor, sid, SUSPEND);
      var owner = owner(partner);
      if (!repository.lockEmployee(employee, owner.id())) throw fail(Kind.NOT_FOUND, "EMPLOYEE_NOT_FOUND");
      boolean suspend = "SUSPENDED".equals(r.status());
      String reason = clean(r.reason());
      if (suspend && reason == null) throw fail(Kind.INVALID, "REASON_REQUIRED");
      Instant now = clock.instant();
      if (suspend) {
        repository.setAdminSuspension(employee, actor, reason, now);
        accounts.setActive(employee, false);
      } else {
        if (!repository.isAdminSuspended(employee)) return;
        repository.setAdminSuspension(employee, null, null, null);
        accounts.setActive(employee, true);
      }
      repository.audit(owner.id(), actor, suspend ? "EMPLOYEE_SUSPENDED_BY_ADMIN" : "EMPLOYEE_REACTIVATED_BY_ADMIN", now);
    });
  }

  private Owner owner(UUID partner) {
    return repository.lockOwner(partner).orElseThrow(() -> fail(Kind.NOT_FOUND, "PARTNER_NOT_FOUND"));
  }

  private static String clean(String text) {
    return text == null || text.isBlank() ? null : text.strip();
  }

  private static DomainException fail(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
