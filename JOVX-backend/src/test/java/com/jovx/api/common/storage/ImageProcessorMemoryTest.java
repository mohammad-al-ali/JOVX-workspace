package com.jovx.api.common.storage;

import static org.junit.jupiter.api.Assertions.*;

import java.io.File;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.TimeUnit;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.io.TempDir;

/** Processes the largest accepted images in a separate JVM with a small heap. */
class ImageProcessorMemoryTest {
  @TempDir Path temp;

  /** Runs in the small JVM: processes every file given, all at once, through one shared processor. */
  public static final class Probe {
    public static void main(String[] files) throws Exception {
      var processor = new ImageProcessor();
      var failures = new ArrayList<Throwable>();
      var threads = new ArrayList<Thread>();
      for (String file : files) {
        byte[] bytes = Files.readAllBytes(Path.of(file));
        var thread = new Thread(() -> {
          try {
            if (processor.process(bytes).bytes().length == 0) throw new IllegalStateException("empty");
          } catch (Throwable e) {
            synchronized (failures) {
              failures.add(e);
            }
          }
        });
        threads.add(thread);
        thread.start();
      }
      for (var thread : threads) thread.join();
      failures.forEach(Throwable::printStackTrace);
      System.exit(failures.isEmpty() ? 0 : 1);
    }
  }

  private String file(String name, byte[] bytes) throws Exception {
    assertTrue(bytes.length <= ImageProcessor.MAX_BYTES, name + " must pass the size limit");
    return Files.write(temp.resolve(name), bytes).toString();
  }

  private void runInSmallHeap(String heap, List<String> files) throws Exception {
    var command = new ArrayList<>(List.of(
        Path.of(System.getProperty("java.home"), "bin", "java").toString(), "-Xmx" + heap, "-Djava.awt.headless=true",
        "-cp", System.getProperty("java.class.path"), Probe.class.getName()));
    command.addAll(files);
    var log = new File(temp.toFile(), "probe.log");
    var process = new ProcessBuilder(command).redirectErrorStream(true).redirectOutput(log).start();
    assertTrue(process.waitFor(120, TimeUnit.SECONDS), "the probe did not finish");
    assertEquals(0, process.exitValue(), Files.readString(log.toPath(), StandardCharsets.UTF_8));
  }

  /** 6324 x 6324 at 16 bits is 320 MB when decoded whole. */
  @Test
  void theLargestSixteenBitPngsFitInASmallHeap() throws Exception {
    String png = file("deep.png", ImageFixtures.rgbaPng(6324, 6324, 16));
    runInSmallHeap("128m", List.of(png, png, png, png, png));
  }

  @Test
  void theLargestProgressiveJpegsFitInASmallHeap() throws Exception {
    String jpeg = file("progressive.jpg", JpegFixtures.jpeg(3264, 2448, true));
    runInSmallHeap("128m", List.of(jpeg, jpeg, jpeg, jpeg, jpeg));
  }
}
