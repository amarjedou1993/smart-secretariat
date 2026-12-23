package mr.smartsecretariat;

import static org.assertj.core.api.Assertions.assertThat;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.concurrent.CompletableFuture;
import java.util.stream.IntStream;
import java.util.stream.StreamSupport;
import org.junit.jupiter.api.Test;
import tools.jackson.databind.JsonNode;

class WorkflowTest extends ApiTest {
  private static List<String> texts(JsonNode list, String field) {
    return StreamSupport.stream(list.spliterator(), false).map(n -> n.path(field).asString()).toList();
  }

  @Test
  void theQueueFollowsPrioritiesAndTheOfficesChoice() {
    var reception = as(RECEPTION);
    var citizen = reception.post("/api/visits", visitor("minister", "Citoyen", "citizen")).ok();
    reception.post("/api/visits", visitor("minister", "Presse", "press")).ok();
    reception.post("/api/visits", visitor("minister", "Ambassadeur", "diplomat")).ok();
    var last = reception.post("/api/visits", visitor("minister", "VIP", "vip")).ok();
    assertThat(last.body().path("ticket").asInt()).isEqualTo(4);
    // The SG's room counts on its own.
    assertThat(reception.post("/api/visits", visitor("sg", "Autre", "vip")).ok().body().path("ticket").asInt())
        .isEqualTo(1);

    var minister = as(MINISTER);
    var list = "/api/visits?hostId=minister" + today();
    assertThat(texts(minister.get(list).ok().body(), "visitorName"))
        .containsExactly("Ambassadeur", "VIP", "Presse", "Citoyen");
    minister.post("/api/visits/" + citizen.text("id") + "/place", Map.of("beforeId", last.text("id"))).ok();
    assertThat(texts(minister.get(list).ok().body(), "visitorName"))
        .containsExactly("Ambassadeur", "Citoyen", "VIP", "Presse");

    minister.post("/api/visits/" + citizen.text("id") + "/admit").ok();
    minister.post("/api/visits/" + citizen.text("id") + "/admit").refused(409, "wrong-state");
    var board = as(WALL).get("/api/wall").ok().body();
    assertThat(board.path("visits")).hasSize(5);
    assertThat(board.path("programme")).hasSize(1);
    assertThat(board.path("heads")).hasSize(2);
    assertThat(board.path("visits").toString()).doesNotContain("Citoyen", "visitorName");
    minister.post("/api/visits/" + citizen.text("id") + "/finish").ok();
  }

  @Test
  void simultaneousArrivalsGetDifferentNumbers() {
    var reception = as(RECEPTION);
    var tickets =
        IntStream.range(0, 12)
            .mapToObj(
                i ->
                    CompletableFuture.supplyAsync(
                        () -> reception.post("/api/visits", visitor("minister", "V" + i, "citizen")).ok()))
            .toList()
            .stream()
            .map(f -> f.join().body().path("ticket").asInt())
            .sorted()
            .toList();
    assertThat(tickets).isEqualTo(IntStream.rangeClosed(1, 12).boxed().toList());
  }

  @Test
  void receivingAVisitorClosesTheAppointment() {
    var desk = as(DESK);
    var a = desk.get("/api/appointments?hostId=minister" + today()).ok().body().get(0);
    var form = visitor("minister", "Ambassadeur", "diplomat");
    form.put("appointmentId", a.path("id").asString());
    form.put("delegation", List.of(Map.of("name", "Conseiller", "title", "Culture")));
    var v = desk.post("/api/visits", form).ok();
    desk.post("/api/visits/" + v.text("id") + "/admit").ok();
    desk.post("/api/visits/" + v.text("id") + "/finish").ok();
    assertThat(desk.get("/api/appointments?hostId=minister" + today()).body().get(0).path("status").asString())
        .isEqualTo("done");
  }

