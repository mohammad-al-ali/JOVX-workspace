package com.jovx.api.openapi;

import io.swagger.v3.oas.models.Components;
import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Info;
import io.swagger.v3.oas.models.media.Content;
import io.swagger.v3.oas.models.media.IntegerSchema;
import io.swagger.v3.oas.models.media.MediaType;
import io.swagger.v3.oas.models.media.ObjectSchema;
import io.swagger.v3.oas.models.media.StringSchema;
import io.swagger.v3.oas.models.media.Schema;
import io.swagger.v3.oas.models.responses.ApiResponse;
import io.swagger.v3.oas.models.security.SecurityRequirement;
import io.swagger.v3.oas.models.security.SecurityScheme;
import io.swagger.v3.oas.models.servers.Server;
import org.springdoc.core.customizers.OpenApiCustomizer;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Publishes the API contract at {@code /v3/api-docs} when {@code springdoc.api-docs.enabled=true}.
 * The Dart client for both Flutter apps is generated from this document (ADR 0003).
 */
@Configuration(proxyBeanMethods = false)
class OpenApiConfiguration {
    static final String BEARER = "bearer";
    static final String ERROR_SCHEMA = "ApiError";

    @Bean
    OpenAPI jovxOpenApi(@Value("${spring.application.name:JovxApi}") String name) {
        return new OpenAPI()
            .info(new Info().title(name).version("v1")
                .description("JOVX platform API for the Member and Admin apps. Errors always use the ApiError schema."))
            .components(new Components()
                .addSecuritySchemes(BEARER, new SecurityScheme()
                    .type(SecurityScheme.Type.HTTP).scheme("bearer").bearerFormat("JWT")))
            .addSecurityItem(new SecurityRequirement().addList(BEARER));
    }

    /** Documents the uniform error body on every operation so generated clients model failures once. */
    @Bean
    OpenApiCustomizer errorResponses() {
        return api -> {
            // springdoc rebuilds components from the scanned controllers, so the shared schema is added last.
            api.getComponents().addSchemas(ERROR_SCHEMA, new ObjectSchema()
                .addProperty("code", new StringSchema().description("Stable machine-readable error identifier"))
                .addProperty("status", new IntegerSchema().format("int32").description("HTTP status"))
                .addRequiredItem("code").addRequiredItem("status"));
            // Relative server: the document must not embed whatever host/port served it (keeps the contract stable).
            api.setServers(java.util.List.of(new Server().url("/")));
            if (api.getPaths() == null) return;
            api.getPaths().values().forEach(path -> path.readOperations().forEach(operation -> {
                // Spring reports "*/*" when a controller does not pin produces=; every response here is JSON.
                operation.getResponses().values().forEach(response -> {
                    Content content = response.getContent();
                    if (content != null && content.containsKey("*/*")) {
                        MediaType any = content.remove("*/*");
                        content.addMediaType("application/json", any);
                    }
                });
                for (String status : new String[] {"400", "401", "403", "404", "409"}) {
                    if (operation.getResponses().containsKey(status)) continue;
                    operation.getResponses().addApiResponse(status, new ApiResponse()
                        .description("Error")
                        .content(new Content().addMediaType("application/json",
                            new MediaType().schema(new Schema<>().$ref("#/components/schemas/" + ERROR_SCHEMA)))));
                }
            }));
        };
    }
}
