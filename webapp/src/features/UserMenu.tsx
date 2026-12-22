import { SignOutIcon } from '@phosphor-icons/react';
import { useUser } from '../app/session';
import { useSignOut } from '../app/Shell';
import { useI18n } from '../i18n';
import { Menu } from '../ui/kit';

/** The round initials at the top of a phone or tablet home. */
export function UserMenu() {
  const { t } = useI18n();
  const user = useUser();
  const signOut = useSignOut();
  return (
    <div className="user-menu">
      <Menu
        label={user.displayName}
        items={[{ label: t('signOut'), icon: SignOutIcon, onPick: signOut }]}
        button={(p) => (
          <button type="button" className="avatar" aria-label={user.displayName} {...p}>
            {user.initials}
          </button>
        )}
      />
    </div>
  );
}