  @Test
  void movingAnAppointmentTellsTheRightPerson() {
    var desk = as(DESK);
    var minister = as(MINISTER);
    var a = desk.post("/api/appointments", appointment("minister", "Ambassadeur", tomorrowAt(9))).ok();
    var id = a.text("id");
    assertThat(texts(minister.get("/api/notices").ok().body(), "kind")).containsExactly("added");

    var moved =
        minister.post("/api/appointments/" + id + "/reschedule", Map.of("start", tomorrowAt(11), "version", 0)).ok();
    assertThat(moved.text("rescheduledFrom")).isEqualTo(tomorrowAt(9).toString());
    var told = desk.get("/api/notices").ok().body();
    assertThat(texts(told, "kind")).containsExactly("rescheduled");
    assertThat(told.get(0).path("to").asString()).isEqualTo(tomorrowAt(11).toString());

    // The secretary still has the old page open.
    desk.put("/api/appointments/" + id, appointment("minister", "Ambassadeur", tomorrowAt(9)))
        .refused(409, "stale");
    desk.post("/api/notices/" + told.get(0).path("id").asString() + "/read").ok();
    assertThat(desk.get("/api/notices").body().get(0).path("read").asBoolean()).isTrue();
  }

  @Test
  void aSeriesIsChangedOrCancelledTogether() {
    var desk = as(DESK);
    var starts = List.of(tomorrowAt(9), tomorrowAt(33), tomorrowAt(57));
    var series =
        desk.post(
                "/api/appointments/series",
                Map.of("appointment", appointment("minister", "Point", starts.get(0)), "starts", starts))
            .ok()
            .body();
    assertThat(series).hasSize(3);
    var second = series.get(1).path("id").asString();
    var edited = appointment("minister", "Point hebdo", starts.get(1));
    desk.put("/api/appointments/" + second + "?scope=later", edited).ok();
    var all = "/api/appointments?hostId=minister&from=" + tomorrowAt(0) + "&to=" + tomorrowAt(80);
    assertThat(texts(desk.get(all).body(), "visitorName")).containsExactly("Point", "Point hebdo", "Point hebdo");
    assertThat(texts(desk.get(all).body(), "start"))
        .isEqualTo(starts.stream().map(Object::toString).toList());

    var gone = desk.post("/api/appointments/" + second + "/cancel?scope=later").ok().body();
    assertThat(gone).hasSize(2);
    desk.post("/api/appointments/" + second + "/restore").ok();
    assertThat(texts(desk.get(all).body(), "status")).containsExactly("scheduled", "scheduled", "cancelled");
  }

  @Test
  void aSummonIsAnswered() {
    var minister = as(MINISTER);
    var director = as(HERITAGE);
    var form = Map.of("hostId", "minister", "toPersonId", "p-heritage", "urgency", "immediate");
    var id = minister.post("/api/summons", form).ok().text("id");
    as(ARTS).post("/api/summons/" + id + "/reply", Map.of("status", "coming")).refused(404, "not-found");
    director.post("/api/summons/" + id + "/reply", Map.of("status", "arrived")).refused(400, "invalid");
    director.post("/api/summons/" + id + "/reply", Map.of("status", "delayed", "etaMinutes", 10)).ok();
    var seen = minister.get("/api/summons?hostId=minister" + today()).ok().body().get(0);
    assertThat(seen.path("etaMinutes").asInt()).isEqualTo(10);
    minister.post("/api/summons/" + id + "/arrived").ok();
    director.post("/api/summons/" + id + "/reply", Map.of("status", "coming")).refused(409, "wrong-state");
    as(SG).post("/api/summons", Map.of("hostId", "sg", "toPersonId", "minister", "urgency", "normal"))
        .refused(400, "cannot-be-summoned");
  }

  private Map<String, Object> request(String kind) {
    return new HashMap<>(
        Map.of(
            "hostId", "minister", "kind", kind, "subject", "Festival", "urgent", true, "minutes", 30,
            "preferred", List.of(tomorrowAt(9))));
  }

