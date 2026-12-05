package com.jovx.api.openapi;

import static org.junit.jupiter.api.Assertions.assertEquals;

import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.List;
import org.junit.jupiter.api.Test;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.json.JsonMapper;

/**
 * Needs no server. A property that may be null must not be listed in its schema's {@code required}: the shared Dart
 * runtime drops null-valued keys from every answer and the generator marks required keys {@code @JsonKey(required:
 * true)}, so the app would reject a valid answer (the public stores incident, then the ratings DTOs).
 */
class NullableNotRequiredContractTest {

    @Test
    void noNullablePropertyIsRequired() throws Exception {
        JsonNode contract = JsonMapper.builder().build()
            .readTree(Files.readString(OpenApiContractTest.CONTRACT, StandardCharsets.UTF_8));
        List<String> wrong = new ArrayList<>();
        for (var schema : contract.path("components").path("schemas").properties()) {
            JsonNode properties = schema.getValue().path("properties");
            for (JsonNode required : schema.getValue().path("required")) {
                JsonNode type = properties.path(required.asString()).path("type");
                boolean nullable = type.isArray()
                    ? type.valueStream().anyMatch(t -> "null".equals(t.asString()))
                    : "null".equals(type.asString());
                String name = schema.getKey() + "." + required.asString();
                if (nullable) wrong.add(name);
            }
        }
        assertEquals(List.of(), wrong, "Nullable properties listed as required; drop them from requiredProperties");
    }
}
