import 'package:http/http.dart' as http;

/// Process-wide HTTP clients used by JOVX.
///
/// Reusing a client keeps TCP/TLS connections alive across repositories instead
/// of paying a new connection setup cost for every feature. Media downloads use
/// a dedicated shared client so a burst of images cannot interfere with API
/// request lifecycle/state while still benefiting from connection reuse.
class JovxHttpClients {
  JovxHttpClients._();

  static final http.Client api = http.Client();
  static final http.Client media = http.Client();
}
