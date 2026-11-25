package com.jovx.api.membership.service;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.*;

import com.jovx.api.common.DomainException;
import com.jovx.api.common.DomainException.Kind;
import com.jovx.api.common.storage.ImageProcessor;
import com.jovx.api.common.storage.ImageStore;
import com.jovx.api.mediacleanup.api.ObjectDeletions;
import com.jovx.api.membership.model.MembershipModels.Member;
import com.jovx.api.membership.repository.MembershipRepository;
import com.jovx.api.security.api.ActorAccess;
import java.awt.image.BufferedImage;
import java.io.ByteArrayOutputStream;
import java.io.IOException;
import java.time.*;
import java.util.*;
import javax.imageio.ImageIO;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.transaction.PlatformTransactionManager;
import org.springframework.transaction.TransactionSystemException;
import org.springframework.transaction.support.TransactionTemplate;

class MemberAvatarServiceTest {
  private static final Instant NOW = Instant.parse("2026-11-25T09:00:00Z");

  /** An in-memory store that can be made to fail. */
  static final class Store implements ImageStore {
    final Map<String, byte[]> objects = new LinkedHashMap<>();
    boolean failPut, failDelete;
    Runnable afterPut = () -> {};

    public boolean configured() { return true; }

    public void put(String key, byte[] bytes, String contentType) {
      objects.put(key, bytes); // a failing upload may still leave the object behind
      if (failPut) throw new IllegalStateException("storage down");
      afterPut.run();
    }

    public void delete(String key) {
      if (failDelete) throw new IllegalStateException("storage down");
      objects.remove(key);
    }

    public String publicUrl(String key) { return "https://img.test/" + key; }
  }

  private final MembershipRepository repository = mock(MembershipRepository.class);
  private final ActorAccess actors = mock(ActorAccess.class);
  private final PlatformTransactionManager transactions = mock(PlatformTransactionManager.class);
  private final Store store = new Store();
  private final UUID member = UUID.randomUUID();
  private final UUID session = UUID.randomUUID();
  /** Scheduled removals, and what a removal does: delete, keeping the key pending when that fails. */
  static final class Deletions implements ObjectDeletions {
    final ImageStore store;
    final Set<String> pending = new LinkedHashSet<>();

    Deletions(ImageStore store) { this.store = store; }

    public void schedule(String key, Instant now) { pending.add(key); }

    public void deleteNow(String key) {
      try {
        store.delete(key);
        pending.remove(key);
      } catch (RuntimeException e) {
        pending.add(key);
      }
    }
  }

  private final Deletions deletions = new Deletions(store);
  /** The stored column. */
  private String column;
  private int recentChanges;

  private MemberAvatarService service(ImageStore images) {
    return new MemberAvatarService(repository, actors, images, new ImageProcessor(),
        new TransactionTemplate(transactions), Clock.fixed(NOW, ZoneOffset.UTC), deletions);
  }

  @BeforeEach
  void aMember() {
    var row = new Member(member, "JVX-000001", UUID.randomUUID(), NOW.minusSeconds(60), NOW.plusSeconds(60));
    when(repository.memberForUpdate(member)).thenReturn(Optional.of(row));
    when(repository.avatarKey(member)).thenAnswer(i -> column);
    doAnswer(i -> column = i.getArgument(1)).when(repository).updateAvatarKey(any(), any());
    when(repository.eventsSince(member, "AVATAR_CHANGED", NOW.minus(Duration.ofHours(24))))
        .thenAnswer(i -> recentChanges);
  }

  private static byte[] png() throws IOException {
    var out = new ByteArrayOutputStream();
    ImageIO.write(new BufferedImage(64, 64, BufferedImage.TYPE_INT_RGB), "png", out);
    return out.toByteArray();
  }

  private static DomainException refused(org.junit.jupiter.api.function.Executable call, Kind kind, String code) {
    var failure = assertThrows(DomainException.class, call);
    assertEquals(code, failure.code());
    assertEquals(kind, failure.kind());
    return failure;
  }

  private void nothingStored() {
    assertTrue(store.objects.isEmpty());
    verify(repository, never()).updateAvatarKey(any(), any());
    verify(repository, never()).event(any(), any(), any(), any());
  }

  @Test
  void anUploadIsReencodedStoredUnderTheMembersFolderAndAudited() throws Exception {
    var view = service(store).upload(member, session, png());

    assertTrue(column.matches("avatars/" + member + "/[0-9a-f-]{36}\\.jpg"), column);
    assertEquals(Set.of(column), store.objects.keySet());
    assertEquals((byte) 0xff, store.objects.get(column)[0]);
    assertEquals((byte) 0xd8, store.objects.get(column)[1]);
    assertEquals("https://img.test/" + column, view.avatarUrl());
    verify(repository).event(member, member, "AVATAR_CHANGED", NOW);
    verify(actors, times(2)).requireRole(member, session, "MEMBER");
  }

