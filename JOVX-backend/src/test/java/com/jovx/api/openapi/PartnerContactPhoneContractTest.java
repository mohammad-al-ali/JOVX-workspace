package com.jovx.api.openapi;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.List;
import org.junit.jupiter.api.Test;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * The partner's own contact phone (the WhatsApp number, owner decision 2026-12-16) in the contract the apps are
 * generated from: its routes, the exact JSON names, and that it is nullable (a partner may have none). The public
 * item keeps the name {@code whatsappPhone}; the partner's own writes use {@code partnerContactPhone}.
 * {@link OpenApiContractTest} keeps the file equal to the code.
 */
class PartnerContactPhoneContractTest {
  private static JsonNode contract() throws Exception {
    return JsonMapper.builder().build().readTree(Files.readString(OpenApiContractTest.CONTRACT, StandardCharsets.UTF_8));
  }

  private static boolean nullable(JsonNode property) {
    JsonNode type = property.path("type");
    return type.isArray() && type.valueStream().anyMatch(t -> "null".equals(t.asString()));
  }

  @Test
  void theRoutesExistWithTheirMethods() throws Exception {
    JsonNode paths = contract().path("paths");
    assertTrue(paths.path("/api/v1/admin/partners/{partnerId}/contact-phone").has("put"));
    assertTrue(paths.path("/api/v1/partner/contact-phone").has("get"));
    assertTrue(paths.path("/api/v1/partner/contact-phone").has("put"));
    assertFalse(paths.path("/api/v1/admin/partners/{partnerId}/contact-phone").has("get"),
        "administration reads it from the partner detail and the list");
  }

  @Test
  void theWritesAndTheViewsCarryPartnerContactPhoneAndAcceptNull() throws Exception {
    JsonNode schemas = contract().path("components").path("schemas");
    for (String schema : List.of("PartnerContactPhoneRequest", "PartnerContactPhoneView", "PartnerSummary",
        "PartnerDetail", "RegisterPartnerRequest")) {
      JsonNode property = schemas.path(schema).path("properties").path("partnerContactPhone");
      assertFalse(property.isMissingNode(), schema + " has no partnerContactPhone");
      assertTrue(nullable(property), schema + ".partnerContactPhone accepts null");
      for (JsonNode required : schemas.path(schema).path("required"))
        assertFalse("partnerContactPhone".equals(required.asString()), schema + ": a partner may have none");
    }
  }

  @Test
  void thePublicItemsKeepWhatsappPhoneAndNeverCarryALoginPhone() throws Exception {
    JsonNode schemas = contract().path("components").path("schemas");
    for (String schema : List.of("PublicStoreItem", "FeaturedPartnerItem")) {
      JsonNode properties = schemas.path(schema).path("properties");
      assertTrue(nullable(properties.path("whatsappPhone")), schema + ".whatsappPhone accepts null");
      for (String forbidden : List.of("phone", "loginPhone", "accountId", "ownerName", "partnerContactPhone"))
        assertFalse(properties.has(forbidden), schema + " must not expose " + forbidden);
    }
    assertEquals(List.of(), schemas.path("PublicStoreItem").path("required").valueStream()
        .filter(r -> "whatsappPhone".equals(r.asString())).toList());
  }
}
