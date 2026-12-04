package com.jovx.api.partners.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.mediacleanup.api.ObjectDeletions;
import com.jovx.api.partners.dto.StoreCategoryDtos.*;
import com.jovx.api.partners.model.StoreCategories.*;
import com.jovx.api.partners.repository.StoreCategoryRepository;
import com.jovx.api.security.api.AdministrationAccess;
import java.io.ByteArrayOutputStream;
import java.time.*;
import java.util.*;
import javax.imageio.ImageIO;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.function.Executable;
import org.mockito.InOrder;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

/** Store category administration over an in-memory table: rules, audit, idempotency, icon removal. */
class StoreCategoryServiceTest {
  static final Instant NOW = Instant.parse("2026-12-04T10:00:00Z");
  final StoreCategoryRepository repository = mock(StoreCategoryRepository.class);
  final AdministrationAccess admin = mock(AdministrationAccess.class);
  final ImageStore images = mock(ImageStore.class);
  final ObjectDeletions deletions = mock(ObjectDeletions.class);
  final StoreCategoryService service = new StoreCategoryService(repository, admin, images, new ImageProcessor(),
      deletions, new TransactionTemplate(mock(PlatformTransactionManager.class)), Clock.fixed(NOW, ZoneOffset.UTC));
  final UUID actor = UUID.randomUUID(), session = UUID.randomUUID();
  /** id -> category; insertion order is irrelevant, the order is sortOrder. */
  final Map<UUID, Category> table = new LinkedHashMap<>();
  final Map<UUID, Integer> stores = new HashMap<>();
  int nextOrder = 10;

  static void fails(Kind kind, String code, Executable call) {
    var e = assertThrows(DomainException.class, call);
    assertEquals(kind, e.kind());
    assertEquals(code, e.code());
  }

  /** The same comparison as jovx_ar_norm for the cases used here. */
  static String norm(String s) {
    return s.strip().toLowerCase(Locale.ROOT).replaceAll("[ً-ٰٟـ]", "")
        .replace('أ', 'ا').replace('إ', 'ا').replace('آ', 'ا').replace('ى', 'ي').replace('ة', 'ه')
        .replaceAll("\\s+", " ");
  }

  Category put(Category c) {
    table.put(c.id(), c);
    return c;
  }

  Category with(Category c, String name, Integer order, Boolean hidden, String icon) {
    return new Category(c.id(), name == null ? c.name() : name, order == null ? c.sortOrder() : order,
        hidden == null ? c.hidden() : hidden, icon == null ? c.iconKey() : icon, c.requestId());
  }

  CategoryWithCounts counted(Category c) {
    int n = stores.getOrDefault(c.id(), 0);
    return new CategoryWithCounts(c, n, n);
  }

  @BeforeEach
  void anInMemoryTable() {
    when(images.publicUrl(any())).thenAnswer(i -> "/api/v1/public/images/" + i.getArgument(0));
    when(images.configured()).thenReturn(true);
    when(repository.all()).thenAnswer(i -> table.values().stream()
        .sorted(Comparator.comparingInt(Category::sortOrder).thenComparing(Category::id)).map(this::counted).toList());
    when(repository.withCounts(any())).thenAnswer(i ->
        Optional.ofNullable(table.get(i.<UUID>getArgument(0))).map(this::counted));
    when(repository.lock(any())).thenAnswer(i -> Optional.ofNullable(table.get(i.<UUID>getArgument(0))));
    when(repository.byRequest(any())).thenAnswer(i -> table.values().stream()
        .filter(c -> i.getArgument(0).equals(c.requestId())).findFirst());
    when(repository.sameName(any(), any())).thenAnswer(i -> table.values().stream()
        .filter(c -> !c.id().equals(i.getArgument(1)) && norm(c.name()).equals(norm(i.getArgument(0)))).findFirst());
    doAnswer(i -> put(new Category(i.getArgument(0), i.getArgument(2), nextOrder += 10, false, null,
        i.getArgument(1)))).when(repository).insert(any(), any(), any());
    doAnswer(i -> put(with(table.get(i.<UUID>getArgument(0)), i.getArgument(1), null, null, null)))
        .when(repository).rename(any(), any());
    doAnswer(i -> put(with(table.get(i.<UUID>getArgument(0)), null, null, i.getArgument(1), null)))
        .when(repository).setHidden(any(), anyBoolean());
    doAnswer(i -> put(with(table.get(i.<UUID>getArgument(0)), null, i.getArgument(1), null, null)))
        .when(repository).setOrder(any(), anyInt());
    doAnswer(i -> put(with(table.get(i.<UUID>getArgument(0)), null, null, null, i.getArgument(1))))
        .when(repository).setIcon(any(), any());
    doAnswer(i -> table.remove(i.<UUID>getArgument(0))).when(repository).delete(any());
    when(repository.hasStores(any())).thenAnswer(i -> stores.getOrDefault(i.<UUID>getArgument(0), 0) > 0);
  }