  @Test
  void anAudienceIsProposedThenConfirmed() {
    var director = as(HERITAGE);
    var desk = as(DESK);
    var id = director.post("/api/audiences", request("audience")).ok().text("id");
    desk.post("/api/audiences", request("audience")).refused(403, "not-authorized");
    director.post("/api/audiences/" + id + "/accept", Map.of("start", tomorrowAt(9))).refused(404, "not-found");
    director.post("/api/audiences/" + id + "/confirm").refused(409, "wrong-state");

    desk.post("/api/audiences/" + id + "/propose", Map.of("start", tomorrowAt(10), "note", "Plutôt 10 h")).ok();
    as(ARTS).post("/api/audiences/" + id + "/confirm").refused(404, "not-found");
    director.post("/api/audiences/" + id + "/ask-another", Map.of("start", tomorrowAt(15))).ok();
    desk.post("/api/audiences/" + id + "/propose", Map.of("start", tomorrowAt(16))).ok();
    var done = director.post("/api/audiences/" + id + "/confirm").ok();
    assertThat(done.text("status")).isEqualTo("accepted");
    desk.post("/api/audiences/" + id + "/decline", Map.of()).refused(409, "wrong-state");

    var agenda =
        desk.get("/api/appointments?hostId=minister&from=" + tomorrowAt(0) + "&to=" + tomorrowAt(23)).body();
    assertThat(agenda).hasSize(1);
    assertThat(agenda.get(0).path("start").asString()).isEqualTo(tomorrowAt(16).toString());
    assertThat(agenda.get(0).path("audienceId").asString()).isEqualTo(id);
  }

  @Test
  void aRequestIsAcceptedOnlyOnce() {
    var id = as(HERITAGE).post("/api/audiences", request("audience")).ok().text("id");
    var desk = as(DESK);
    var minister = as(MINISTER);
    var codes =
        List.of(desk, minister, desk, minister).stream()
            .map(
                a ->
                    CompletableFuture.supplyAsync(
                        () -> a.post("/api/audiences/" + id + "/accept", Map.of("start", tomorrowAt(9))).status()))
            .toList()
            .stream()
            .map(CompletableFuture::join)
            .sorted()
            .toList();
    assertThat(codes).containsExactly(200, 409, 409, 409);
    assertThat(db.sql("select count(*) from appointments where audience_id = ?", id).query(Integer.class).single())
        .isEqualTo(1);
  }

  @Test
  void aMeetingRequestConvenesTheMeeting() {
    var desk = as(DESK);
    var organ =
        desk.post(
                "/api/organs",
                Map.of("nameFr", "Agence", "nameAr", "وكالة", "headName", "Directeur AMI", "contacts", List.of(), "active", true, "version", 0))
            .ok();
    var form = request("meeting");
    form.put("organIds", List.of(organ.text("id")));
    form.put("attendeeIds", List.of("p-arts"));
    var director = as(HERITAGE);
    var id = director.post("/api/audiences", form).ok().text("id");
    var r = desk.post("/api/audiences/" + id + "/accept", Map.of("start", tomorrowAt(9), "location", "Salle A")).ok();
    assertThat(r.text("meetingId")).isNotBlank();

    var arts = as(ARTS);
    var m = arts.get("/api/meetings/mine").ok().body().get(0);
    assertThat(m.path("guests").get(0).path("name").asString()).isEqualTo("Directeur AMI");
    var path = "/api/meetings/" + r.text("meetingId");
    CompletableFuture.allOf(
            CompletableFuture.runAsync(() -> arts.post(path + "/respond", Map.of("response", "represented", "delegate", "Adjoint")).ok()),
            CompletableFuture.runAsync(() -> director.post(path + "/respond", Map.of("response", "present")).ok()))
        .join();
    as(SG).post(path + "/respond", Map.of("response", "present")).refused(404, "not-found");

    desk.post(path + "/decisions", Map.of("text", "Préparer le budget", "personId", "p-arts", "asInstruction", true)).ok();
    assertThat(texts(arts.get("/api/instructions/mine").body(), "title")).containsExactly("Préparer le budget");
    var closed = desk.post(path + "/close").ok().body();
    assertThat(texts(closed.path("invitees"), "response")).containsExactlyInAnyOrder("present", "represented");
    desk.post(path + "/decisions", Map.of("text", "Trop tard", "asInstruction", false)).refused(409, "wrong-state");
  }

