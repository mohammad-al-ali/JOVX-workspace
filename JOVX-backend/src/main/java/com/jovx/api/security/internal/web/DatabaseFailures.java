package com.jovx.api.security.internal.web;

import jakarta.servlet.http.HttpServletRequest;
import java.sql.SQLException;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.web.servlet.HandlerMapping;

/** Records the cause of an answer that tells the client only that the service is unavailable. */
public final class DatabaseFailures {
    private static final Logger LOG = LoggerFactory.getLogger(DatabaseFailures.class);
    private DatabaseFailures() {}

    /** Names the route pattern, never the address asked for: that can hold a card or member number. */
    public static void log(HttpServletRequest request, Exception failure) {
        Object route = request.getAttribute(HandlerMapping.BEST_MATCHING_PATTERN_ATTRIBUTE);
        LOG.error("Answered 503 to {} {} (SQLState {})", request.getMethod(),
            route == null ? "(before routing)" : route, sqlState(failure), failure);
    }

    private static String sqlState(Throwable failure) {
        for (Throwable cause = failure; cause != null; cause = cause.getCause())
            if (cause instanceof SQLException sql && sql.getSQLState() != null) return sql.getSQLState();
        return "none";
    }
}
