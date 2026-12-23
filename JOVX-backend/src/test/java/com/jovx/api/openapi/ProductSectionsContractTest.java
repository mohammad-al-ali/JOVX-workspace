package com.jovx.api.openapi;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.List;
import org.junit.jupiter.api.Test;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * A Store category's products in sections, one per partner (owner decisions 2026-12-15): both routes, their query
 * parameters, the section and page schemas, and the rules in words. {@link OpenApiContractTest} keeps the file
 * equal to the code.
 */
class ProductSectionsContractTest {
  static JsonNode contract() throws Exception {
    return JsonMapper.builder().build().readTree(Files.readString(OpenApiContractTest.CONTRACT, StandardCharsets.UTF_8));
  }

  static List<String> required(JsonNode schema) {
    var names = new ArrayList<String>();
    for (JsonNode n : schema.path("required")) names.add(n.asString());
    return names.stream().sorted().toList();
  }

  @Test
  void bothRoutesTakeTheCategoryAndPageInSectionsAndSayWhatTheyDo() throws Exception {
    var contract = contract();
    for (String path : List.of("/api/v1/public/products/by-partner", "/api/v1/member/products/by-partner")) {
      var get = contract.path("paths").path(path).path("get");
      assertTrue(get.has("operationId"), path + " is missing from the contract");
      var parameters = new ArrayList<String>();
      for (JsonNode p : get.path("parameters")) {
        parameters.add(p.path("name").asString());
        if ("categoryId".equals(p.path("name").asString()))
          assertTrue(p.path("required").asBoolean(false), path + ": categoryId is required");
        else assertTrue(!p.path("required").asBoolean(false), path + ": " + p.path("name").asString() + " is optional");
      }
      assertEquals(List.of("categoryId", "cityId", "offset", "limit"), parameters, path);
      String text = get.path("description").asString();
      for (String rule : List.of("one per partner", "gold partners first", "at most 6", "daily turns", "out of stock is not returned",
          "productCount", "view all", "storeIds", "no section", "nextOffset", "INVALID_QUERY"))
        assertTrue(text.contains(rule), path + ": the description misses '" + rule + "'");
      assertEquals("#/components/schemas/PartnerSectionPage",
          get.path("responses").path("200").path("content").path("application/json").path("schema").path("$ref").asString(), path);
      assertTrue(get.path("responses").has("400"), path);
    }
    assertTrue(contract.path("paths").path("/api/v1/member/products/by-partner").path("get").path("description").asString()
        .contains("favourite"));
  }

  @Test
  void theSectionAndThePageHaveTheAgreedShape() throws Exception {
    var schemas = contract().path("components").path("schemas");
    var section = schemas.path("PartnerProductSection");
    assertEquals(List.of("partnerId", "partnerName", "productCount", "products", "storeIds", "tier"), required(section));
    assertEquals("#/components/schemas/PublicProductView", section.path("properties").path("products").path("items").path("$ref").asString(),
        "products have the shape of the product list");
    assertEquals("uuid", section.path("properties").path("storeIds").path("items").path("format").asString());
    assertEquals("int32", section.path("properties").path("productCount").path("format").asString());

    var page = schemas.path("PartnerSectionPage");
    assertEquals(List.of("limit", "offset", "sections", "total"), required(page), "nextOffset is the only optional one");
    var next = page.path("properties").path("nextOffset").path("type");
    assertTrue(next.isArray() && next.size() == 2, "nextOffset accepts null: " + next);
    assertEquals("#/components/schemas/PartnerProductSection", page.path("properties").path("sections").path("items").path("$ref").asString());
  }
}
