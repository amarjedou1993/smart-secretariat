import { useState } from "react";
import { useSession } from "../app/session";
import { useI18n } from "../i18n";
import { Button, Dialog, Field, FieldGroup, useAct } from "../ui/kit";
import { refusalOf } from "../ui/refusals";

/**
 * One's own password, on the ministry's server. Offered by itself while the
 * password is the one the super-admin chose.
 */
export function ChangePassword({
  first,
  onClose,
}: {
  first?: boolean;
  onClose: () => void;
}) {
  const { t } = useI18n();
  const { auth, api } = useSession();
  const act = useAct();
  const [text, setText] = useState({ current: "", next: "", again: "" });
  const [tried, setTried] = useState(false);
  const [refused, setRefused] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);
  const type = (field: keyof typeof text) => (v: string) => {
    setText({ ...text, [field]: v });
    setRefused(null);
  };
  const errors = {
    current: text.current ? undefined : t("errPasswordEmpty"),
    next:
      text.next.length < api.minPassword
        ? t("webPasswordMin", { n: api.minPassword })
        : text.next === text.current
          ? t("webPasswordSame")
          : undefined,
    again: text.again === text.next ? undefined : t("webPasswordDiffers"),
  };
  const save = async () => {
    setTried(true);
    if (busy || Object.values(errors).some(Boolean)) return;
    setBusy(true);
    try {
      await auth.changeSecret!(text.current, text.next);
      void act(async () => {}, t("webPasswordChanged"));
      onClose();
    } catch (e) {
      const code = (e as { code?: string }).code;
      setRefused(
        code === "wrong-credentials"
          ? "webPasswordWrong"
          : code === "locked"
            ? "webLocked"
            : refusalOf(e),
      );
    } finally {
      setBusy(false);
    }
  };
  const shown = (k: keyof typeof text) => (tried ? errors[k] : undefined);
  return (
    <Dialog
      narrow
      title={t("webChangePassword")}
      onClose={onClose}
      foot={
        <>
          <Button kind="ghost" onClick={onClose}>
            {t(first ? "later" : "cancel")}
          </Button>
          <Button busy={busy} type="submit" form="change-password">
            {t("save")}
          </Button>
        </>
      }
    >
      <form
        id="change-password"
        className="form"
        noValidate
        onSubmit={(e) => {
          e.preventDefault();
          void save();
        }}
      >
        {first && <p className="muted">{t("webPasswordFirst")}</p>}
        <FieldGroup>
          <Field
            label={t("webPasswordNow")}
            type="password"
            autoComplete="current-password"
            maxLength={200}
            value={text.current}
            error={shown("current")}
            onChange={type("current")}
          />
          <Field
            label={t("newPassword")}
            type="password"
            autoComplete="new-password"
            maxLength={200}
            value={text.next}
            error={shown("next")}
            onChange={type("next")}
          />
          <Field
            label={t("webPasswordAgain")}
            type="password"
            autoComplete="new-password"
            maxLength={200}
            value={text.again}
            error={shown("again")}
            onChange={type("again")}
          />
        </FieldGroup>
        {refused && (
          <p className="err" role="alert">
            {t(refused)}
          </p>
        )}
      </form>
    </Dialog>
  );
}

/** Asked once at each opening, until the person has a password of their own. */
export function FirstPassword() {
  const { auth, user } = useSession();
  const [later, setLater] = useState(false);
  if (later || !user?.secretProvisional || !auth.changeSecret) return null;
  return <ChangePassword first onClose={() => setLater(true)} />;
}
