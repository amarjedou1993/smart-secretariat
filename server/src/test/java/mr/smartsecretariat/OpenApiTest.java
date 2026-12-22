package mr.smartsecretariat;

import static org.assertj.core.api.Assertions.assertThat;

import io.swagger.v3.core.jackson.TypeNameResolver;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.Arrays;
import java.util.HashMap;
import java.util.TreeSet;
import java.util.regex.Pattern;
import java.util.stream.Collectors;
import mr.smartsecretariat.security.User;
import org.junit.jupiter.api.Test;
import org.springdoc.core.utils.SpringDocUtils;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.test.web.servlet.request.MockMvcRequestBuilders;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.web.context.WebApplicationContext;
import tools.jackson.databind.node.ObjectNode;

/**
 * Keeps server/openapi.json, the contract the apps are built on, equal to
 * the code. After a wanted change: ./mvnw test -Dtest=OpenApiTest -Dopenapi.write=true
 */
class OpenApiTest extends ApiTest {
  private static final Pattern OURS = Pattern.compile("mr\\.smartsecretariat\\.[A-Za-z.]+");

  static {
    SpringDocUtils.getConfig().addRequestWrapperToIgnore(User.class);
    TypeNameResolver.std.setUseFqn(true);
  }

  @Autowired WebApplicationContext web;

  @Test
  void theContractIsUpToDate() throws Exception {
    // Without the security filters: this address does not exist in production.
    var text =
        MockMvcBuilders.webAppContextSetup(web)
            .build()
            .perform(MockMvcRequestBuilders.get("/v3/api-docs"))
            .andReturn()
            .getResponse()
            .getContentAsString(java.nio.charset.StandardCharsets.UTF_8);
    var tree = (ObjectNode) json.readTree(shortNames(requirePrimitives(text)));
    tree.remove("servers");
    tree.putObject("info").put("title", "Smart Secretariat").put("version", "0.1.0");
    var file = Path.of("openapi.json");
    if (Boolean.getBoolean("openapi.write")) {
      Files.writeString(
          file, json.writerWithDefaultPrettyPrinter().writeValueAsString(tree) + "\n");
    }
    assertThat(json.readTree(Files.readString(file))).isEqualTo(tree);
  }

  /** int, boolean...: always present, in the answers as in what the apps send. */
  private String requirePrimitives(String text) throws ClassNotFoundException {
    var tree = json.readTree(text);
    for (var schema : tree.path("components").path("schemas").properties()) {
      var required = new TreeSet<String>();
      schema.getValue().path("required").forEach(r -> required.add(r.asString()));
      for (var part : find(schema.getKey()).getRecordComponents()) {
        if (part.getType().isPrimitive()) required.add(part.getName());
      }
      if (!required.isEmpty()) {
        required.forEach(((ObjectNode) schema.getValue()).putArray("required")::add);
      }
    }
    return json.writeValueAsString(tree);
  }

  private static Class<?> find(String name) throws ClassNotFoundException {
    try {
      return Class.forName(name);
    } catch (ClassNotFoundException e) {
      var dot = name.lastIndexOf('.');
      return Class.forName(name.substring(0, dot) + "$" + name.substring(dot + 1));
    }
  }

  /** "Visit", or "VisitsForm" when several classes have a "Form". */
  private static String shortNames(String text) {
    var full = OURS.matcher(text).results().map(m -> m.group()).collect(Collectors.toSet());
    var count = new HashMap<String, Integer>();
    for (var f : full) count.merge(last(f, 1), 1, Integer::sum);
    return OURS.matcher(text)
        .replaceAll(m -> count.get(last(m.group(), 1)) == 1 ? last(m.group(), 1) : last(m.group(), 2));
  }

  private static String last(String name, int parts) {
    var all = name.split("\\.");
    return Arrays.stream(all).skip(all.length - parts).collect(Collectors.joining());
  }
}
