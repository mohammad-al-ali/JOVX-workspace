package com.jovx.api.security.internal.accounts;

import static org.junit.jupiter.api.Assertions.*;

import com.jovx.api.security.RecordedDatabase;
import java.sql.SQLException;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Set;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mockito;
import org.springframework.boot.test.system.CapturedOutput;
import org.springframework.boot.test.system.OutputCaptureExtension;
import org.springframework.dao.DataAccessException;

@ExtendWith(OutputCaptureExtension.class)
class SchemaVersionCheckTest {
    final RecordedDatabase database = new RecordedDatabase();

    void applied(String... versions) {
        List<Object[]> rows = Arrays.stream(versions).map(v -> new Object[] {v, "SQL"}).toList();
        database.rows = sql -> rows;
    }

    @Test
    void aDatabaseWithEveryMigrationOrMoreIsAccepted() {
        applied("1", "2", "3");
        SchemaVersionCheck.verify(database.source, Set.of(1, 2, 3));
        applied("1", "2", "3", "4", "4.1");
        SchemaVersionCheck.verify(database.source, Set.of(1, 2, 3));
        assertTrue(database.log.isEmpty(), "the check only reads");
    }

    @Test
    void everyMissingMigrationIsNamedIncludingOneInTheMiddle() {
        applied("1", "3");
        var refused = assertThrows(IllegalStateException.class,
            () -> SchemaVersionCheck.verify(database.source, Set.of(1, 2, 3, 4)));
        assertTrue(refused.getMessage().contains("Not applied: V2, V4."), refused.getMessage());
        assertTrue(refused.getMessage().contains("backend-migrate"), refused.getMessage());
    }

    @Test
    void aBaselineStandsForWhatCameBeforeIt() {
        database.rows = sql -> Collections.singletonList(new Object[] {"2", "BASELINE"});
        SchemaVersionCheck.verify(database.source, Set.of(1, 2));
        assertThrows(IllegalStateException.class, () -> SchemaVersionCheck.verify(database.source, Set.of(1, 2, 3)));
    }

    @Test
    void aHistoryThisUserCannotReadIsReportedButDoesNotStopTheServer(CapturedOutput output) throws Exception {
        for (String state : List.of("42P01", "42501")) {
            Mockito.doThrow(new SQLException("refused", state)).when(database.source).getConnection();
            SchemaVersionCheck.verify(database.source, Set.of(1));
        }
        assertTrue(output.getAll().contains("Schema version NOT checked"), output.getAll());
    }

    @Test
    void anUnreachableDatabaseIsNotMistakenForAnUnreadableHistory() throws Exception {
        Mockito.doThrow(new SQLException("connection refused", "08001")).when(database.source).getConnection();
        assertThrows(DataAccessException.class, () -> SchemaVersionCheck.verify(database.source, Set.of(1)));
    }

    @Test
    void theMigrationsOfThisBuildAreFound() {
        var packaged = SchemaVersionCheck.packaged();
        assertTrue(packaged.contains(1));
        assertTrue(packaged.contains(47));
    }
}
