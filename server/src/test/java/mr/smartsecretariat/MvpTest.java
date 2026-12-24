package mr.smartsecretariat;

import static org.assertj.core.api.Assertions.assertThat;

import java.io.ByteArrayOutputStream;
import java.time.Duration;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.stream.StreamSupport;
import mr.smartsecretariat.reception.Reminders;
import mr.smartsecretariat.staff.PresenceController;
import org.apache.pdfbox.Loader;
import org.apache.pdfbox.pdmodel.PDDocument;
import org.apache.pdfbox.pdmodel.PDPage;
import org.apache.pdfbox.pdmodel.encryption.AccessPermission;
import org.apache.pdfbox.pdmodel.encryption.StandardProtectionPolicy;
import org.apache.pdfbox.pdmodel.interactive.action.PDActionJavaScript;
import org.apache.pdfbox.pdmodel.interactive.annotation.PDAnnotationLink;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import tools.jackson.databind.JsonNode;

/** The features of the MVP brief: who may do each, and who may not. */
class MvpTest extends ApiTest {
  @Autowired Reminders reminders;
  @Autowired PresenceController presence;

  private static final byte[] SOUND = "\0\0\0\u0018ftypM4A sound".getBytes();

  private static List<String> texts(JsonNode list, String field) {
    return StreamSupport.stream(list.spliterator(), false).map(n -> n.path(field).asString()).toList();
  }

  private String tomorrow(String path) {
    return path + "?hostId=minister&from=" + tomorrowAt(0) + "&to=" + tomorrowAt(23);
  }

  private static byte[] pdf(boolean locked) throws Exception {
    try (var doc = new PDDocument()) {
      var page = new PDPage();
      var link = new PDAnnotationLink();
      link.setAction(new PDActionJavaScript("hiddenInLink()"));
      page.setAnnotations(List.of(link));
      doc.addPage(page);
      doc.getDocumentCatalog().setOpenAction(new PDActionJavaScript("hiddenAtOpening()"));
      if (locked) {
        doc.protect(new StandardProtectionPolicy("owner", "user", new AccessPermission()));
      }
      var out = new ByteArrayOutputStream();
      doc.save(out);
      return out.toByteArray();
    }
  }

  // ---- Visitors -------------------------------------------------------------------

  @Test
  void otherVisitorsAreDescribed() {
    var reception = as(RECEPTION);
    reception.post("/api/visits", visitor("minister", "X", "other")).refused(400, "detail-needed");
    var form = visitor("minister", "X", "other");
    form.put("categoryDetail", " Lauréat du prix ");
    form.put("urgent", true);
    var v = reception.post("/api/visits", form).ok();
    assertThat(v.text("categoryDetail")).isEqualTo("Lauréat du prix");
    assertThat(v.body().path("urgent").asBoolean()).isTrue();
    // The text only belongs to "Autre".
    form.put("categoryId", "vip");
    assertThat(reception.post("/api/visits", form).ok().body().path("categoryDetail").isNull()).isTrue();

    var a = appointment("minister", "X", tomorrowAt(9));
    a.put("categoryId", "other");
    as(DESK).post("/api/appointments", a).refused(400, "detail-needed");
    a.remove("categoryId");
    as(DESK).post("/api/appointments", a).refused(400, "wrong-category");
  }

  // ---- Missions and protocol ----------------------------------------------------------

