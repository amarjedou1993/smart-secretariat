package mr.smartsecretariat.admin;

import java.util.Locale;
import mr.smartsecretariat.common.Db;
import mr.smartsecretariat.common.Now;
import mr.smartsecretariat.common.ServerSettings;
import mr.smartsecretariat.common.Text;
import mr.smartsecretariat.security.Account;
import mr.smartsecretariat.security.Role;
import mr.smartsecretariat.security.Secrets;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;

/** On an empty database, creates the super-admin named in the settings, once. */
@Component
@Order(1)
class FirstAdmin implements ApplicationRunner {
  private static final Logger log = LoggerFactory.getLogger(FirstAdmin.class);
  private final Db db;
  private final Now now;
  private final ServerSettings settings;
  private final Secrets secrets;

  FirstAdmin(Db db, Now now, ServerSettings settings, Secrets secrets) {
    this.db = db;
    this.now = now;
    this.settings = settings;
    this.secrets = secrets;
  }

  @Override
  public void run(ApplicationArguments args) {
    if (db.sql("select count(*) from accounts").query(Integer.class).single() > 0) return;
    var email = Text.clean(settings.adminEmail());
    if (email == null) {
      log.warn("No account yet: set SMARTSEC_ADMIN_EMAIL and SMARTSEC_ADMIN_PASSWORD, then restart");
      return;
    }
    Secrets.checkPassword(settings.adminPassword());
    db.insert(
        new Account(
            Text.id(),
            Account.Kind.dashboard,
            Role.superAdmin,
            null,
            "Super-administrateur",
            "SA",
            email.toLowerCase(Locale.ROOT),
            secrets.hash(settings.adminPassword()),
            true,
            0,
            null,
            now.instant()));
    log.info("First super-admin created. Remove SMARTSEC_ADMIN_PASSWORD from the settings.");
  }
}