  @Test
  void withoutStorageTheUploadIsRefusedAndNothingIsStored() throws Exception {
    var images = png();
    refused(() -> service(new ImageStore.NotConfigured()).upload(member, session, images),
        Kind.UNAVAILABLE, "IMAGE_STORAGE_NOT_CONFIGURED");
    nothingStored();
  }

  @Test
  void aStorageFailureIsAnUpstreamErrorThatKeepsTheOldPicture() throws Exception {
    var service = service(store);
    service.upload(member, session, png());
    String old = column;
    clearInvocations(repository);
    store.failPut = true;
    var images = png();

    refused(() -> service.upload(member, session, images), Kind.UPSTREAM_FAILED, "IMAGE_STORAGE_FAILED");

    assertEquals(old, column);
    assertEquals(Set.of(old), store.objects.keySet(), "the partial object is removed, the old one kept");
    verify(repository, never()).updateAvatarKey(any(), any());
    verify(repository, never()).event(any(), any(), any(), any());
  }

  @Test
  void badImagesAreRefusedWithTheCatalogCodes() {
    var service = service(store);
    refused(() -> service.upload(member, session, new byte[ImageProcessor.MAX_BYTES + 1]), Kind.INVALID, "IMAGE_TOO_LARGE");
    refused(() -> service.upload(member, session, new byte[0]), Kind.INVALID, "IMAGE_TOO_LARGE");
    refused(() -> service.upload(member, session, "GIF89a....".getBytes()), Kind.INVALID, "IMAGE_TYPE_NOT_ALLOWED");
    refused(() -> service.upload(member, session, new byte[] {(byte) 0xff, (byte) 0xd8, (byte) 0xff, 0, 1}),
        Kind.INVALID, "IMAGE_UNREADABLE");
    nothingStored();
  }

  @Test
  void aBusyImageProcessorIsAServerErrorThatStoresNothing() {
    var busy = mock(ImageProcessor.class);
    var rejected = mock(ImageProcessor.Rejected.class);
    when(rejected.failure()).thenReturn(ImageProcessor.Failure.BUSY);
    when(busy.process(any())).thenThrow(rejected);
    var service = new MemberAvatarService(repository, actors, store, busy, new TransactionTemplate(transactions),
        Clock.fixed(NOW, ZoneOffset.UTC), deletions);
    // However often it happens, a busy server never counts against the member.
    for (int i = 0; i <= MemberAvatarService.MAX_FAILURES; i++)
      refused(() -> service.upload(member, session, new byte[] {1}), Kind.UNAVAILABLE, "IMAGE_PROCESSING_BUSY");
    nothingStored();
  }

  @Test
  void replacingRemovesTheOldObject() throws Exception {
    var service = service(store);
    service.upload(member, session, png());
    String old = column;
    service.upload(member, session, png());
    assertNotEquals(old, column);
    assertEquals(Set.of(column), store.objects.keySet());
  }

  @Test
  void aFailedRemovalOfTheOldObjectDoesNotFailTheUpload() throws Exception {
    var service = service(store);
    service.upload(member, session, png());
    store.failDelete = true;
    String old = column;
    var view = service.upload(member, session, png());
    assertEquals("https://img.test/" + column, view.avatarUrl());
    assertTrue(store.objects.containsKey(column));
    assertEquals(Set.of(old), deletions.pending, "kept for a later try");
  }

  @Test
  void theOldPictureIsRecordedForRemovalBeforeTheCommit() throws Exception {
    var service = service(store);
    service.upload(member, session, png());
    String old = column;
    var recordedAtCommit = new ArrayList<Boolean>();
    doAnswer(i -> recordedAtCommit.add(deletions.pending.contains(old))).when(transactions).commit(any());
    service.upload(member, session, png());
    assertEquals(List.of(false, true), recordedAtCommit);
    assertTrue(deletions.pending.isEmpty(), "removed right after the commit");
  }

  @Test
  void aPictureSavedMeanwhileIsTheOneReplaced() throws Exception {
    String concurrent = "avatars/" + member + "/" + UUID.randomUUID() + ".jpg";
    store.afterPut = () -> { // another upload commits while this one is still storing
      column = concurrent;
      store.objects.put(concurrent, new byte[] {1});
    };
    service(store).upload(member, session, png());
    assertNotEquals(concurrent, column);
    assertEquals(Set.of(column), store.objects.keySet());
  }

  @Test
  void aSessionLostDuringTheUploadRemovesTheNewObject() throws Exception {
    doNothing().doThrow(new IllegalStateException("session replaced")).doNothing()
        .when(actors).requireRole(member, session, "MEMBER");
    var images = png();
    assertThrows(IllegalStateException.class, () -> service(store).upload(member, session, images));
    nothingStored();
  }

  @Test
  void aFailedWriteRemovesTheNewObject() throws Exception {
    doThrow(new IllegalStateException("write failed")).when(repository).updateAvatarKey(any(), anyString());
    var images = png();
    assertThrows(IllegalStateException.class, () -> service(store).upload(member, session, images));
    assertTrue(store.objects.isEmpty());
  }

