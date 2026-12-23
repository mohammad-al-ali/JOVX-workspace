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
 * The Store's product list names its RANDOM order in the contract (owner decisions 2026-12-15), on the public and the
 * member route alike: the sort value, the seed with the same shape as the stores list, and the rules in words.
 * {@link OpenApiContractTest} keeps the file equal to the code.
 */
class ProductOrderContractTest {
  static JsonNode parameter(String path, String name) throws Exception {
    JsonNode contract = JsonMapper.builder().build()
        .readTree(Files.readString(OpenApiContractTest.CONTRACT, StandardCharsets.UTF_8));
    for (JsonNode p : contract.path("paths").path(path).path("get").path("parameters"))
      if (name.equals(p.path("name").asString())) return p;
    throw new AssertionError(path + " has no parameter " + name);
  }

  @Test
  void bothRoutesAcceptTheRandomSortAndTheSeedAndDescribeThem() throws Exception {
    for (String path : List.of("/api/v1/public/products", "/api/v1/member/products")) {
      var sort = parameter(path, "sort");
      var values = new ArrayList<String>();
      for (JsonNode v : sort.path("schema").path("enum")) values.add(v.asString());
      assertEquals(List.of("NEWEST", "PRICE_ASC", "PRICE_DESC", "SAVING_DESC", "POINTS_DESC", "NAME",
          "DISCOUNT_PERCENT_DESC", "RECOMMENDED", "RANDOM"), values, path);
      String text = sort.path("description").asString();
      for (String rule : List.of("needs seed", "four random products of the gold partners",
          "then four of the silver partners", "then of the bronze partners", "then of the regular partners",
          "no product appears twice", "decided by the seed alone", "a new seed gives a new front",
          "whose name starts with it come first", "out of stock is not returned"))
        assertTrue(text.contains(rule), path + ": the sort description misses '" + rule + "'");
      assertTrue(parameter(path, "inStock").path("description").asString().contains("Accepted and ignored"),
          path + ": inStock is still accepted, for the released app");

      var seed = parameter(path, "seed");
      assertEquals("integer", seed.path("schema").path("type").asString(), path);
      assertEquals("int32", seed.path("schema").path("format").asString(), path);
      assertEquals(0, seed.path("schema").path("minimum").asInt(), path);
      assertEquals(2147483647L, seed.path("schema").path("maximum").asLong(), path);
      assertTrue(!seed.path("required").asBoolean(false), path + ": the seed is optional in the contract");
      assertTrue(seed.path("description").asString().contains("Required with RANDOM"), path);
    }
  }
}
