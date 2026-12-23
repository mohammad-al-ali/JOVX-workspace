package com.jovx.api.openapi;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.Map;
import java.util.Set;
import java.util.TreeSet;
import org.junit.jupiter.api.Test;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * The public stores list and the Home featured partners send null for optional store data. The Dart client
 * refuses a null in a property the contract does not mark nullable, so every such property must say
 * {@code "type": [..., "null"]}, and only those. {@link OpenApiContractTest} keeps the file equal to the code.
 */
class PublicDirectoryContractTest {
  static final Map<String, Set<String>> NULLABLE = Map.of(
      "PublicStoreItem", Set.of("logoUrl", "contactPhone", "whatsappPhone", "addressDetails", "latitude", "longitude",
          "description", "distanceMeters", "partnerId", "ratingAverage", "ratingCount", "instagramUrl", "facebookUrl",
          "websiteUrl"),
      // partnerId and the rating fields are always sent; nullable so a client generated before them keeps working.
      "FeaturedPartnerItem", Set.of("logoUrl", "partnerId", "ratingAverage", "ratingCount", "distanceMeters",
          "whatsappPhone"),
      "StoreHours", Set.of("opensAt", "closesAt"),
      "PublicStorePage", Set.of(),
      "FeaturedPartnerList", Set.of());

  @Test
  void exactlyTheOptionalPropertiesAcceptNull() throws Exception {
    JsonNode schemas = JsonMapper.builder().build()
        .readTree(Files.readString(OpenApiContractTest.CONTRACT, StandardCharsets.UTF_8))
        .path("components").path("schemas");
    NULLABLE.forEach((schema, expected) -> {
      JsonNode properties = schemas.path(schema).path("properties");
      assertTrue(properties.size() > 0, schema + " is missing from the contract");
      var nullable = new TreeSet<String>();
      for (var property : properties.properties()) {
        JsonNode type = property.getValue().path("type");
        if (type.isArray()) {
          for (JsonNode t : type) if ("null".equals(t.asString())) nullable.add(property.getKey());
        }
      }
      assertEquals(new TreeSet<>(expected), nullable, schema + ": properties that accept null");
    });
  }
}
