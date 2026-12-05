package com.jovx.api.partners.service;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.common.storage.UploadsInProgress;
import com.jovx.api.mediacleanup.api.ObjectDeletions;
import com.jovx.api.partners.dto.StoreCategoryDtos.*;
import com.jovx.api.partners.model.PartnerModels.Reference;
import com.jovx.api.partners.model.StoreCategories;
import com.jovx.api.partners.model.StoreCategories.*;
import com.jovx.api.partners.repository.StoreCategoryRepository;
import com.jovx.api.security.api.AdministrationAccess;
import java.time.Clock;
import java.util.*;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Qualifier;
import org.springframework.context.annotation.Profile;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.support.TransactionTemplate;

/**
 * Store categories (owner decisions 2026-12-04). Administration (SUPER_ADMIN, or ADMIN holding {@code partner.create},
 * checked again inside every transaction) lists, creates, renames, gives an icon, reorders, hides and shows them, and
 * deletes an empty one; every change is audited in {@code category_admin_events}. A hidden category leaves only the
 * public categories list: its stores stay in the stores list and in search. Storage is never called inside a
 * transaction; a replaced or deleted icon is recorded for removal in the transaction that stops using it.
 */
@Service
@Profile("local-postgres")
public class StoreCategoryService {
  static final String PERMISSION = "partner.create";
  /** The old reference-data route accepted names up to 200 characters; it keeps doing so. */
  static final int MAX_REFERENCE_NAME = 200;
  private static final Logger LOG = LoggerFactory.getLogger(StoreCategoryService.class);
  private final StoreCategoryRepository repository;
  private final AdministrationAccess admin;
  private final ImageStore images;
  private final ImageProcessor processor;
  private final ObjectDeletions deletions;
  private final TransactionTemplate tx;
  private final Clock clock;
  private final UploadsInProgress uploads = new UploadsInProgress();

  public StoreCategoryService(StoreCategoryRepository repository, AdministrationAccess admin, ImageStore images,
      ImageProcessor processor, ObjectDeletions deletions, @Qualifier("partnerTransactions") TransactionTemplate tx,
      Clock clock) {
    this.repository = repository;
    this.admin = admin;
    this.images = images;
    this.processor = processor;
    this.deletions = deletions;
    this.tx = tx;
    this.clock = clock;
  }

  // ---- public ----

  /** Visible categories with at least one listed store, in administration order. */
  public PublicStoreCategoryList publicList() {
    return new PublicStoreCategoryList(repository.listed().stream()
        .map(c -> new PublicStoreCategory(c.id(), c.name(), url(c.iconKey()), c.storeCount())).toList());
  }

  /** Development storage only; empty for any key the local store does not hold. */
  public Optional<byte[]> localImage(String key) {
    return images.read(key);
  }

  // ---- administration ----

