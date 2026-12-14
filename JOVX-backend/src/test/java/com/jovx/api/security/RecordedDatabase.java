package com.jovx.api.security;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyInt;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.*;

import java.sql.*;
import java.util.*;
import java.util.function.Function;
import javax.sql.DataSource;

/**
 * A JDBC connection that records writes, their parameters and transaction outcomes in order, and answers
 * queries from the test. For checking what a service does without a database.
 */
public final class RecordedDatabase {
  /** Writes as {@code sql [parameters]}, plus {@code commit} and {@code rollback}. */
  public final List<String> log = Collections.synchronizedList(new ArrayList<>());
  /** Queries, in the same form. */
  public final List<String> queries = Collections.synchronizedList(new ArrayList<>());
  public final DataSource source = mock(DataSource.class);
  /** The rows a query returns, each as its column values in order; none by default. */
  public Function<String, List<Object[]>> rows = sql -> List.of();
  /** The number of rows a write changes; one by default. */
  public Function<String, Integer> updates = sql -> 1;
  private final Connection connection = mock(Connection.class);

  public RecordedDatabase() {
    try {
      // Both asked for when a parameter is null.
      var metadata = mock(DatabaseMetaData.class);
      when(metadata.getDriverName()).thenReturn("PostgreSQL JDBC Driver");
      when(connection.getMetaData()).thenReturn(metadata);
      when(source.getConnection()).thenReturn(connection);
      when(connection.getAutoCommit()).thenReturn(true);
      doAnswer(i -> log.add("commit")).when(connection).commit();
      doAnswer(i -> log.add("rollback")).when(connection).rollback();
      when(connection.prepareStatement(anyString())).thenAnswer(i -> statement(i.getArgument(0)));
    } catch (SQLException e) {
      throw new IllegalStateException(e);
    }
  }

  public List<String> writes(String fragment) {
    return List.copyOf(log).stream().filter(l -> l.contains(fragment)).toList();
  }

  private PreparedStatement statement(String sql) throws SQLException {
    var statement = mock(PreparedStatement.class);
    when(statement.getConnection()).thenReturn(connection);
    when(statement.getParameterMetaData()).thenReturn(mock(ParameterMetaData.class));
    var parameters = new TreeMap<Integer, Object>();
    doAnswer(i -> parameters.put(i.getArgument(0), i.getArgument(1))).when(statement).setString(anyInt(), any());
    doAnswer(i -> parameters.put(i.getArgument(0), i.getArgument(1))).when(statement).setObject(anyInt(), any());
    doAnswer(i -> parameters.put(i.getArgument(0), null)).when(statement).setNull(anyInt(), anyInt());
    when(statement.executeUpdate()).thenAnswer(i -> {
      log.add(sql + " " + parameters.values());
      return updates.apply(sql);
    });
    when(statement.executeQuery()).thenAnswer(i -> {
      queries.add(sql + " " + parameters.values());
      return result(rows.apply(sql));
    });
    return statement;
  }

  private static ResultSet result(List<Object[]> data) throws SQLException {
    var result = mock(ResultSet.class);
    var metadata = mock(ResultSetMetaData.class);
    when(metadata.getColumnCount()).thenReturn(1);
    // For queries that map rows by column name.
    when(metadata.getColumnLabel(anyInt())).thenReturn("value");
    when(metadata.getColumnName(anyInt())).thenReturn("value");
    when(result.getMetaData()).thenReturn(metadata);
    var cursor = new int[] {-1};
    when(result.next()).thenAnswer(i -> ++cursor[0] < data.size());
    when(result.getString(anyInt())).thenAnswer(i -> (String) data.get(cursor[0])[(int) i.getArgument(0) - 1]);
    when(result.getInt(anyInt())).thenAnswer(i -> data.get(cursor[0])[(int) i.getArgument(0) - 1]);
    when(result.getTimestamp(anyInt())).thenAnswer(i -> data.get(cursor[0])[(int) i.getArgument(0) - 1]);
    when(result.getObject(anyInt())).thenAnswer(i -> data.get(cursor[0])[(int) i.getArgument(0) - 1]);
    return result;
  }
}
