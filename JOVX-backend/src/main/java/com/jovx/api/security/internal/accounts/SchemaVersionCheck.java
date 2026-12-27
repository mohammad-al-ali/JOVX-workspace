package com.jovx.api.security.internal.accounts;

import java.io.IOException;
import java.sql.SQLException;
import java.util.Objects;
import java.util.Set;
import java.util.TreeSet;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import javax.sql.DataSource;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.core.io.support.PathMatchingResourcePatternResolver;
import org.springframework.dao.DataAccessException;
import org.springframework.jdbc.core.JdbcTemplate;

/**
 * Refuses to start on a database that lacks a migration this build carries. Migrations are applied by hand
 * ({@code backend-migrate}), so a forgotten one would otherwise show only as failing requests. It reads Flyway's
 * history and never applies anything. A database ahead of the build is fine: migrations go first.
 */
final class SchemaVersionCheck {
    private static final Logger LOG = LoggerFactory.getLogger(SchemaVersionCheck.class);
    private static final Pattern NAME = Pattern.compile("V(\\d+)__.+\\.sql");
    /** Undefined table, insufficient privilege, invalid schema: the history cannot be read by this user. */
    private static final Set<String> UNREADABLE = Set.of("42P01", "42501", "3F000");
    private SchemaVersionCheck() {}

    static void verify(DataSource source) { verify(source, packaged()); }

    static void verify(DataSource source, Set<Integer> packaged) {
        var missing = new TreeSet<>(packaged);
        try {
            new JdbcTemplate(source).query(
                "SELECT version,type FROM flyway_schema_history WHERE success=? AND version IS NOT NULL",
                row -> {
                    String version = row.getString(1);
                    if (!version.matches("\\d{1,9}")) return;
                    int number = Integer.parseInt(version);
                    // A baseline stands for every migration up to its number.
                    if ("BASELINE".equals(row.getString(2))) missing.headSet(number, true).clear();
                    else missing.remove(number);
                }, true);
        } catch (DataAccessException ex) {
            if (!unreadable(ex)) throw ex;
            // Not proof of a missing migration, so it does not take a working server down.
            LOG.error("Schema version NOT checked: this database user cannot read flyway_schema_history."
                + " Grant it SELECT on that table.", ex);
            return;
        }
        if (!missing.isEmpty())
            throw new IllegalStateException("The database is behind this build. Not applied: "
                + missing.stream().map(n -> "V" + n).collect(Collectors.joining(", "))
                + ". Run the backend-migrate workflow, then start again (docs/deploy.md).");
        LOG.info("Database schema has every migration of this build (up to V{})", packaged.stream().max(Integer::compare).orElseThrow());
    }

    static Set<Integer> packaged() {
        var numbers = new TreeSet<Integer>();
        try {
            for (var file : new PathMatchingResourcePatternResolver().getResources("classpath:db/postgresql/V*.sql")) {
                var name = NAME.matcher(Objects.requireNonNull(file.getFilename()));
                if (name.matches()) numbers.add(Integer.parseInt(name.group(1)));
            }
        } catch (IOException ex) {
            throw new IllegalStateException("Cannot list the packaged migrations", ex);
        }
        if (numbers.isEmpty()) throw new IllegalStateException("This build carries no migrations: db/postgresql is missing");
        return numbers;
    }

    private static boolean unreadable(Throwable failure) {
        for (Throwable cause = failure; cause != null; cause = cause.getCause())
            if (cause instanceof SQLException sql && sql.getSQLState() != null) return UNREADABLE.contains(sql.getSQLState());
        return false;
    }
}
