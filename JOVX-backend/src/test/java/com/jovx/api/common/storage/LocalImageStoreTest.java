package com.jovx.api.common.storage;

import static org.junit.jupiter.api.Assertions.*;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.UUID;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

class LocalImageStoreTest {
  @TempDir Path temp;

  private static final String ID = UUID.randomUUID().toString();
  private static final String FILE = UUID.randomUUID() + ".jpg";

  @Test
  void productAndAvatarKeysAreStoredReadAndRemoved() {
    var store = new LocalImageStore(temp);
    for (String folder : List.of("products", "avatars", "ads", "store-categories", "rewards", "store-logos")) {
      String key = folder + "/" + ID + "/" + FILE;
      store.put(key, new byte[] {1, 2, 3}, "image/jpeg");
      assertArrayEquals(new byte[] {1, 2, 3}, store.read(key).orElseThrow());
      assertTrue(Files.isRegularFile(temp.resolve(key)));
      assertEquals("/api/v1/public/images/" + key, store.publicUrl(key));
      store.delete(key);
      assertTrue(store.read(key).isEmpty());
      store.delete(key); // removing a missing object is harmless
    }
  }

  @Test
  void otherKeysAreNeverReadWrittenOrDeleted() throws Exception {
    Path root = Files.createDirectory(temp.resolve("root"));
    Path outside = Files.write(temp.resolve("secret.jpg"), new byte[] {9});
    var store = new LocalImageStore(root);
    for (String key : List.of(
        "../secret.jpg",
        "avatars/../../secret.jpg",
        "avatars/" + ID + "/../../../secret.jpg",
        "avatars/..%2f..%2fsecret.jpg",
        "avatars\\" + ID + "\\" + FILE,
        "avatars/" + ID + "\\..\\..\\secret.jpg",
        "avatars/" + ".".repeat(36) + "/" + FILE,
        "avatars/" + ID + "/" + FILE + "/../secret.jpg",
        "avatars/" + ID + "/" + FILE.replace(".jpg", ".png"),
        "avatars/" + ID + "/secret.jpg",
        "avatars/" + ID.toUpperCase() + "/" + FILE,
        "avatars/" + FILE,
        "/avatars/" + ID + "/" + FILE,
        "receipts/" + ID + "/" + FILE,
        "avatarsx/" + ID + "/" + FILE,
        "store-categories/../" + ID + "/" + FILE,
        "store-category/" + ID + "/" + FILE,
        outside.toString())) {
      assertTrue(store.read(key).isEmpty(), key);
      assertThrows(IllegalArgumentException.class, () -> store.put(key, new byte[] {1}, "image/jpeg"), key);
      assertThrows(IllegalArgumentException.class, () -> store.delete(key), key);
    }
    assertArrayEquals(new byte[] {9}, Files.readAllBytes(outside));
    try (var files = Files.list(root)) {
      assertEquals(0, files.count());
    }
  }
}
