package mr.smartsecretariat.common;

import java.lang.reflect.Constructor;
import java.lang.reflect.RecordComponent;
import java.lang.reflect.Type;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.Instant;
import java.time.LocalDate;
import java.time.OffsetDateTime;
import java.time.ZoneOffset;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.ConcurrentHashMap;
import java.util.stream.Collectors;
import org.springframework.jdbc.core.simple.JdbcClient;
import org.springframework.stereotype.Component;
import tools.jackson.databind.json.JsonMapper;

/**
 * Reads and writes records: one record per table, one component per column
 * (camelCase to snake_case); lists, maps and nested records are jsonb.
 *
 * <p>Changes go through {@link #update}: they name the state they expect, in a
 * single statement, so two people acting at once can never both succeed.
 * Table and column names only ever come from the code, values are always bound.
 */
@Component
public class Db {
  private final JdbcClient jdbc;
  private final JsonMapper json;
  private final Map<Class<?>, Meta<?>> metas = new ConcurrentHashMap<>();

  public Db(JdbcClient jdbc, JsonMapper json) {
    this.jdbc = jdbc;
    this.json = json;
  }

  private record Col(String name, String column, Type type, Class<?> raw, RecordComponent part) {
    boolean isJson() {
      return !(raw.isPrimitive()
          || raw.isEnum()
          || raw == String.class
          || raw == Integer.class
          || raw == Long.class
          || raw == Boolean.class
          || raw == Instant.class
          || raw == LocalDate.class
          || raw == byte[].class);
    }

    String placeholder() {
      return isJson() ? "?::jsonb" : "?";
    }
  }

  private record Meta<T>(String table, Map<String, Col> cols, Constructor<T> constructor) {
    Col col(String name) {
      var c = cols.get(name);
      if (c == null) throw new IllegalArgumentException(table + " has no column " + name);
      return c;
    }

    /** A number called version counts the changes (a device's version is a text). */
    boolean counted() {
      return cols.containsKey("version") && cols.get("version").raw == long.class;
    }
  }

  @SuppressWarnings("unchecked")
  private <T> Meta<T> meta(Class<T> type) {
    return (Meta<T>)
        metas.computeIfAbsent(
            type,
            t -> {
              var cols = new LinkedHashMap<String, Col>();
              for (var p : t.getRecordComponents()) {
                var snake = p.getName().replaceAll("([A-Z])", "_$1").toLowerCase();
                cols.put(
                    p.getName(),
                    new Col(p.getName(), '"' + snake + '"', p.getGenericType(), p.getType(), p));
              }
              try {
                var constructor =
                    t.getDeclaredConstructor(
                        Arrays.stream(t.getRecordComponents())
                            .map(RecordComponent::getType)
                            .toArray(Class[]::new));
                constructor.setAccessible(true);
                return new Meta<>(t.getAnnotation(Table.class).value(), cols, constructor);
              } catch (NoSuchMethodException e) {
                throw new IllegalStateException(e);
              }
            });
  }

  /** For the few statements that do not fit a record. */
  public JdbcClient.StatementSpec sql(String sql, Object... params) {
    return jdbc.sql(sql).params(bind(params));
  }

  /** {@code tail} is what follows "from table", for example "where id = ?". */
  public <T> List<T> list(Class<T> type, String tail, Object... params) {
    var m = meta(type);
    return jdbc.sql("select * from " + m.table + " " + tail)
        .params(bind(params))
        .query((rs, n) -> read(m, rs))
        .list();
  }

  public <T> Optional<T> first(Class<T> type, String tail, Object... params) {
    return list(type, tail, params).stream().findFirst();
  }

  public <T> Optional<T> find(Class<T> type, String id) {
    return first(type, "where id = ?", id);
  }

  public <T> T get(Class<T> type, String id) {
    return find(type, id).orElseThrow(ApiException::notFound);
  }

  /** Reads the row and keeps others from changing it until the end of the transaction. */
  public <T> T lock(Class<T> type, String id) {
    return first(type, "where id = ? for update", id).orElseThrow(ApiException::notFound);
  }

  /** One transaction at a time for this name (a queue, a counter). */
  public void lockName(String name) {
    jdbc.sql("select pg_advisory_xact_lock(hashtext(?))").param(name).query().listOfRows();
  }

  public <T> T insert(T record) {
    @SuppressWarnings("unchecked")
    var m = meta((Class<T>) record.getClass());
    write(m, record, "");
    return record;
  }

  /** Inserts, or replaces the row that has the same {@code key}. */
  public <T> T upsert(T record, String key) {
    @SuppressWarnings("unchecked")
    var m = meta((Class<T>) record.getClass());
    var sets =
        m.cols.values().stream()
            .filter(c -> !c.name.equals(key))
            .map(c -> c.column + " = excluded." + c.column)
            .collect(Collectors.joining(", "));
    write(m, record, " on conflict (" + m.col(key).column + ") do update set " + sets);
    return record;
  }