  @Test
  void protocolAddsEventsButDoesNotSeeWhoIsReceived() throws Exception {
    var protocol = as(PROTOCOL);
    var desk = as(DESK);
    var audience = desk.post("/api/appointments", appointment("minister", "Visiteur discret", tomorrowAt(8))).ok();

    var form = event("minister", "mission", "Mission à Chinguetti", tomorrowAt(9));
    form.put("urgent", true);
    form.put("onWall", true);
    var added = protocol.post("/api/appointments", form).ok();
    var id = added.text("id");
    // The lobby's screen is the office's choice.
    assertThat(added.body().path("onWall").asBoolean()).isFalse();
    protocol.post("/api/appointments", appointment("minister", "X", tomorrowAt(9))).refused(403, "not-authorized");
    protocol.post("/api/appointments", event("sg", "mission", "X", tomorrowAt(9))).refused(403, "not-authorized");
    as(HERITAGE).post("/api/appointments", event("minister", "mission", "X", tomorrowAt(9)))
        .refused(403, "not-authorized");

    // The head and the secretary are both told.
    for (var who : List.of(MINISTER, DESK)) {
      var n = as(who).get("/api/notices").ok().body().get(0);
      assertThat(n.path("visitorName").asString()).isEqualTo("Mission à Chinguetti");
      assertThat(n.path("urgent").asBoolean()).isTrue();
    }
    assertThat(as(RECEPTION).get("/api/notices").ok().body()).isEmpty();

    protocol.get(tomorrow("/api/appointments")).refused(403, "not-authorized");
    protocol.get("/api/calendar?hostId=sg" + today()).refused(403, "not-authorized");
    as(HERITAGE).get(tomorrow("/api/calendar")).refused(403, "not-authorized");
    var seen = protocol.get(tomorrow("/api/calendar")).ok().body();
    assertThat(seen).hasSize(2);
    assertThat(seen.toString()).doesNotContain("Visiteur discret");
    assertThat(seen.get(0).path("title").isNull()).isTrue();
    assertThat(seen.get(1).path("editable").asBoolean()).isTrue();
    protocol.post("/api/appointments/" + audience.text("id") + "/cancel").refused(404, "not-found");

    // An event cannot become an audience, and those of others are read-only.
    form.put("kind", "visit");
    form.put("categoryId", "vip");
    protocol.put("/api/appointments/" + id, form).refused(403, "not-authorized");
    var ofDesk = desk.post("/api/appointments", event("minister", "ceremony", "Inauguration", tomorrowAt(15))).ok();
    protocol.post("/api/appointments/" + ofDesk.text("id") + "/cancel").refused(403, "not-authorized");

    // When the office moves it, its author knows.
    try (var live = protocol.live()) {
      desk.post("/api/appointments/" + id + "/reschedule", Map.of("start", tomorrowAt(10), "version", 0)).ok();
      live.next("notices");
    }
    var mine = protocol.get("/api/notices/personal").ok().body();
    assertThat(texts(mine, "kind")).containsExactly("rescheduled");
    var read = "/api/notices/" + mine.get(0).path("id").asString() + "/read";
    as(WRITER).post(read).refused(404, "not-found");
    desk.post(read).refused(404, "not-found");
    protocol.post(read).ok();
  }

  @Test
  void permissionsAreGivenByTheSuperAdminAndStopAtOnce() {
    var admin = as(ADMIN);
    var protocol = as(PROTOCOL);
    var give = Map.of("grants", List.of(Map.of("permission", "protocol", "hostId", "sg")));
    for (var who : List.of(DESK, MINISTER, PROTOCOL)) {
      as(who).get("/api/grants").refused(403, "not-authorized");
      as(who).put("/api/grants/p-protocol", give).refused(403, "not-authorized");
    }
    assertThat(protocol.get("/api/auth/me").ok().body().path("grants").get(0).path("hostId").asString())
        .isEqualTo("minister");
    admin.put("/api/grants/p-protocol", give).ok();
    protocol.post("/api/appointments", event("minister", "mission", "X", tomorrowAt(9))).refused(403, "not-authorized");
    protocol.post("/api/appointments", event("sg", "mission", "X", tomorrowAt(9))).ok();
    admin.put("/api/grants/p-protocol", Map.of("grants", List.of())).ok();
    protocol.get("/api/calendar?hostId=sg" + today()).refused(403, "not-authorized");
    assertThat(admin.get("/api/audit?limit=1").body().get(0).path("action").asString()).isEqualTo("permissionsChanged");
  }

