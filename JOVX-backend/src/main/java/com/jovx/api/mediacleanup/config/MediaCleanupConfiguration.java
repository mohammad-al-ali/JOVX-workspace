package com.jovx.api.mediacleanup.config;

import javax.sql.DataSource;
import org.springframework.context.annotation.*;
import org.springframework.jdbc.support.JdbcTransactionManager;
import org.springframework.scheduling.annotation.EnableScheduling;
import org.springframework.transaction.support.TransactionTemplate;

@Configuration(proxyBeanMethods = false)
@Profile("local-postgres")
@EnableScheduling
public class MediaCleanupConfiguration {
  /** Same DataSource as the other modules, so scheduling a removal joins their transaction. */
  @Bean("mediaCleanupTransactions")
  TransactionTemplate transactions(DataSource source) {
    return new TransactionTemplate(new JdbcTransactionManager(source));
  }
}
