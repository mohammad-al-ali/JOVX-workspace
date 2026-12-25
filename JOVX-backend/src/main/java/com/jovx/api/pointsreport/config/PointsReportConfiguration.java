package com.jovx.api.pointsreport.config;

import javax.sql.DataSource;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.context.annotation.Profile;
import org.springframework.jdbc.support.JdbcTransactionManager;
import org.springframework.transaction.TransactionDefinition;
import org.springframework.transaction.support.TransactionTemplate;

@Configuration(proxyBeanMethods = false)
@Profile("local-postgres")
public class PointsReportConfiguration {
  /** One snapshot for all reads: points moving while they are added up are counted once. */
  @Bean("pointsReportTransactions")
  TransactionTemplate transactions(DataSource source) {
    var template = new TransactionTemplate(new JdbcTransactionManager(source));
    template.setIsolationLevel(TransactionDefinition.ISOLATION_REPEATABLE_READ);
    return template;
  }
}