  /** Every category, hidden ones included, in display order with its store counts. */
  public List<StoreCategoryView> list(UUID actor, UUID sid) {
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      return repository.all().stream().map(this::view).toList();
    });
  }

  /**
   * Visible, without icon, after the last category. A retry with the same requestId returns the category it already
   * created, whatever the body.
   */
  public StoreCategoryView create(UUID actor, UUID sid, CreateStoreCategoryRequest r) {
    String name = name(r.name(), StoreCategories.MAX_NAME);
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      repository.lockCategories();
      var existing = repository.byRequest(r.requestId());
      if (existing.isPresent()) return view(existing.get().id());
      if (repository.sameName(name, null).isPresent()) throw fail(Kind.CONFLICT, "CATEGORY_NAME_TAKEN");
      var id = UUID.randomUUID();
      insert(id, r.requestId(), name);
      repository.audit(id, name, null, actor, "CATEGORY_CREATED", clock.instant());
      return view(id);
    });
  }

  /**
   * The older reference-data route ({@code POST /api/v1/reference-data/categories}): a name that already exists
   * (ignoring case, spaces and Arabic normalization) returns that category; otherwise a new one is made visible,
   * without icon and after the last category. Names up to 200 characters, as before.
   */
  public Reference createFromReferenceData(UUID actor, UUID sid, String text) {
    // As before: every run of blank space (line breaks included) becomes one space first.
    String name = text == null ? null : StoreCategories.name(text.replaceAll("(?U)\\s+", " "), MAX_REFERENCE_NAME);
    if (name == null) throw fail(Kind.INVALID, "INVALID_REFERENCE_NAME");
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      repository.lockCategories();
      var existing = repository.sameName(name, null);
      if (existing.isPresent()) return new Reference(existing.get().id(), existing.get().name());
      var id = UUID.randomUUID();
      insert(id, null, name);
      repository.audit(id, name, null, actor, "CATEGORY_CREATED", clock.instant());
      return new Reference(id, name);
    });
  }

  /** Sending the current name changes and records nothing. */
  public StoreCategoryView rename(UUID actor, UUID sid, UUID id, String text) {
    String name = name(text, StoreCategories.MAX_NAME);
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      repository.lockCategories();
      var current = found(id);
      if (current.name().equals(name)) return view(id);
      if (repository.sameName(name, id).isPresent()) throw fail(Kind.CONFLICT, "CATEGORY_NAME_TAKEN");
      try {
        repository.rename(id, name);
      } catch (DuplicateKeyException e) {
        throw fail(Kind.CONFLICT, "CATEGORY_NAME_TAKEN");
      }
      repository.audit(id, name, current.name(), actor, "CATEGORY_RENAMED", clock.instant());
      return view(id);
    });
  }

  /** Asking for the current state changes and records nothing. */
  public StoreCategoryView setHidden(UUID actor, UUID sid, UUID id, boolean hidden) {
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      var current = found(id);
      if (current.hidden() != hidden) {
        repository.setHidden(id, hidden);
        repository.audit(id, current.name(), null, actor, hidden ? "CATEGORY_HIDDEN" : "CATEGORY_SHOWN",
            clock.instant());
      }
      return view(id);
    });
  }

  /**
   * One atomic reorder: ids must be every category exactly once (hidden ones included); each gets 10, 20, 30... in the
   * order sent. Sending the current order changes and records nothing.
   */
  public List<StoreCategoryView> reorder(UUID actor, UUID sid, List<UUID> ids) {
    return tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      repository.lockCategories();
      var all = repository.all();
      var byId = new HashMap<UUID, Category>();
      for (var c : all) byId.put(c.category().id(), c.category());
      if (!StoreCategories.completeOrder(ids, byId.keySet())) throw fail(Kind.INVALID, "INVALID_ORDER");
      boolean changed = false;
      for (int i = 0; i < ids.size(); i++) {
        int order = StoreCategories.orderAt(i);
        if (byId.get(ids.get(i)).sortOrder() != order) {
          repository.setOrder(ids.get(i), order);
          changed = true;
        }
      }
      if (changed) repository.audit(null, null, null, actor, "CATEGORIES_REORDERED", clock.instant());
      return repository.all().stream().map(this::view).toList();
    });
  }

  /**
   * Only a category without any store (whatever its status) can be deleted; one with stores is hidden instead. Its
   * icon is removed from storage.
   */
  public void delete(UUID actor, UUID sid, UUID id) {
    String icon = tx.execute(s -> {
      admin.require(actor, sid, PERMISSION);
      repository.lockCategories();
      var current = found(id);
      if (repository.hasStores(id)) throw fail(Kind.CONFLICT, "CATEGORY_HAS_STORES");
      var now = clock.instant();
      repository.delete(id);
      repository.audit(id, current.name(), null, actor, "CATEGORY_DELETED", now);
      if (current.iconKey() != null) deletions.schedule(current.iconKey(), now);
      return current.iconKey();
    });
    if (icon != null) deletions.deleteNow(icon);
  }

  /**
   * Stores the picture (JPEG or PNG up to 2 MB, re-encoded as JPEG) as the category's icon, replacing any earlier one.
   * One upload at a time per administrator.
   */
  public StoreCategoryView uploadIcon(UUID actor, UUID sid, UUID id, byte[] upload) {
    if (!images.configured()) throw fail(Kind.UNAVAILABLE, "IMAGE_STORAGE_NOT_CONFIGURED");
    if (!uploads.tryStart(actor)) throw fail(Kind.CONFLICT, "IMAGE_UPLOAD_IN_PROGRESS");
    try {
      return replaceIcon(actor, sid, id, upload);
    } finally {
      uploads.finish(actor);
    }
  }

  private StoreCategoryView replaceIcon(UUID actor, UUID sid, UUID id, byte[] upload) {
    // Refuse before spending CPU or storage; checked again under the row lock when recording.
    tx.executeWithoutResult(s -> {
      admin.require(actor, sid, PERMISSION);
      found(id);
    });
    ImageProcessor.Processed processed;
    try {
      processed = processor.process(upload);
    } catch (ImageProcessor.Rejected e) {
      throw switch (e.failure()) {
        case TOO_LARGE -> fail(Kind.INVALID, "IMAGE_TOO_LARGE");
        case UNSUPPORTED -> fail(Kind.INVALID, "IMAGE_TYPE_NOT_ALLOWED");
        case UNREADABLE -> fail(Kind.INVALID, "IMAGE_UNREADABLE");
        case BUSY -> fail(Kind.UNAVAILABLE, "IMAGE_PROCESSING_BUSY");
      };
    }
    String key = "store-categories/" + id + "/" + UUID.randomUUID() + ".jpg";
    try {
      images.put(key, processed.bytes(), processed.contentType());
    } catch (RuntimeException e) {
      LOG.warn("Store category icon upload to image storage failed", e);
      deletions.deleteNow(key); // a timed-out upload may still have created the object
      throw fail(Kind.UPSTREAM_FAILED, "IMAGE_STORAGE_FAILED");
    }
    record Replaced(StoreCategoryView view, String previous) {}
    Replaced result;
    try {
      result = tx.execute(s -> {
        admin.require(actor, sid, PERMISSION);
        var current = found(id);
        var now = clock.instant();
        repository.setIcon(id, key);
        repository.audit(id, current.name(), null, actor, "CATEGORY_ICON_CHANGED", now);
        if (current.iconKey() != null) deletions.schedule(current.iconKey(), now);
        return new Replaced(view(id), current.iconKey());
      });
    } catch (DomainException e) {
      // Refused by a rule (the category was deleted meanwhile): nothing was written, so the new object is unused.
      deletions.deleteNow(key);
      throw e;
    }
    // Any other failure keeps the object: a failed commit does not prove the row was not written.
    if (result.previous() != null) deletions.deleteNow(result.previous());
    return result.view();
  }

  // ---- helpers ----

  private void insert(UUID id, UUID requestId, String name) {
    try {
      repository.insert(id, requestId, name);
    } catch (DuplicateKeyException e) {
      // The older unique index (case and spaces) is a narrower rule than the check above; kept as a backstop.
      throw fail(Kind.CONFLICT, "CATEGORY_NAME_TAKEN");
    }
  }

  /** Locks the category row. */
  private Category found(UUID id) {
    return repository.lock(id).orElseThrow(() -> fail(Kind.NOT_FOUND, "CATEGORY_NOT_FOUND"));
  }

  private StoreCategoryView view(UUID id) {
    return view(repository.withCounts(id).orElseThrow());
  }

  private StoreCategoryView view(CategoryWithCounts c) {
    var k = c.category();
    return new StoreCategoryView(k.id(), k.name(), url(k.iconKey()), k.sortOrder(), k.hidden(), c.storeCount(),
        c.listedStoreCount());
  }

  private String url(String key) {
    return key == null ? null : images.publicUrl(key);
  }

  private static String name(String text, int max) {
    String name = StoreCategories.name(text, max);
    if (name == null) throw fail(Kind.INVALID, "INVALID_CATEGORY_NAME");
    return name;
  }

  private static DomainException fail(Kind kind, String code) {
    return new DomainException(kind, code);
  }
}
