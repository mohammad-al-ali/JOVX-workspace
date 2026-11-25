package com.jovx.api.openapi;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.nio.file.Path;
import java.security.KeyPair;
import java.security.KeyPairGenerator;
import java.util.Base64;
import javax.sql.DataSource;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.boot.test.web.server.LocalServerPort;
import org.springframework.context.annotation.Bean;
import org.springframework.jdbc.datasource.DriverManagerDataSource;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.context.DynamicPropertyRegistry;
import org.springframework.test.context.DynamicPropertySource;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.SerializationFeature;
import tools.jackson.databind.json.JsonMapper;

/**
 * Keeps {@code docs/openapi/openapi.json} (the contract the Dart client is generated from) identical to what the
 * code produces. No database is needed: the DataSource is a lazy stand-in that is never asked for a connection.
 *
 * <p>After changing an endpoint run {@code .\mvnw.cmd test -Dtest=OpenApiContractTest -Dopenapi.write=true},
 * review the diff of the JSON file, then regenerate the Dart client (see docs/openapi/README.md).
 */
@SpringBootTest(webEnvironment = SpringBootTest.WebEnvironment.RANDOM_PORT,
    properties = "spring.main.allow-bean-definition-overriding=true")
@ActiveProfiles("local-postgres")
class OpenApiContractTest {
    static final Path CONTRACT = Path.of("docs", "openapi", "openapi.json");
    static final JsonMapper JSON = JsonMapper.builder().enable(SerializationFeature.INDENT_OUTPUT).build();

    @LocalServerPort int port;
    @Autowired DataSource source;

    @TestConfiguration
    static class Stub {
        /** Same bean name as the production pool so it replaces it instead of adding a second DataSource. */
        @Bean DataSource identityDataSource() {
            return new DriverManagerDataSource("jdbc:postgresql://127.0.0.1:1/openapi_contract_only", "unused", "unused");
        }
    }

    @DynamicPropertySource
    static void properties(DynamicPropertyRegistry registry) throws Exception {
        var generator = KeyPairGenerator.getInstance("RSA");
        generator.initialize(2048);
        KeyPair keys = generator.generateKeyPair();
        Path publicKey = pem("jovx-openapi-public-", "PUBLIC KEY", keys.getPublic().getEncoded());
        Path privateKey = pem("jovx-openapi-private-", "PRIVATE KEY", keys.getPrivate().getEncoded());
        registry.add("jovx.security.jwt.public-key", () -> publicKey.toUri().toString());
        registry.add("jovx.security.jwt.private-key", () -> privateKey.toUri().toString());
        registry.add("jovx.database.url", () -> "jdbc:postgresql://127.0.0.1:1/openapi_contract_only");
        registry.add("jovx.database.username", () -> "unused");
        registry.add("jovx.database.password", () -> "unused");
        registry.add("jovx.notifications.dispatch-enabled", () -> "false");
        registry.add("jovx.wallets.low-balance-alerts-enabled", () -> "false");
        registry.add("jovx.membership.expiry-reminders-enabled", () -> "false");
        registry.add("jovx.storage.cleanup-enabled", () -> "false");
        registry.add("springdoc.api-docs.enabled", () -> "true");
    }

    static Path pem(String prefix, String label, byte[] der) throws Exception {
        Path file = Files.createTempFile(prefix, ".pem");
        String body = Base64.getMimeEncoder(64, new byte[] {'\n'}).encodeToString(der);
        Files.writeString(file, "-----BEGIN " + label + "-----\n" + body + "\n-----END " + label + "-----\n");
        file.toFile().deleteOnExit();
        return file;
    }

    @Test
    void committedContractMatchesTheCode() throws Exception {
        var response = HttpClient.newHttpClient().send(
            HttpRequest.newBuilder(URI.create("http://127.0.0.1:" + port + "/v3/api-docs")).GET().build(),
            HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
        assertEquals(200, response.statusCode());
        JsonNode generated = JSON.readTree(response.body());

        if (Boolean.getBoolean("openapi.write")) {
            Files.createDirectories(CONTRACT.getParent());
            Files.writeString(CONTRACT, JSON.writeValueAsString(generated) + "\n", StandardCharsets.UTF_8);
            return;
        }
        assertTrue(generated.path("paths").size() > 20, "the contract should describe the API");
        assertTrue(generated.path("paths").has("/api/v1/auth/login"));
        assertTrue(generated.path("components").path("schemas").has("ApiError"));
        assertTrue(generated.path("components").path("securitySchemes").has("bearer"));

        assertTrue(Files.exists(CONTRACT), "Missing " + CONTRACT + "; run with -Dopenapi.write=true");
        assertEquals(JSON.readTree(Files.readString(CONTRACT, StandardCharsets.UTF_8)), generated,
            "docs/openapi/openapi.json is stale. Re-run with -Dopenapi.write=true, review the diff, regenerate clients.");
    }
}