  @Test
  void theDirecteurDeCabinetReadsTheMinistersOfficeAndAddsToIt() {
    var cabinet = as(CABINET);
    var desk = as(DESK);
    var a = desk.post("/api/appointments", appointment("minister", "Ambassadeur", tomorrowAt(9))).ok();
    assertThat(texts(cabinet.get(tomorrow("/api/appointments")).ok().body(), "visitorName")).containsExactly("Ambassadeur");
    cabinet.get("/api/audiences?hostId=minister").ok();
    cabinet.get("/api/meetings?hostId=minister").ok();
    cabinet.post("/api/appointments/" + a.text("id") + "/cancel").refused(403, "not-authorized");
    var own = cabinet.post("/api/appointments", appointment("minister", "Éditeur", tomorrowAt(11))).ok();
    cabinet.post("/api/appointments/" + own.text("id") + "/cancel").ok();

    for (var closed :
        List.of(
            "/api/visits?hostId=minister" + today(),
            "/api/folders?hostId=minister",
            "/api/instructions?hostId=minister",
            "/api/appointments?hostId=sg" + today(),
            "/api/audiences?hostId=sg",
            "/api/meetings?hostId=sg",
            "/api/speeches?hostId=sg")) {
      cabinet.get(closed).refused(403, "not-authorized");
    }
    var request =
        new HashMap<String, Object>(
            Map.of("hostId", "minister", "kind", "audience", "subject", "S", "urgent", true, "minutes", 30, "preferred", List.of()));
    var id = as(HERITAGE).post("/api/audiences", request).ok().text("id");
    cabinet.post("/api/audiences/" + id + "/accept", Map.of("start", tomorrowAt(9))).refused(404, "not-found");
    // An urgent request stays urgent in the calendar.
    desk.post("/api/audiences/" + id + "/accept", Map.of("start", tomorrowAt(16))).ok();
    var last = desk.get(tomorrow("/api/appointments")).ok().body();
    assertThat(last.get(last.size() - 1).path("urgent").asBoolean()).isTrue();
  }

  // ---- Speeches -------------------------------------------------------------------------

  @Test
  void aSpeechIsCleanedVersionedAndPrivate() throws Exception {
    var writer = as(WRITER);
    var minister = as(MINISTER);
    var desk = as(DESK);
    var event = as(PROTOCOL).post("/api/appointments", event("minister", "ceremony", "Festival", tomorrowAt(9))).ok().text("id");
    var hidden = desk.post("/api/appointments", appointment("minister", "Visiteur discret", tomorrowAt(8))).ok().text("id");

    upload(writer, "speech", "minister", "%PDF-1.7 broken".getBytes()).refused(400, "wrong-pdf");
    upload(writer, "speech", "minister", pdf(true)).refused(400, "wrong-pdf");
    upload(writer, "speech", "sg", pdf(false)).refused(403, "not-authorized");
    for (var who : List.of(HERITAGE, PROTOCOL, RECEPTION)) {
      upload(as(who), "speech", "minister", pdf(false)).refused(403, "not-authorized");
    }
    var url = upload(writer, "speech", "minister", pdf(false)).ok().text("url");
    var form = new HashMap<String, Object>(Map.of("appointmentId", event, "file", url, "name", "Discours", "urgent", true));
    as(PROTOCOL).post("/api/speeches", form).refused(403, "not-authorized");
    writer.post("/api/speeches", form).ok();
    form.put("name", "Discours corrigé");
    form.put("file", upload(writer, "speech", "minister", pdf(false)).ok().text("url"));
    var second = writer.post("/api/speeches", form).ok();
    assertThat(second.body().path("number").asInt()).isEqualTo(2);
    form.put("appointmentId", hidden);
    writer.post("/api/speeches", form).refused(404, "not-found");
    form.put("appointmentId", event);
    form.put("file", "/api/files/elsewhere");
    writer.post("/api/speeches", form).refused(400, "wrong-file");

    assertThat(texts(minister.get("/api/speeches?hostId=minister").ok().body(), "name"))
        .containsExactly("Discours corrigé", "Discours");
    assertThat(texts(minister.get("/api/notices").ok().body(), "kind"))
        .containsExactlyInAnyOrder("speechAdded", "speechAdded", "added", "added");

    var file = minister.get(url).ok().raw();
    assertThat(file.headers().firstValue("content-type")).hasValue("application/pdf");
    assertThat(file.headers().firstValue("cache-control").orElse("")).contains("no-store");
    assertThat(new String(file.body())).doesNotContain("hiddenAtOpening", "hiddenInLink", "JavaScript");
    try (var doc = Loader.loadPDF(file.body())) {
      assertThat(doc.getNumberOfPages()).isEqualTo(1);
    }
    as(CABINET).get(url).ok();
    for (var who : List.of(HERITAGE, PROTOCOL, RECEPTION, SG, SG_DESK, WALL)) {
      as(who).get(url).refused(404, "not-found");
    }

    // Removed: the file goes too, and the first version is current again.
    minister.get(second.text("file")).ok();
    as(HERITAGE).delete("/api/speeches/" + second.text("id")).refused(404, "not-found");
    writer.delete("/api/speeches/" + second.text("id")).ok();
    minister.get(second.text("file")).refused(404, "not-found");
    minister.get(url).ok();
  }

