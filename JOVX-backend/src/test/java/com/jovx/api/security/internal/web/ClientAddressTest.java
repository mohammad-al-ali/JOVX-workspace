package com.jovx.api.security.internal.web;

import static org.junit.jupiter.api.Assertions.*;

import org.junit.jupiter.api.Test;
import org.springframework.mock.web.MockHttpServletRequest;

class ClientAddressTest {
    static final String PROXY = "10.0.0.7";
    final ClientAddress behindProxy = new ClientAddress("CF-Connecting-IP");

    static MockHttpServletRequest request(String... values) {
        var request = new MockHttpServletRequest();
        request.setRemoteAddr(PROXY);
        for (String value : values) request.addHeader("CF-Connecting-IP", value);
        return request;
    }

    @Test
    void withoutAConfiguredHeaderNothingTheCallerSendsIsRead() {
        for (String unset : new String[] {null, "", " "})
            assertEquals(PROXY, new ClientAddress(unset).of(request("203.0.113.7")));
    }

    @Test
    void twoClientsBehindOneProxyAreCountedApart() {
        assertEquals("203.0.113.7", behindProxy.of(request("203.0.113.7")));
        assertEquals("203.0.113.8", behindProxy.of(request("203.0.113.8")));
    }

    @Test
    void xForwardedForIsNeverRead() {
        var request = request("203.0.113.7");
        request.addHeader("X-Forwarded-For", "198.51.100.1");
        assertEquals("203.0.113.7", behindProxy.of(request));
        var alone = request();
        alone.addHeader("X-Forwarded-For", "198.51.100.1");
        assertEquals(PROXY, behindProxy.of(alone));
    }

    @Test
    void aMissingRepeatedOrMalformedHeaderFallsBackToTheConnection() {
        assertEquals(PROXY, behindProxy.of(request()));
        assertEquals(PROXY, behindProxy.of(request("203.0.113.7", "203.0.113.8")));
        for (String bad : new String[] {"", "example.com", "cafe", "203.0.113", "203.0.113.256", "203.0.113.7.",
            "203.0.113.7, 198.51.100.1", "1:2", ".a:1", "2001:db8::1%eth0", ":::"})
            assertEquals(PROXY, behindProxy.of(request(bad)), bad);
    }

    @Test
    void oneIpv6SubscriberIsOneClientHoweverTheAddressIsWritten() {
        String first = behindProxy.of(request("2001:db8:1:2::1"));
        assertEquals(first, behindProxy.of(request("2001:0DB8:0001:0002:ffff:ffff:ffff:ffff")));
        assertNotEquals(first, behindProxy.of(request("2001:db8:1:3::1")));
        assertEquals("203.0.113.7", behindProxy.of(request("::ffff:203.0.113.7")));
    }
}
