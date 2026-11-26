package com.jovx.api.accountdeletion.config;

import io.swagger.v3.oas.models.media.JsonSchema;
import io.swagger.v3.oas.models.media.Schema;
import java.util.List;
import javax.sql.DataSource;
import org.springdoc.core.customizers.OpenApiCustomizer;
import org.springframework.context.annotation.*;
import org.springframework.jdbc.support.JdbcTransactionManager;
import org.springframework.transaction.support.TransactionTemplate;

@Configuration(proxyBeanMethods = false)
@Profile("local-postgres")
public class AccountDeletionConfiguration {
  /** Same DataSource as the other modules, so their erasure ports join the completion transaction. */
  @Bean("accountDeletionTransactions")
  TransactionTemplate transactions(DataSource source) {
    return new TransactionTemplate(new JdbcTransactionManager(source));
  }

  /** An annotation cannot declare a nullable object reference in OpenAPI 3.1: it is one of two shapes. */
  @Bean
  OpenApiCustomizer nullableDeletionRequest() {
    return api -> {
      var schemas = api.getComponents() == null ? null : api.getComponents().getSchemas();
      Schema<?> status = schemas == null ? null : schemas.get("DeletionStatusView");
      if (status == null) return;
      var nothing = new JsonSchema();
      nothing.addType("null");
      var either = new JsonSchema();
      either.setAnyOf(List.of(new JsonSchema().$ref("#/components/schemas/DeletionRequestView"), nothing));
      status.getProperties().put("request", either);
    };
  }
}
