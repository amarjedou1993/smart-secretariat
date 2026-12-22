import { SignOutIcon, TranslateIcon } from '@phosphor-icons/react';
import { usePages } from '../app/pages';
import { useUser } from '../app/session';
import { useSignOut } from '../app/Shell';
import { useI18n } from '../i18n';
import { Menu } from '../ui/kit';

/** The round initials at the top of a phone or tablet home. */
export function UserMenu() {
  const { t, ar, setLang } = useI18n();
  // Without the bar at the foot there is no « Menu » to change it in.
  const alone = usePages().length < 2;
  const user = useUser();
  const signOut = useSignOut();
  return (
    <div className="user-menu">
      <Menu
        label={user.displayName}
        items={[
          ...(alone
            ? [{ label: ar ? 'Français' : 'العربية', icon: TranslateIcon, onPick: () => setLang(ar ? 'fr' : 'ar') }]
            : []),
          { label: t('signOut'), icon: SignOutIcon, onPick: signOut },
        ]}
        button={(p) => (
          <button type="button" className="avatar" aria-label={user.displayName} {...p}>
            {user.initials}
          </button>
        )}
      />
    </div>
  );
}
