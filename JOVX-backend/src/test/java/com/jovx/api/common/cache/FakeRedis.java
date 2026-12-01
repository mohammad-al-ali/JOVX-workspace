package com.jovx.api.common.cache;

import java.io.BufferedInputStream;
import java.io.ByteArrayOutputStream;
import java.io.Closeable;
import java.io.EOFException;
import java.io.IOException;
import java.io.InputStream;
import java.net.InetAddress;
import java.net.ServerSocket;
import java.net.Socket;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.CopyOnWriteArrayList;

/**
 * A tiny stand-in for a Redis server on a local port. It speaks enough of the wire protocol for Lettuce
 * to connect and answers GET and the two scripts of {@link RedisSharedCache} by their meaning; it does not
 * run Lua. It proves how the cache calls Redis and reacts to it, not that Redis accepts the scripts.
 */
final class FakeRedis implements Closeable {
  private static final String NL = "\r\n";
  final Map<String, String> data = new ConcurrentHashMap<>();
  final List<String> seen = new CopyOnWriteArrayList<>();
  /** true = commands are read but not answered until it is false again (a hung server). */
  volatile boolean silent;
  private final ServerSocket server;
  private final List<Socket> sockets = new CopyOnWriteArrayList<>();

  FakeRedis() throws IOException {
    server = new ServerSocket(0, 50, InetAddress.getLoopbackAddress());
    daemon(() -> {
      try {
        while (true) {
          Socket socket = server.accept();
          sockets.add(socket);
          daemon(() -> serve(socket));
        }
      } catch (IOException closed) {
        // the test is over
      }
    });
  }

  String url() {
    return "redis://127.0.0.1:" + server.getLocalPort();
  }

  long count(String command) {
    return seen.stream().filter(command::equals).count();
  }

  private void serve(Socket socket) {
    try (socket) {
      var in = new BufferedInputStream(socket.getInputStream());
      var out = socket.getOutputStream();
      while (true) {
        int parts = Integer.parseInt(line(in).substring(1));
        var args = new ArrayList<String>();
        for (int i = 0; i < parts; i++) {
          byte[] value = in.readNBytes(Integer.parseInt(line(in).substring(1)));
          in.read();
          in.read();
          args.add(new String(value, StandardCharsets.UTF_8));
        }
        String command = args.get(0).toUpperCase();
        String reply;
        if (command.equals("HELLO")) {
          reply = "-ERR unknown command HELLO" + NL; // Lettuce falls back to the older protocol
        } else if (command.equals("GET") || command.equals("EVAL")) {
          while (silent) sleep(); // like a hung server: the answer comes late, in order
          reply = command.equals("GET") ? get(args.get(1)) : eval(args);
        } else {
          reply = "+OK" + NL;
        }
        out.write(reply.getBytes(StandardCharsets.UTF_8));
        out.flush();
      }
    } catch (IOException | RuntimeException gone) {
      // the client left or the test closed the server
    }
  }

  private String get(String key) {
    seen.add("GET");
    String value = data.get(key);
    return value == null ? "$-1" + NL : "$" + value.getBytes(StandardCharsets.UTF_8).length + NL + value + NL;
  }

  /** EVAL script numkeys gen data [expected value ttl]. */
  private String eval(List<String> args) {
    String gen = args.get(3), entry = args.get(4);
    if (args.get(1).equals(RedisSharedCache.INVALIDATE)) {
      seen.add("INVALIDATE");
      data.merge(gen, "1", (old, one) -> Long.toString(Long.parseLong(old) + 1));
      data.remove(entry);
      return ":1" + NL;
    }
    boolean current = data.getOrDefault(gen, "0").equals(args.get(5));
    seen.add(current ? "PUT stored" : "PUT dropped");
    if (current) data.put(entry, args.get(6));
    return (current ? ":1" : ":0") + NL;
  }

  private static void sleep() {
    try {
      Thread.sleep(5);
    } catch (InterruptedException e) {
      Thread.currentThread().interrupt();
      throw new IllegalStateException(e);
    }
  }

  private static String line(InputStream in) throws IOException {
    var bytes = new ByteArrayOutputStream();
    for (int c; (c = in.read()) != -1; ) {
      if (c == '\r') {
        in.read();
        return bytes.toString(StandardCharsets.UTF_8);
      }
      bytes.write(c);
    }
    throw new EOFException();
  }

  private static void daemon(Runnable work) {
    var thread = new Thread(work, "fake-redis");
    thread.setDaemon(true);
    thread.start();
  }

  @Override
  public void close() throws IOException {
    server.close();
    for (var socket : sockets) socket.close();
  }
}