  @Test
  void aCommitThatFailedAfterWritingKeepsTheReferencedObject() throws Exception {
    // First commit (the check) succeeds, the second reports a failure although the row was written.
    doNothing().doThrow(new TransactionSystemException("connection lost")).doNothing()
        .when(transactions).commit(any());
    var images = png();
    assertThrows(TransactionSystemException.class, () -> service(store).upload(member, session, images));
    assertNotNull(column);
    assertEquals(Set.of(column), store.objects.keySet());
  }

  @Test
  void anUnverifiableFailureKeepsTheObject() throws Exception {
    doThrow(new IllegalStateException("database down")).when(repository).updateAvatarKey(any(), anyString());
    when(repository.avatarKey(member)).thenThrow(new IllegalStateException("database down"));
    var images = png();
    assertThrows(IllegalStateException.class, () -> service(store).upload(member, session, images));
    assertEquals(1, store.objects.size());
  }

  @Test
  void theDailyLimitRefusesBeforeAnythingIsStored() throws Exception {
    recentChanges = MemberAvatarService.MAX_CHANGES;
    var images = png();
    refused(() -> service(store).upload(member, session, images), Kind.CONFLICT, "AVATAR_CHANGE_LIMIT");
    nothingStored();
  }

  @Test
  void theLimitIsCheckedAgainWhenRecordingSoParallelUploadsCannotPassIt() throws Exception {
    recentChanges = MemberAvatarService.MAX_CHANGES - 1;
    store.afterPut = () -> recentChanges++;
    var images = png();
    refused(() -> service(store).upload(member, session, images), Kind.CONFLICT, "AVATAR_CHANGE_LIMIT");
    nothingStored();
  }

  @Test
  void aSecondUploadOfTheSameMemberIsRefusedWhileOneRuns() throws Exception {
    var service = service(store);
    var images = png();
    var refusedMeanwhile = new ArrayList<String>();
    store.afterPut = () -> refusedMeanwhile.add(
        assertThrows(DomainException.class, () -> service.upload(member, session, images)).code());
    service.upload(member, session, images);
    assertEquals(List.of("AVATAR_UPLOAD_IN_PROGRESS"), refusedMeanwhile);
    assertEquals(1, store.objects.size());
    store.afterPut = () -> {};
    service.upload(member, session, images); // released after success
  }

  @Test
  void aFailedUploadReleasesTheMember() throws Exception {
    var service = service(store);
    var images = png();
    store.failPut = true;
    for (int i = 0; i < 2; i++)
      refused(() -> service.upload(member, session, images), Kind.UPSTREAM_FAILED, "IMAGE_STORAGE_FAILED");
  }

  @Test
  void unusableFilesCountTowardTheDailyLimit() throws Exception {
    var now = new Instant[] {NOW};
    var clock = mock(Clock.class);
    when(clock.instant()).thenAnswer(i -> now[0]);
    var processor = spy(new ImageProcessor());
    var service = new MemberAvatarService(repository, actors, store, processor, new TransactionTemplate(transactions),
        clock, deletions);
    byte[] unusable = "GIF89a....".getBytes();
    for (int i = 0; i < MemberAvatarService.MAX_FAILURES; i++)
      refused(() -> service.upload(member, session, unusable), Kind.INVALID, "IMAGE_TYPE_NOT_ALLOWED");
    var images = png();
    refused(() -> service.upload(member, session, images), Kind.CONFLICT, "AVATAR_CHANGE_LIMIT");
    verify(processor, times(MemberAvatarService.MAX_FAILURES)).process(any());
    nothingStored();

    now[0] = NOW.plus(Duration.ofHours(24));
    when(repository.eventsSince(member, "AVATAR_CHANGED", NOW)).thenReturn(0);
    service.upload(member, session, images);
    assertEquals(1, store.objects.size());
  }

  @Test
  void deletingClearsTheRowAuditsAndRemovesTheObjectOnce() throws Exception {
    var service = service(store);
    service.upload(member, session, png());
    service.delete(member, session);
    service.delete(member, session);
    assertNull(column);
    assertTrue(store.objects.isEmpty());
    verify(repository).updateAvatarKey(member, null);
    verify(repository).event(member, member, "AVATAR_REMOVED", NOW);
  }

  @Test
  void deletingWithoutAPictureChangesNothing() {
    service(store).delete(member, session);
    nothingStored();
  }

  @Test
  void aFailedRemovalFromStorageStillDeletesThePicture() throws Exception {
    var service = service(store);
    service.upload(member, session, png());
    String old = column;
    store.failDelete = true;
    service.delete(member, session);
    assertNull(column);
    assertEquals(Set.of(old), deletions.pending);
  }

  @Test
  void theRoleIsCheckedBeforeAnythingIsReadOrStored() throws Exception {
    doThrow(new IllegalStateException("refused")).when(actors).requireRole(member, session, "MEMBER");
    var images = png();
    assertThrows(IllegalStateException.class, () -> service(store).upload(member, session, images));
    assertThrows(IllegalStateException.class, () -> service(store).delete(member, session));
    verifyNoInteractions(repository);
    assertTrue(store.objects.isEmpty());
  }
}