  private <T> void write(Meta<T> m, T record, String tail) {
    var cols = m.cols.values();
    var values = new ArrayList<Object>();
    for (var c : cols) {
      try {
        var accessor = c.part.getAccessor();
        accessor.setAccessible(true);
        values.add(bind(c, accessor.invoke(record)));
      } catch (ReflectiveOperationException e) {
        throw new IllegalStateException(e);
      }
    }
    var names = cols.stream().map(Col::column).collect(Collectors.joining(", "));
    var marks = cols.stream().map(Col::placeholder).collect(Collectors.joining(", "));
    jdbc.sql("insert into " + m.table + " (" + names + ") values (" + marks + ")" + tail)
        .params(values)
        .update();
  }

  public <T> Change<T> update(Class<T> type, String id) {
    return new Change<>(meta(type), id);
  }

  /** One change to one row. */
  public final class Change<T> {
    private final Meta<T> meta;
    private final String id;
    private final List<String> sets = new ArrayList<>();
    private final List<Object> values = new ArrayList<>();
    private final List<String> guards = new ArrayList<>();
    private final List<Object> guardValues = new ArrayList<>();
    private boolean versioned;

    private Change(Meta<T> meta, String id) {
      this.meta = meta;
      this.id = id;
    }

    public Change<T> set(String name, Object value) {
      var c = meta.col(name);
      sets.add(c.column + " = " + c.placeholder());
      values.add(bind(c, value));
      return this;
    }

    /** The change only applies while this holds (else 409 wrong-state). */
    public Change<T> when(String condition, Object... params) {
      guards.add("(" + condition + ")");
      guardValues.addAll(bind(params));
      return this;
    }

    public Change<T> whenStatus(Enum<?>... allowed) {
      return when("status = any(?)", (Object) names(allowed));
    }

    /** The change only applies to the version the person was looking at (else 409 stale). */
    public Change<T> ifVersion(long version) {
      versioned = true;
      return when("version = ?", version);
    }

    public Optional<T> tryRun() {
      if (meta.counted()) sets.add("version = version + 1");
      var all = new ArrayList<>(values);
      all.add(id);
      all.addAll(guardValues);
      var where = guards.isEmpty() ? "" : " and " + String.join(" and ", guards);
      return jdbc.sql(
              "update "
                  + meta.table
                  + " set "
                  + String.join(", ", sets)
                  + " where id = ?"
                  + where
                  + " returning *")
          .params(all)
          .query((rs, n) -> read(meta, rs))
          .optional();
    }

    public T run() {
      return tryRun()
          .orElseThrow(
              () -> {
                var exists =
                    jdbc.sql("select count(*) from " + meta.table + " where id = ?")
                        .param(id)
                        .query(Integer.class)
                        .single();
                if (exists == 0) return ApiException.notFound();
                return versioned ? ApiException.stale() : ApiException.wrongState();
              });
    }
  }

  private static String[] names(Enum<?>... values) {
    return Arrays.stream(values).map(Enum::name).toArray(String[]::new);
  }

  private List<Object> bind(Object... params) {
    var out = new ArrayList<Object>();
    for (var p : params) out.add(plain(p));
    return out;
  }

  private Object bind(Col c, Object value) {
    return value != null && c.isJson() ? json.writeValueAsString(value) : plain(value);
  }

  private static Object plain(Object v) {
    if (v instanceof Instant i) return OffsetDateTime.ofInstant(i, ZoneOffset.UTC);
    if (v instanceof Enum<?> e) return e.name();
    return v;
  }

  private <T> T read(Meta<T> m, ResultSet rs) throws SQLException {
    var args = new ArrayList<Object>();
    for (var c : m.cols.values()) args.add(value(c, rs));
    try {
      return m.constructor.newInstance(args.toArray());
    } catch (ReflectiveOperationException e) {
      throw new IllegalStateException(e);
    }
  }

  @SuppressWarnings({"unchecked", "rawtypes"})
  private Object value(Col c, ResultSet rs) throws SQLException {
    var column = c.column.substring(1, c.column.length() - 1);
    if (c.raw == Instant.class) {
      var at = rs.getObject(column, OffsetDateTime.class);
      return at == null ? null : at.toInstant();
    }
    if (c.raw == LocalDate.class) return rs.getObject(column, LocalDate.class);
    if (c.raw == byte[].class) return rs.getBytes(column);
    if (c.isJson()) {
      var text = rs.getString(column);
      return text == null ? null : json.readValue(text, json.constructType(c.type));
    }
    if (c.raw.isEnum()) {
      var text = rs.getString(column);
      return text == null ? null : Enum.valueOf((Class<Enum>) c.raw, text);
    }
    if (c.raw == int.class) return rs.getInt(column);
    if (c.raw == long.class) return rs.getLong(column);
    if (c.raw == double.class) return rs.getDouble(column);
    if (c.raw == boolean.class) return rs.getBoolean(column);
    if (c.raw == Integer.class) return rs.getObject(column, Integer.class);
    return rs.getObject(column);
  }
}