  StoreCategoryView create(String name) {
    return service.create(actor, session, new CreateStoreCategoryRequest(UUID.randomUUID(), name));
  }

  static byte[] png() throws Exception {
    var out = new ByteArrayOutputStream();
    ImageIO.write(new java.awt.image.BufferedImage(40, 40, java.awt.image.BufferedImage.TYPE_INT_RGB), "png", out);
    return out.toByteArray();
  }

  @Test
  void creationTrimsTheNameAddsAtTheEndAndIsIdempotentByRequestId() {
    var first = create("  مطاعم  ");
    assertEquals("مطاعم", first.name());
    assertFalse(first.hidden());
    assertNull(first.iconUrl());
    var requestId = UUID.randomUUID();
    var second = service.create(actor, session, new CreateStoreCategoryRequest(requestId, "ملابس"));
    assertTrue(second.sortOrder() > first.sortOrder(), "after the last one");
    var retried = service.create(actor, session, new CreateStoreCategoryRequest(requestId, "something else"));
    assertEquals(second.id(), retried.id());
    verify(repository, times(2)).insert(any(), any(), any());
    verify(repository).audit(eq(first.id()), eq("مطاعم"), isNull(), eq(actor), eq("CATEGORY_CREATED"), eq(NOW));
    verify(repository).audit(eq(second.id()), eq("ملابس"), isNull(), eq(actor), eq("CATEGORY_CREATED"), eq(NOW));
    verify(admin, times(3)).require(actor, session, "partner.create");
    verify(repository, times(3)).lockCategories();
  }

  @Test
  void aNameMustBeOneLineOfAtMostSixtyAndUniqueIgnoringArabicNormalization() {
    create("مكتبة");
    for (String bad : List.of("", "   ", "x".repeat(61), "سطر\nثان"))
      fails(Kind.INVALID, "INVALID_CATEGORY_NAME", () -> create(bad));
    fails(Kind.CONFLICT, "CATEGORY_NAME_TAKEN", () -> create("مكتبه"));
    fails(Kind.CONFLICT, "CATEGORY_NAME_TAKEN", () -> create("  مَكتبة "));
    verify(repository, times(1)).insert(any(), any(), any());
  }

  @Test
  void renamingAuditsTheOldNameAndTheSameNameChangesNothing() {
    var a = create("حلويات");
    var b = create("أحذية");
    var renamed = service.rename(actor, session, a.id(), " حلويات شرقية ");
    assertEquals("حلويات شرقية", renamed.name());
    verify(repository).audit(a.id(), "حلويات شرقية", "حلويات", actor, "CATEGORY_RENAMED", NOW);
    service.rename(actor, session, a.id(), "حلويات شرقية");
    verify(repository, times(1)).rename(any(), any());
    fails(Kind.CONFLICT, "CATEGORY_NAME_TAKEN", () -> service.rename(actor, session, a.id(), "احذية"));
    assertEquals("أحذية", service.rename(actor, session, b.id(), "أحذية").name());
    fails(Kind.NOT_FOUND, "CATEGORY_NOT_FOUND", () -> service.rename(actor, session, UUID.randomUUID(), "جديد"));
    fails(Kind.INVALID, "INVALID_CATEGORY_NAME", () -> service.rename(actor, session, a.id(), "x".repeat(61)));
  }