  @Test
  void aFolderGoesThroughTheSgToTheMinister() {
    var sgDesk = as(SG_DESK);
    var id = sgDesk.post("/api/folders", folder("sg", "heritage")).ok().text("id");
    var path = "/api/folders/" + id;
    as(DESK).post(path + "/sign").refused(404, "not-found");
    as(SG).post(path + "/visa").ok();

    // The SG follows it, but no longer decides.
    assertThat(as(SG).get("/api/folders?hostId=sg").ok().body()).hasSize(1);
    as(SG).post(path + "/sign").refused(403, "not-authorized");
    as(DESK).post(path + "/want").refused(403, "not-authorized");
    as(MINISTER).post(path + "/want").ok();
    as(DESK).post(path + "/brought").ok();
    as(MINISTER).post(path + "/return", Map.of("remark", "Article 3")).ok();
    as(MINISTER).post(path + "/reopen").ok();
    as(MINISTER).post(path + "/visa").refused(409, "wrong-state");
    as(MINISTER).post(path + "/sign").ok();
    as(DESK).post(path + "/hand-back").ok();
    assertThat(as(HERITAGE).get("/api/folders/mine").ok().body().get(0).path("status").asString())
        .isEqualTo("handedBack");
    assertThat(as(ARTS).get("/api/folders/mine").ok().body()).isEmpty();
  }

  @Test
  void aVisaAndAHandBackCanBeUndone() {
    var path = "/api/folders/" + as(SG_DESK).post("/api/folders", folder("sg", "heritage")).ok().text("id");
    as(SG).post(path + "/recall").refused(409, "wrong-state");
    as(SG).post(path + "/visa").ok();
    as(DESK).post(path + "/recall").refused(403, "not-authorized");
    as(HERITAGE).post(path + "/recall").refused(403, "not-authorized");
    var back = as(SG).post(path + "/recall").ok();
    assertThat(back.text("hostId")).isEqualTo("sg");
    assertThat(back.body().path("visaAt").isNull()).isTrue();
    as(DESK).get(path + "/history").refused(404, "not-found");

    // Once the Minister has asked for it, it is his.
    as(SG).post(path + "/visa").ok();
    as(MINISTER).post(path + "/want").ok();
    as(SG).post(path + "/recall").refused(409, "wrong-state");

    as(MINISTER).post(path + "/return", Map.of("remark", "Article 3")).ok();
    as(DESK).post(path + "/take-back").refused(409, "wrong-state");
    as(DESK).post(path + "/hand-back").ok();
    as(SG_DESK).post(path + "/take-back").refused(403, "not-authorized");
    var again = as(DESK).post(path + "/take-back").ok();
    assertThat(again.text("status")).isEqualTo("returned");
    assertThat(again.text("remark")).isEqualTo("Article 3");
  }

  @Test
  void theOfficeMarksAnAppointmentDone() {
    var start = now.instant().plusSeconds(3600).toString();
    var form =
        Map.of(
            "hostId", "minister", "visitorName", "Mme Diallo", "categoryId", "citizen", "kind", "visit",
            "urgent", false, "start", start, "minutes", 30, "speechWanted", false, "onWall", false);
    var body = new java.util.HashMap<String, Object>(form);
    body.put("version", 0);
    var path = "/api/appointments/" + as(DESK).post("/api/appointments", body).ok().text("id");
    as(HERITAGE).post(path + "/done").refused(404, "not-found");
    as(RECEPTION).post(path + "/done").refused(404, "not-found");
    assertThat(as(DESK).post(path + "/done").ok().text("status")).isEqualTo("done");
    as(DESK).post(path + "/done").refused(409, "wrong-state");
  }

