import {
  AndroidLogoIcon,
  DeviceTabletIcon,
  GitCommitIcon,
  InfoIcon,
  PlusIcon,
  TelevisionIcon,
  TranslateIcon,
  DevicesIcon,
} from '@phosphor-icons/react';
import { useState } from 'react';
import { useNow } from '../../app/clock';
import { useDevices } from '../../app/data';
import { type Device, isOnline } from '../../data/models';
import { roleKey } from '../../data/roles';
import { useI18n } from '../../i18n';
import { sameDay } from '../../lib/time';
import { Button, Empty, Fact, Loaded, Tile, BoxTitle } from '../../ui/kit';
import { PageHeader } from '../../ui/tools';
import { CreateAccount } from './CreateAccount';

/** « En ligne · il y a 1 min », « Hors ligne depuis 08:14 ». */
export function useSeen() {
  const { t, hm, dayTime, waited } = useI18n();
  const now = useNow();
  return (d: Device) => {
    const on = isOnline(d, now);
    return {
      on,
      text: on
        ? `${t('deviceOnline')} · ${t('webAgo', { time: waited(d.lastSeen, now) })}`
        : t('deviceOffline', { since: sameDay(d.lastSeen, now) ? hm(d.lastSeen) : dayTime(d.lastSeen) }),
    };
  };
}

export function DevicesPage() {
  const { t } = useI18n();
  const live = useDevices();
  const now = useNow();
  const [adding, setAdding] = useState(false);
  return (
    <>
      <PageHeader title={t('navDevices')} subtitle={t('devicesSubtitle')} />
      <div className="toolbar">
        <Button icon={PlusIcon} onClick={() => setAdding(true)}>
          {t('addTablet')}
        </Button>
      </div>
      <section className="box">
        <Loaded live={live}>
          {(all) => {
            const online = all.filter((d) => isOnline(d, now));
            // Quiet ones first: they are the ones to look at.
            const sorted = [...all].sort(
              (a, b) => Number(isOnline(a, now)) - Number(isOnline(b, now)) || a.name.localeCompare(b.name),
            );
            return all.length ? (
              <>
                <div className="box-head">
                  <BoxTitle icon={DevicesIcon} tone="waiting">{t('webDevicesOnline')}</BoxTitle>
                  <span className="count">{t('webDevicesOfTotal', { online: online.length, total: all.length })}</span>
                </div>
                <ul className="devices">
                  {sorted.map((d) => (
                    <DeviceCard key={d.id} device={d} />
                  ))}
                </ul>
              </>
            ) : (
              <Empty icon={DeviceTabletIcon}>{t('devicesEmpty')}</Empty>
            );
          }}
        </Loaded>
      </section>
      <p className="note tone-muted" style={{ marginBlockStart: 14 }}>
        <InfoIcon size={18} weight="bold" aria-hidden />
        {t('devicesHint')}
      </p>
      {adding && <CreateAccount onClose={() => setAdding(false)} />}
    </>
  );
}

function DeviceCard({ device: d }: { device: Device }) {
  const { t } = useI18n();
  const seen = useSeen()(d);
  return (
    <li className="inner device">
      <div className="person-line">
        <Tile icon={d.role === 'wallScreen' ? TelevisionIcon : DeviceTabletIcon} />
        <div>
          <b dir="auto">{d.name}</b>
          <small>{d.role in roleKey && t(roleKey[d.role])}</small>
        </div>
      </div>
      <p className={`state ${seen.on ? '' : 'off'}`} style={{ marginBlockStart: 14 }}>
        <span className={`lamp ${seen.on ? '' : 'off'}`} aria-hidden />
        {seen.text}
      </p>
      <p className="facts">
        {d.platform && <Fact icon={AndroidLogoIcon}>{d.platform}</Fact>}
        <Fact icon={GitCommitIcon}>{t('deviceVersion', { id: d.version ?? '?' })}</Fact>
        {d.locale && <Fact icon={TranslateIcon}>{d.locale === 'ar' ? 'العربية' : 'Français'}</Fact>}
      </p>
    </li>
  );
}