  @Test
  void hidingAndShowingAreAuditedOnlyWhenTheyChangeSomething() {
    var a = create("ألعاب");
    assertTrue(service.setHidden(actor, session, a.id(), true).hidden());
    service.setHidden(actor, session, a.id(), true);
    assertFalse(service.setHidden(actor, session, a.id(), false).hidden());
    verify(repository, times(1)).audit(a.id(), "ألعاب", null, actor, "CATEGORY_HIDDEN", NOW);
    verify(repository, times(1)).audit(a.id(), "ألعاب", null, actor, "CATEGORY_SHOWN", NOW);
    fails(Kind.NOT_FOUND, "CATEGORY_NOT_FOUND", () -> service.setHidden(actor, session, UUID.randomUUID(), true));
  }

  @Test
  void reorderNumbersEveryCategoryTenTwentyThirtyAndRefusesAnIncompleteList() {
    var a = create("أ");
    var b = create("ب");
    var c = create("ج");
    service.setHidden(actor, session, b.id(), true);
    var ordered = service.reorder(actor, session, List.of(c.id(), a.id(), b.id()));
    assertEquals(List.of(c.id(), a.id(), b.id()), ordered.stream().map(StoreCategoryView::id).toList());
    assertEquals(List.of(10, 20, 30), ordered.stream().map(StoreCategoryView::sortOrder).toList());
    verify(repository, times(1)).audit(null, null, null, actor, "CATEGORIES_REORDERED", NOW);
    service.reorder(actor, session, List.of(c.id(), a.id(), b.id()));
    verify(repository, times(1)).audit(isNull(), isNull(), isNull(), any(), eq("CATEGORIES_REORDERED"), any());
    for (var bad : List.of(List.of(c.id(), a.id()), List.of(c.id(), a.id(), a.id()),
        List.of(c.id(), a.id(), b.id(), UUID.randomUUID()), List.<UUID>of()))
      fails(Kind.INVALID, "INVALID_ORDER", () -> service.reorder(actor, session, bad));
  }

  @Test
  void onlyAnEmptyCategoryIsDeletedAndItsIconIsRemovedAfterTheCommit() throws Exception {
    var full = create("مطاعم");
    stores.put(full.id(), 1);
    fails(Kind.CONFLICT, "CATEGORY_HAS_STORES", () -> service.delete(actor, session, full.id()));
    verify(repository, never()).delete(any());

    var empty = create("فارغ");
    var withIcon = service.uploadIcon(actor, session, empty.id(), png());
    String key = withIcon.iconUrl().substring("/api/v1/public/images/".length());
    service.delete(actor, session, empty.id());
    assertFalse(table.containsKey(empty.id()));
    InOrder order = inOrder(repository, deletions);
    order.verify(repository).delete(empty.id());
    order.verify(deletions).schedule(key, NOW);
    order.verify(deletions).deleteNow(key);
    verify(repository).audit(empty.id(), "فارغ", null, actor, "CATEGORY_DELETED", NOW);
    fails(Kind.NOT_FOUND, "CATEGORY_NOT_FOUND", () -> service.delete(actor, session, empty.id()));
  }

  @Test
  void anIconReplacesThePreviousOneWhichIsRemoved() throws Exception {
    var a = create("زهور");
    var first = service.uploadIcon(actor, session, a.id(), png());
    assertTrue(first.iconUrl().startsWith("/api/v1/public/images/store-categories/" + a.id() + "/"), first.iconUrl());
    String firstKey = table.get(a.id()).iconKey();
    var second = service.uploadIcon(actor, session, a.id(), png());
    assertNotEquals(first.iconUrl(), second.iconUrl());
    verify(images, times(2)).put(startsWith("store-categories/" + a.id() + "/"), any(), eq("image/jpeg"));
    verify(deletions).schedule(firstKey, NOW);
    verify(deletions).deleteNow(firstKey);
    verify(repository, times(2)).audit(a.id(), "زهور", null, actor, "CATEGORY_ICON_CHANGED", NOW);

    fails(Kind.INVALID, "IMAGE_TYPE_NOT_ALLOWED", () -> service.uploadIcon(actor, session, a.id(), "<svg/>".getBytes()));
    fails(Kind.NOT_FOUND, "CATEGORY_NOT_FOUND", () -> service.uploadIcon(actor, session, UUID.randomUUID(), png()));
    when(images.configured()).thenReturn(false);
    fails(Kind.UNAVAILABLE, "IMAGE_STORAGE_NOT_CONFIGURED", () -> service.uploadIcon(actor, session, a.id(), png()));
  }

