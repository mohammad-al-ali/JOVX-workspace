package com.jovx.api.memberlocation.config;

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
public class MemberLocationConfiguration {
  /** Same DataSource as the other modules, so member locks and the save limit join its transactions. */
  @Bean("memberLocationTransactions")
  TransactionTemplate transactions(DataSource source) {
    return new TransactionTemplate(new JdbcTransactionManager(source));
  }

  /** An annotation cannot declare a nullable object reference in OpenAPI 3.1: it is one of two shapes. */
  @Bean
  OpenApiCustomizer nullableMemberLocation() {
    return api -> {
      var schemas = api.getComponents() == null ? null : api.getComponents().getSchemas();
      Schema<?> view = schemas == null ? null : schemas.get("MemberLocationView");
      if (view == null) return;
      var nothing = new JsonSchema();
      nothing.addType("null");
      var either = new JsonSchema();
      either.setAnyOf(List.of(new JsonSchema().$ref("#/components/schemas/SavedLocationView"), nothing));
      view.getProperties().put("location", either);
    };
  }
}