  @Test
  void aSpeechCanBelongToAMeeting() throws Exception {
    var form = meeting("minister", "Comité", tomorrowAt(9), "p-arts");
    var id = as(DESK).post("/api/meetings", form).ok().text("id");
    var writer = as(WRITER);
    var url = upload(writer, "speech", "minister", pdf(false)).ok().text("url");
    var speech = Map.of("meetingId", id, "file", url, "name", "Mot d'ouverture", "urgent", false);
    // Not asked for: the writer only knows the Minister is busy.
    writer.post("/api/speeches", speech).refused(404, "not-found");
    form.put("speechWanted", true);
    as(DESK).put("/api/meetings/" + id, form).ok();
    assertThat(texts(writer.get(tomorrow("/api/calendar")).ok().body(), "title")).containsExactly("Comité");
    writer.post("/api/speeches", speech).ok();
    as(ARTS).get(url).refused(404, "not-found");
  }

  // ---- Voice instructions -------------------------------------------------------------------

  @Test
  void aVoiceInstructionIsHeardByThoseItIsFor() {
    var minister = as(MINISTER);
    upload(as(HERITAGE), "voice", "minister", SOUND).refused(403, "not-authorized");
    upload(minister, "voice", "minister", "<html>".getBytes()).refused(400, "wrong-sound");
    var url = upload(minister, "voice", "minister", SOUND).ok().text("url");
    var form =
        new HashMap<String, Object>(
            Map.of("hostId", "minister", "toPersonIds", List.of("p-heritage", "p-adviser"), "priority", "urgent"));
    minister.post("/api/instructions", form).refused(400, "invalid");
    form.put("recordings", List.of(Map.of("file", url)));
    minister.post("/api/instructions", form).refused(400, "invalid");
    form.put("recordings", java.util.Collections.nCopies(11, Map.of("file", url, "seconds", 12)));
    minister.post("/api/instructions", form).refused(400, "invalid");
    // Several recordings, kept in their order; each is heard by the same people.
    var second = upload(minister, "voice", "minister", SOUND).ok().text("url");
    form.put("recordings", List.of(Map.of("file", url, "seconds", 12), Map.of("file", second, "seconds", 4)));
    assertThat(minister.post("/api/instructions", form).ok().body()).hasSize(2);
    as(SG).post("/api/instructions", Map.of("hostId", "sg", "toPersonIds", List.of("p-arts"), "priority", "normal", "recordings", List.of(Map.of("file", url, "seconds", 3))))
        .refused(400, "wrong-file");

    var director = as(HERITAGE);
    var mine = director.get("/api/instructions/mine").ok().body().get(0);
    assertThat(texts(mine.path("recordings"), "file")).containsExactly(url, second);
    assertThat(mine.path("recordings").get(1).path("seconds").asInt()).isEqualTo(4);
    assertThat(mine.path("title").isNull()).isTrue();
    var sound = director.get(url).ok().raw();
    assertThat(sound.body()).isEqualTo(SOUND);
    assertThat(sound.headers().firstValue("content-type")).hasValue("audio/mp4");
    // A browser asks for a sound in parts.
    var part = send("GET", url, null, "Authorization", "Bearer " + director.token, "Range", "bytes=4-7");
    assertThat(part.status()).isEqualTo(206);
    assertThat(new String(part.raw().body())).isEqualTo("ftyp");
    director.get(second).ok();
    as(DESK).get(url).ok();
    for (var who : List.of(ARTS, SG, CABINET, RECEPTION, WALL)) {
      as(who).get(url).refused(404, "not-found");
      as(who).get(second).refused(404, "not-found");
    }

    director.post("/api/instructions/" + mine.path("id").asString() + "/report", Map.of("status", "done")).ok();
    assertThat(texts(minister.get("/api/instructions?hostId=minister").body(), "status"))
        .containsExactlyInAnyOrder("done", "sent");
  }