  @Test
  void aFailedStoragePutLeavesTheCategoryAsItWas() throws Exception {
    var a = create("عطور");
    doThrow(new IllegalStateException("down")).when(images).put(any(), any(), any());
    fails(Kind.UPSTREAM_FAILED, "IMAGE_STORAGE_FAILED", () -> service.uploadIcon(actor, session, a.id(), png()));
    assertNull(table.get(a.id()).iconKey());
    verify(deletions).deleteNow(startsWith("store-categories/" + a.id() + "/"));
  }

  @Test
  void theOlderReferenceRouteReturnsAnExistingNameOrCreatesAndAudits() {
    var made = service.createFromReferenceData(actor, session, "  أدوات   منزلية ");
    assertEquals("أدوات منزلية", made.name());
    assertEquals(made.id(), service.createFromReferenceData(actor, session, "ادوات منزليه").id());
    var longName = "ب".repeat(200);
    assertEquals(longName, service.createFromReferenceData(actor, session, longName).name(), "up to 200 as before");
    assertEquals("سطر ثان", service.createFromReferenceData(actor, session, "سطر\nثان").name(),
        "line breaks became spaces before, and still do");
    fails(Kind.INVALID, "INVALID_REFERENCE_NAME", () -> service.createFromReferenceData(actor, session, "   "));
    fails(Kind.INVALID, "INVALID_REFERENCE_NAME", () -> service.createFromReferenceData(actor, session, "ب".repeat(201)));
    verify(repository, times(3)).insert(any(), isNull(), any());
    verify(repository, times(3)).audit(any(), any(), isNull(), eq(actor), eq("CATEGORY_CREATED"), eq(NOW));
  }

  @Test
  void theAdministrationListShowsHiddenOnesWithTheirCounts() {
    var a = create("أ");
    var b = create("ب");
    service.setHidden(actor, session, b.id(), true);
    stores.put(a.id(), 3);
    var list = service.list(actor, session);
    assertEquals(2, list.size());
    assertEquals(3, list.getFirst().storeCount());
    assertTrue(list.get(1).hidden());
  }

  @Test
  void thePublicListGivesIconUrlsAndKeepsTheRepositoryOrder() {
    var x = UUID.randomUUID();
    var y = UUID.randomUUID();
    when(repository.listed()).thenReturn(List.of(new ListedCategory(x, "مطاعم", "store-categories/" + x + "/a.jpg", 4),
        new ListedCategory(y, "ملابس", null, 1)));
    var items = service.publicList().items();
    assertEquals(List.of(x, y), items.stream().map(PublicStoreCategory::id).toList());
    assertEquals("/api/v1/public/images/store-categories/" + x + "/a.jpg", items.getFirst().iconUrl());
    assertNull(items.get(1).iconUrl());
    assertEquals(4, items.getFirst().storeCount());
    verifyNoInteractions(admin);
  }

  @Test
  void aRefusedPermissionStopsEveryChange() {
    doThrow(new DomainException(Kind.FORBIDDEN, "FORBIDDEN")).when(admin).require(any(), any(), any());
    fails(Kind.FORBIDDEN, "FORBIDDEN", () -> create("مطاعم"));
    fails(Kind.FORBIDDEN, "FORBIDDEN", () -> service.list(actor, session));
    fails(Kind.FORBIDDEN, "FORBIDDEN", () -> service.delete(actor, session, UUID.randomUUID()));
    verify(repository, never()).insert(any(), any(), any());
  }
}
