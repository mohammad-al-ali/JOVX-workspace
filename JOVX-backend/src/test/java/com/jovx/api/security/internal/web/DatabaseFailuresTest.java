package com.jovx.api.security.internal.web;

import static org.junit.jupiter.api.Assertions.*;

import java.sql.SQLException;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.jdbc.BadSqlGrammarException;
import org.springframework.mock.web.MockHttpServletRequest;
import org.springframework.web.servlet.HandlerMapping;

@ExtendWith(OutputCaptureExtension.class)
class DatabaseFailuresTest {
    @Test
    void aRefusedStatementAnswers503AndLeavesItsCauseInTheLog(CapturedOutput output) {
        var request = new MockHttpServletRequest("GET", "/api/v1/things/JVX-000123");
        request.setAttribute(HandlerMapping.BEST_MATCHING_PATTERN_ATTRIBUTE, "/api/v1/things/{number}");
        var failure = new BadSqlGrammarException("query", "SELECT audience FROM points_banner",
            new SQLException("column \"audience\" does not exist", "42703"));

        var answer = new ApiErrors().database(failure, request);

        assertEquals(503, answer.getStatusCode().value());
        assertEquals("SERVICE_UNAVAILABLE", answer.getBody().code());
        String log = output.getAll();
        assertTrue(log.contains("GET /api/v1/things/{number} (SQLState 42703)"), log);
        assertTrue(log.contains("column \"audience\" does not exist"), log);
        assertFalse(log.contains("JVX-000123"), "the requested address can identify a member");
    }

    @Test
    void aFailureBeforeRoutingWithoutAnSqlStateIsStillRecorded(CapturedOutput output) {
        DatabaseFailures.log(new MockHttpServletRequest("POST", "/api/v1/auth/login"), new IllegalStateException("pool closed"));
        assertTrue(output.getAll().contains("POST (before routing) (SQLState none)"), output.getAll());
        assertTrue(output.getAll().contains("pool closed"));
    }
}