  // ---- « Faire venir » --------------------------------------------------------------------------

  @Test
  void oneTapCallsTheRightPeople() {
    var minister = as(MINISTER);
    var targets = minister.get("/api/summons/targets").ok().body();
    assertThat(texts(targets, "role")).containsExactly("secretariat", "secretaryGeneral", "cabinetDirector");
    assertThat(texts(as(SG).get("/api/summons/targets").ok().body(), "personId"))
        .containsExactly("", "p-sg-adviser");
    for (var who : List.of(DESK, CABINET, HERITAGE, ADMIN)) {
      as(who).get("/api/summons/targets").refused(403, "not-authorized");
      as(who).post("/api/summons/call").refused(403, "not-authorized");
    }
    minister.post("/api/summons/call", Map.of("personId", "p-arts")).refused(400, "cannot-be-summoned");
    as(SG).post("/api/summons/call", Map.of("personId", "minister")).refused(400, "cannot-be-summoned");

    var toSg = minister.post("/api/summons/call", Map.of("personId", "p-sg")).ok();
    assertThat(toSg.text("urgency")).isEqualTo("immediate");
    as(SG).post("/api/summons/" + toSg.text("id") + "/reply", Map.of("status", "coming")).ok();

    try (var desk = as(DESK).live()) {
      var id = minister.post("/api/summons/call").ok().text("id");
      desk.next("summons");
      assertThat(texts(as(DESK).get("/api/summons/mine").ok().body(), "id")).containsExactly(id);
      assertThat(as(SG_DESK).get("/api/summons/mine").ok().body()).isEmpty();
      for (var who : List.of(SG_DESK, HERITAGE, MINISTER)) {
        as(who).post("/api/summons/" + id + "/reply", Map.of("status", "coming")).refused(404, "not-found");
      }
      as(DESK).post("/api/summons/" + id + "/reply", Map.of("status", "coming")).ok();
    }
  }

  // ---- Reminders, Do Not Disturb, sounds, boxes ----------------------------------------------------

  @Test
  void whatStartsSoonIsAnnouncedOnceToThoseConcerned() throws Exception {
    var desk = as(DESK);
    db.sql("delete from appointments").update();
    var soon = now.instant().plus(Duration.ofMinutes(8));
    var id = desk.post("/api/meetings", meeting("minister", "Comité", soon, "p-arts")).ok().text("id");
    desk.post("/api/appointments", appointment("minister", "Plus tard", now.instant().plus(Duration.ofMinutes(25)))).ok();
    try (var arts = as(ARTS).live(); var minister = as(MINISTER).live(); var heritage = as(HERITAGE).live()) {
      reminders.watch();
      assertThat(minister.next("reminders").path("id").asString()).isEqualTo(id);
      arts.next("reminders");
      reminders.watch();
      Thread.sleep(300);
      assertThat(minister.messages).isEmpty();
      assertThat(heritage.messages).isEmpty();
    }
    assertThat(texts(as(ARTS).get("/api/reminders").ok().body(), "title")).containsExactly("Comité");
    assertThat(as(HERITAGE).get("/api/reminders").ok().body()).isEmpty();
  }

  @Test
  void aMissingSpeechIsAskedForOnce() {
    var form = event("minister", "ceremony", "Festival", now.instant().plus(Duration.ofMinutes(20)));
    as(DESK).post("/api/appointments", form).ok();
    reminders.watch();
    assertThat(as(WRITER).get("/api/notices/personal").ok().body()).isEmpty();
    form.put("speechWanted", true);
    as(DESK).post("/api/appointments", form).ok();
    reminders.watch();
    reminders.watch();
    assertThat(texts(as(WRITER).get("/api/notices/personal").ok().body(), "kind")).containsExactly("speechMissing");
    assertThat(texts(as(DESK).get("/api/notices").ok().body(), "kind")).containsExactly("speechMissing");
    assertThat(as(PROTOCOL).get("/api/notices/personal").ok().body()).isEmpty();
  }

