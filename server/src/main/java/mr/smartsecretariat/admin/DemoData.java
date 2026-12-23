package mr.smartsecretariat.admin;

import java.time.Duration;
import java.util.List;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.Text;
import mr.smartsecretariat.directory.Directory.Directorate;
import mr.smartsecretariat.directory.Directory.Post;
import mr.smartsecretariat.directory.Directory.VisitorCategory;
import mr.smartsecretariat.directory.Person;
import mr.smartsecretariat.reception.Appointment;
import mr.smartsecretariat.security.Account;
import mr.smartsecretariat.security.Office;
import mr.smartsecretariat.security.Permission;
import mr.smartsecretariat.security.Role;
import mr.smartsecretariat.security.Secrets;
import org.slf4j.LoggerFactory;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.context.annotation.Profile;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Transactional;

/**
 * A fictional ministry with known passwords, for development and demos. Only
 * exists with the "demo" profile, and only fills an empty database.
 */
@Component
@Profile("demo")
@Order(0)
class DemoData implements ApplicationRunner {
  static final String PASSWORD = "demo1234";

  private final Db db;
  private final Now now;
  private final Secrets secrets;

  DemoData(Db db, Now now, Secrets secrets) {
    this.db = db;
    this.now = now;
    this.secrets = secrets;
  }

  @Override
  @Transactional
  public void run(ApplicationArguments args) {
    if (db.sql("select count(*) from accounts").query(Integer.class).single() > 0) return;
    LoggerFactory.getLogger(DemoData.class).warn("DEMO data and known passwords loaded");

    directorate("heritage", "Direction du Patrimoine culturel", "مديرية التراث الثقافي", 1,
        new Post("heritage-head", "Directeur du Patrimoine", "مدير التراث", "director", 1),
        new Post("heritage-deputy", "Directeur adjoint du Patrimoine", "المدير المساعد للتراث", "deputy", 1));
    directorate("arts", "Direction des Arts et du Spectacle", "مديرية الفنون والعروض", 2,
        new Post("arts-head", "Directeur des Arts", "مدير الفنون", "director", 1),
        new Post("arts-deputy", "Directeur adjoint des Arts", "المدير المساعد للفنون", "deputy", 1));

    person("minister", "Monsieur le Ministre", "Ministre de la Culture", "وزير الثقافة", "sg", Role.minister, null);
    person("p-sg", "Sidi Ould Demo", "Secrétaire général", "الأمين العام", "sg", Role.secretaryGeneral, null);
    person("p-heritage", "Aminetou Mint Exemple", "Directrice du Patrimoine", "مديرة التراث", "director", Role.director, "heritage");
    person("p-arts", "Cheikh Ould Modèle", "Directeur des Arts", "مدير الفنون", "director", Role.director, "arts");
    person("p-adviser", "Mariem Mint Essai", "Conseillère juridique", "المستشارة القانونية", "adviser", Role.adviser, null);

    person("p-cabinet", "Brahim Ould Test", "Directeur de Cabinet", "مدير الديوان", "adviser", Role.cabinetDirector, null);
    person("p-sg-adviser", "Oumar Ba Fictif", "Conseiller du SG", "مستشار الأمين العام", "adviser", Role.adviser, null);
    person("p-protocol", "Khadija Mint Demo", "Chargée de mission, protocole", "مكلفة بمهمة، التشريفات", "mission", Role.chargeDeMission, null);
    person("p-writer", "Moussa Exemple", "Conseiller, discours", "مستشار، الخطابات", "adviser", Role.adviser, null);
    db.sql("update people set attached_to = case id when 'p-sg-adviser' then 'sg' else 'minister' end where role in ('adviser', 'chargeDeMission')").update();
    db.sql("update people set post_id = directorate_id || '-head' where role = 'director'").update();
    db.insert(new Grants.PersonGrant("p-protocol", Permission.protocol, Office.minister));
    db.insert(new Grants.PersonGrant("p-writer", Permission.speeches, Office.minister));

    account("admin@demo.mr", "Super-administrateur", Role.superAdmin, null);
    account("ministre@demo.mr", "Monsieur le Ministre", Role.minister, "minister");
    account("secretariat@demo.mr", "Secrétariat du Ministre", Role.secretariat, null);
    account("sg@demo.mr", "Sidi Ould Demo", Role.secretaryGeneral, "p-sg");
    account("secretariat.sg@demo.mr", "Secrétariat du SG", Role.sgSecretariat, null);
    account("directeur@demo.mr", "Aminetou Mint Exemple", Role.director, "p-heritage");
    account("directeur.arts@demo.mr", "Cheikh Ould Modèle", Role.director, "p-arts");
    account("cabinet@demo.mr", "Brahim Ould Test", Role.cabinetDirector, "p-cabinet");
    account("protocole@demo.mr", "Khadija Mint Demo", Role.chargeDeMission, "p-protocol");
    account("discours@demo.mr", "Moussa Exemple", Role.adviser, "p-writer");
    account("accueil@demo.mr", "Accueil", Role.reception, null);
    account("ecran@demo.mr", "Écran d'accueil", Role.wallScreen, null);

    var categories = db.list(VisitorCategory.class, "order by id").stream().map(VisitorCategory::id).toList();
    var names = List.of("Ambassadeur (démo)", "Association Théâtre (démo)", "Éditeur (démo)", "Musée (démo)");
    for (var i = 0; i < names.size(); i++) {
      db.insert(
          new Appointment(
              Text.id(), Office.minister, names.get(i), null, categories.get(i), "Entretien", null,
              now.startOfToday().plus(Duration.ofHours(9 + i)), 30, Appointment.Status.scheduled,
              null, null, null, i == 1, null, Appointment.Kind.visit, false, null, null, false, 0));
    }
  }

  private void directorate(String id, String fr, String ar, int order, Post... posts) {
    db.insert(new Directorate(id, fr, ar, order, List.of(), List.of(posts), true));
  }

  private void person(
      String id, String name, String fr, String ar, String category, Role role, String directorate) {
    db.insert(
        new Person(id, name, fr, ar, category, role, directorate, null, null, null, null, null, role != Role.minister, true, 0));
  }

  private void account(String email, String name, Role role, String personId) {
    db.insert(
        new Account(
            Text.id(), Account.Kind.dashboard, role, personId, name, Text.initials(name), email,
            secrets.hash(PASSWORD), false, 0, null, now.instant()));
  }
}
