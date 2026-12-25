package com.jovx.api.security.internal.web;

import jakarta.servlet.http.HttpServletRequest;
import java.net.InetAddress;
import java.net.UnknownHostException;
import java.util.Collections;
import java.util.HexFormat;
import java.util.concurrent.atomic.AtomicBoolean;
import java.util.regex.Pattern;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

/**
 * The address the per-client attempt limits are counted on.
 *
 * <p>Behind a proxy the connection's address is the proxy's, so every user would share one limit. The proxy's own
 * header is read only when the deployment names it ({@code jovx.security.client-ip-header}), and it must be one the
 * proxy overwrites, such as Cloudflare's {@code CF-Connecting-IP}. {@code X-Forwarded-For} is not suitable: a caller
 * can send its own value and the proxies only append to it.
 */
public final class ClientAddress {
    private static final Logger LOG = LoggerFactory.getLogger(ClientAddress.class);
    private static final Pattern IPV4 =
        Pattern.compile("(?:(?:25[0-5]|2[0-4]\\d|1\\d\\d|[1-9]?\\d)(?:\\.(?!$)|$)){4}");
    /** A colon, and a digit or colon first: without both, Java would look the text up as a host name. */
    private static final Pattern IPV6 = Pattern.compile("(?=.*:)[0-9a-fA-F:][0-9a-fA-F:.]{1,44}");
    private final String header;
    private final AtomicBoolean warned = new AtomicBoolean();

    public ClientAddress(String header) {
        this.header = header == null ? "" : header.strip();
    }

    public String of(HttpServletRequest request) {
        if (header.isEmpty()) return request.getRemoteAddr();
        var values = Collections.list(request.getHeaders(header));
        String address = values.size() == 1 ? normalized(values.getFirst().strip()) : null;
        if (address != null) return address;
        // The value itself is not logged: it is the caller's text.
        if (warned.compareAndSet(false, true))
            LOG.warn("No usable {} header on a request: attempt limits fall back to the connection's address", header);
        return request.getRemoteAddr();
    }

    /** One spelling per client, or null when the text is not an IP address. */
    private static String normalized(String text) {
        if (IPV4.matcher(text).matches()) return text;
        if (!IPV6.matcher(text).matches()) return null;
        try {
            byte[] bytes = InetAddress.getByName(text).getAddress();
            // An IPv4 address written as IPv6 comes back as four bytes.
            if (bytes.length == 4) return InetAddress.getByAddress(bytes).getHostAddress();
            // One subscriber owns a whole /64, so counting single addresses would limit nobody.
            return HexFormat.of().formatHex(bytes, 0, 8) + "/64";
        } catch (UnknownHostException ex) {
            return null;
        }
    }
}