  @Test
  void aCallConcernsOnlyItsTwoSides() {
    var minister = as(MINISTER);
    var director = as(HERITAGE);
    var offer = Map.of("type", "offer", "sdp", "v=0");
    director.post("/api/calls", Map.of("toLine", "minister", "offer", offer)).refused(403, "not-authorized");
    var id = minister.post("/api/calls", Map.of("toLine", "p-heritage", "offer", offer)).ok().text("id");
    var path = "/api/calls/" + id;
    minister.post(path + "/candidates", Map.of("candidate", "c1", "sdpMid", "0", "sdpMLineIndex", 0)).ok();
    for (var other : List.of(as(ARTS), as(ADMIN), as(DESK))) other.get(path).refused(404, "not-found");
    minister.post(path + "/answer", Map.of("type", "answer", "sdp", "v=0")).refused(403, "not-authorized");
    director.post(path + "/answer", Map.of("type", "answer", "sdp", "v=0")).ok();
    assertThat(director.get(path + "/candidates").ok().body().get(0).path("candidate").path("candidate").asString())
        .isEqualTo("c1");
    director.post(path + "/status", Map.of("status", "ended")).ok();
    // Now that the Minister has called, she may call back.
    var back = director.post("/api/calls", Map.of("toLine", "minister", "offer", offer)).ok();
    minister.post("/api/calls/" + back.text("id") + "/status", Map.of("status", "declined")).ok();
    // The desk line rings at the secretariat.
    minister.post("/api/calls", Map.of("toLine", "desk-minister", "offer", offer)).ok();
    assertThat(as(DESK).get("/api/calls").ok().body()).hasSize(1);
  }

  @Test
  void aPortraitWaitsForApproval() {
    var director = as(HERITAGE);
    db.sql(
            "insert into files (id, kind, content_type, bytes, created_by, created_at)"
                + " values ('pic', 'portrait', 'image/jpeg', '\\x00', 'x', now())")
        .update();
    director.put("/api/photo-requests/mine", Map.of("photo", "/api/files/pic")).ok();
    director.post("/api/photo-requests/p-heritage/approve").refused(403, "not-authorized");
    var p = as(DESK).post("/api/photo-requests/p-heritage/approve").ok();
    assertThat(p.text("photoUrl")).isEqualTo("/api/files/pic");
    assertThat(director.get("/api/photo-requests/mine").ok().body()).isEmpty();
  }

  @Test
  void settingsAndAccounts() {
    var admin = as(ADMIN);
    var s = admin.get("/api/settings").ok().body();
    assertThat(s.path("reminderMinutes").asInt()).isEqualTo(10);
    admin.put("/api/settings", s).ok();
    as(DESK).put("/api/settings", s).refused(403, "not-authorized");
    var form = Map.of("displayName", "Deux", "role", "reception", "email", "ACCUEIL@demo.mr", "password", "long enough");
    admin.post("/api/accounts/dashboard", form).refused(409, "email-in-use");
    assertThat(admin.get("/api/accounts").ok().body().toString()).doesNotContain("argon2", "secretHash");
    admin.post("/api/accounts/dashboard", Map.of("displayName", "")).refused(400, "invalid");
  }

  @Test
  void anOfficialPostIsHeldByAsManyPeopleAsItHasSeats() {
    var desk = as(DESK);
    desk.put("/api/directorates/books", directorate("Livre", "books-head", "books-deputy")).ok();
    desk.post("/api/people", person("Aïcha", "nowhere")).refused(400, "wrong-post");
    var first = desk.post("/api/people", person("Aïcha", "books-head")).ok();
    assertThat(first.text("postId")).isEqualTo("books-head");
    desk.post("/api/people", person("Sidi", "books-head")).refused(409, "conflict");
    var second = desk.post("/api/people", person("Sidi", "books-deputy")).ok();
    desk.put("/api/people/" + second.text("id"), person("Sidi", "books-head")).refused(409, "conflict");

    // Whoever leaves frees the post, and comes back without it once it is taken.
    desk.put("/api/people/" + first.text("id") + "/active", Map.of("active", false)).ok();
    var moved = desk.put("/api/people/" + second.text("id"), person("Sidi", "books-head")).ok();
    assertThat(moved.text("postId")).isEqualTo("books-head");
    var back = desk.put("/api/people/" + first.text("id") + "/active", Map.of("active", true)).ok();
    assertThat(back.body().path("postId").isString()).isFalse();

    // A post is given up by leaving it out.
    var free = person("Sidi", null);
    free.put("version", moved.body().path("version").asLong());
    assertThat(desk.put("/api/people/" + second.text("id"), free).ok().body().path("postId").isString()).isFalse();
  }
}
