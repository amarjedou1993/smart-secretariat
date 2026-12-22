import {
  ArrowRightIcon,
  CalendarCheckIcon,
  CrownIcon,
  EnvelopeSimpleIcon,
  EyeIcon,
  EyeSlashIcon,
  LockSimpleIcon,
  SignatureIcon,
  SignInIcon,
} from "../ui/icons";
import { useId, useState } from "react";
import { useSession } from "../app/session";
import type { AppUser } from "../data/models";
import { roleKey } from "../data/roles";
import { useI18n } from "../i18n";
import { Button, Field, Tile } from "../ui/kit";
import { LanguageSwitch, LookButton, usePageTitle } from "../ui/tools";

const messages: Record<string, string> = {
  "wrong-credentials": "signInError",
  network: "networkError",
  locked: "webLocked",
  "not-authorized": "notAuthorized",
  "ask-admin": "resetAskAdmin",
};

/** The review build's accounts, all with one public password. */
export interface DemoAccounts {
  password: string;
  users: Record<string, AppUser>;
}

export function Login({ demo }: { demo?: DemoAccounts }) {
  const { t, lang } = useI18n();
  const { auth, error } = useSession();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [shown, setShown] = useState(false);
  const [busy, setBusy] = useState(false);
  const [tried, setTried] = useState(false);
  const [failed, setFailed] = useState<string | null>(null);
  const [resetTo, setResetTo] = useState<string | null>(null);
  const id = useId();
  usePageTitle(t("loginTitle"));

  const emailError = !email.trim()
    ? t("errEmailEmpty")
    : /^\S+@\S+\.\S+$/.test(email.trim())
      ? undefined
      : t("invalidEmail");
  const passwordError = password ? undefined : t("errPasswordEmpty");

  async function enter(mail: string, secret: string) {
    if (busy) return;
    setBusy(true);
    setFailed(null);
    setResetTo(null);
    try {
      await auth.signIn(mail, secret);
    } catch (e) {
      setFailed(
        messages[(e as { code?: string }).code ?? ""] ?? "networkError",
      );
      setBusy(false);
    }
  }
  async function forgot() {
    setResetTo(null);
    if (emailError) return setFailed("webResetNeedsEmail");
    if (busy) return;
    setBusy(true);
    setFailed(null);
    try {
      await auth.resetPassword(email, lang);
      setResetTo(email.trim());
    } catch (e) {
      setFailed(
        messages[(e as { code?: string }).code ?? ""] ?? "networkError",
      );
    } finally {
      setBusy(false);
    }
  }
  const problem = failed ?? (error ? "networkError" : null);

  return (
    <div className="login">
      <aside className="show" aria-label={t("loginShowcaseTitle")}>
        <div className="brand">
          <span className="mono" aria-hidden>
            S
          </span>
          <div>
            <b>Smart Secretariat</b>
            <small>{t("cabinetOfMinister")}</small>
          </div>
        </div>
        {/* A picture of the app, not controls. */}
        <div className="sample" aria-hidden>
          <div className="box pad">
            <div className="row">
              <Tile icon={CrownIcon} tone="accent" big />
              <div>
                <p className="kicker tone-accent">{t("loginSampleKicker")}</p>
                <h3>S.E. l'Ambassadeur du Japon</h3>
              </div>
            </div>
            <span className="btn primary wide fake">
              <SignInIcon size={18} className="flip" />
              {t("admit")}
            </span>
          </div>
          <div className="box row line">
            <Tile icon={CalendarCheckIcon} tone="info" />
            {t("loginSampleTime")}
          </div>
          <div className="box row line">
            <Tile icon={SignatureIcon} tone="accent" />
            {t("loginSampleSign")}
          </div>
        </div>
        <div>
          <h2>{t("loginShowcaseTitle")}</h2>
          <p className="big">{t("loginShowcaseBody")}</p>
        </div>
      </aside>

      <div className="login-side">
        <header className="login-top">
          <LookButton />
          <LanguageSwitch />
        </header>
        <main className="login-form">
          <h1>{t("loginTitle")}</h1>
          <p>{t("signInSubtitle")}</p>
          <form
            className="form"
            noValidate
            onSubmit={(e) => {
              e.preventDefault();
              setTried(true);
              if (!emailError && !passwordError) void enter(email, password);
            }}
          >
            <Field
              above
              label={t("emailLabel")}
              type="email"
              icon={EnvelopeSimpleIcon}
              autoComplete="username"
              placeholder={t("webEmailHint")}
              value={email}
              onChange={setEmail}
              error={tried ? emailError : undefined}
            />
            <div className="field">
              <div className="label-line">
                <label htmlFor={id}>{t("passwordLabel")}</label>
                <button
                  type="button"
                  className="text-link"
                  onClick={() => void forgot()}
                >
                  {t("webForgot")}
                </button>
              </div>
              <div className="password with-icon">
                <input
                  id={id}
                  className="input"
                  type={shown ? "text" : "password"}
                  autoComplete="current-password"
                  placeholder="••••••••"
                  value={password}
                  aria-invalid={(tried && !!passwordError) || undefined}
                  aria-describedby={
                    tried && passwordError ? `${id}-e` : undefined
                  }
                  onChange={(e) => setPassword(e.target.value)}
                />
                <LockSimpleIcon size={20} aria-hidden />
                <button
                  type="button"
                  aria-label={t(shown ? "hidePassword" : "showPassword")}
                  onClick={() => setShown(!shown)}
                >
                  {shown ? <EyeSlashIcon size={20} /> : <EyeIcon size={20} />}
                </button>
              </div>
              {tried && passwordError && (
                <p className="err" id={`${id}-e`} role="alert">
                  {passwordError}
                </p>
              )}
            </div>
            {problem && (
              <p className="note tone-urgent" role="alert">
                <LockSimpleIcon size={18} aria-hidden />
                {t(problem)}
              </p>
            )}
            {resetTo && (
              <p className="note tone-ok" role="status">
                <EnvelopeSimpleIcon size={18} aria-hidden />
                {t("webResetSent", { email: resetTo })}
              </p>
            )}
            <Button
              type="submit"
              className="go"
              icon={ArrowRightIcon}
              flip
              wide
              busy={busy}
            >
              {t("signInButton")}
            </Button>
          </form>
          {demo && (
            <div className="demo-users">
              <span className="kicker">{t("webDemoAs")}</span>
              <div className="chips">
                {Object.entries(demo.users).map(([mail, u]) => (
                  <button
                    key={mail}
                    type="button"
                    className="chip"
                    onClick={() => void enter(mail, demo.password)}
                  >
                    {t(roleKey[u.role])}
                  </button>
                ))}
              </div>
            </div>
          )}
        </main>
        <footer className="login-secure">
          <LockSimpleIcon size={16} aria-hidden />
          {t("loginSecure")}
        </footer>
      </div>
    </div>
  );
}
