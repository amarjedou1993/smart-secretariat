import { LockKeyIcon, SignOutIcon, TranslateIcon } from "../ui/icons";
import { useState } from "react";
import { usePages } from "../app/pages";
import { useSession, useUser } from "../app/session";
import { useSignOut } from "../app/Shell";
import { useI18n } from "../i18n";
import { Menu } from "../ui/kit";
import { ChangePassword } from "./ChangePassword";

/** The round initials at the top of a phone or tablet home. */
export function UserMenu() {
  const { t, ar, setLang } = useI18n();
  // Without the bar at the foot there is no « Menu » to change it in.
  const alone = usePages().length < 2;
  const user = useUser();
  const signOut = useSignOut();
  const { auth } = useSession();
  const [changing, setChanging] = useState(false);
  return (
    <div className="user-menu">
      <Menu
        label={user.displayName}
        items={[
          ...(alone
            ? [
                {
                  label: ar ? "Français" : "العربية",
                  icon: TranslateIcon,
                  onPick: () => setLang(ar ? "fr" : "ar"),
                },
              ]
            : []),
          ...(auth.changeSecret
            ? [
                {
                  label: t("webChangePassword"),
                  icon: LockKeyIcon,
                  onPick: () => setChanging(true),
                },
              ]
            : []),
          { label: t("signOut"), icon: SignOutIcon, onPick: signOut },
        ]}
        button={(p) => (
          <button
            type="button"
            className="avatar"
            aria-label={user.displayName}
            {...p}
          >
            {user.initials}
          </button>
        )}
      />
      {changing && <ChangePassword onClose={() => setChanging(false)} />}
    </div>
  );
}