  @Test
  void doNotDisturbEndsByItself() throws Exception {
    var minister = as(MINISTER);
    var path = "/api/presence/offices/minister";
    minister.put(path, Map.of("available", false, "until", tomorrowAt(48))).refused(400, "invalid");
    minister.put(path, Map.of("available", false, "until", now.instant().minusSeconds(5))).refused(400, "invalid");
    minister.put(path, Map.of("available", false, "until", now.instant().plusMillis(600))).ok();
    var all = minister.get("/api/presence").ok().body();
    assertThat(all.path("offices").path("minister").asBoolean()).isFalse();
    assertThat(all.path("until").path("minister").asString()).isNotBlank();
    Thread.sleep(700);
    assertThat(minister.get("/api/presence").ok().body().path("offices").path("minister").asBoolean()).isTrue();
    try (var desk = as(DESK).live()) {
      presence.watch();
      desk.next("presence");
    }
  }

  @Test
  void everyoneKeepsTheirOwnSoundsAndBoxes() {
    var minister = as(MINISTER);
    minister.put("/api/preferences", Map.of("sounds", Map.of("vip", "carillon"))).ok();
    minister.put("/api/preferences", Map.of("sounds", Map.of("bogus", "x"))).refused(400, "invalid");
    assertThat(minister.get("/api/preferences").ok().body().path("sounds").path("vip").asString()).isEqualTo("carillon");
    assertThat(as(SG).get("/api/preferences").ok().body().path("sounds")).isEmpty();

    var cleared = "/api/preferences/cleared";
    minister.put(cleared, Map.of("items", Map.of("call_a1", 1000, "notice_b2", 2000))).ok();
    minister.put(cleared, Map.of("items", Map.of("call_a1", 0))).ok();
    minister.put(cleared, Map.of("items", Map.of("a'b", 1))).refused(400, "invalid");
    assertThat(minister.get(cleared).ok().body().path("items").size()).isEqualTo(1);
    assertThat(minister.get(cleared).ok().body().path("items").path("notice_b2").asLong()).isEqualTo(2000);
    assertThat(as(SG).get(cleared).ok().body().path("items")).isEmpty();

    var wall = "/api/preferences/layouts/wall";
    var boxes = List.of(Map.of("id", "visitors", "hidden", false), Map.of("id", "agenda", "hidden", true));
    minister.put(wall, Map.of("boxes", boxes)).ok();
    minister.put(wall, Map.of("boxes", List.of(boxes.get(1), boxes.get(0)))).ok();
    assertThat(texts(minister.get(wall).ok().body().path("boxes"), "id")).containsExactly("agenda", "visitors");
    assertThat(minister.get("/api/preferences/layouts/tablet").ok().body().path("boxes")).isEmpty();
    assertThat(as(SG).get(wall).ok().body().path("boxes")).isEmpty();
    minister.put(wall, Map.of("boxes", List.of(boxes.get(0), boxes.get(0)))).refused(400, "invalid");
    minister.delete(wall).ok();
    assertThat(minister.get(wall).ok().body().path("boxes")).isEmpty();
  }

  @Test
  void aFolderKeepsItsHistory() {
    var id = as(SG_DESK).post("/api/folders", folder("sg", "heritage")).ok().text("id");
    as(SG).post("/api/folders/" + id + "/visa").ok();
    as(MINISTER).post("/api/folders/" + id + "/return", Map.of("remark", "Article 3")).ok();
    var path = "/api/folders/" + id + "/history";
    var steps = as(HERITAGE).get(path).ok().body();
    assertThat(texts(steps, "action")).containsExactly("folderLogged", "folderVisaed", "folderReturned");
    assertThat(steps.get(2).path("detail").asString()).isEqualTo("Article 3");
    for (var who : List.of(ARTS, CABINET, RECEPTION)) as(who).get(path).refused(404, "not-found");
  }
}
