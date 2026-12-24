import type { Icon } from './glyph';
import {
  CaretLeftIcon,
  ArrowsLeftRightIcon,
  BellIcon,
  BellRingingIcon,
  CameraIcon,
  CalendarXIcon,
  ChecksIcon,
  CircleHalfIcon,
  DeviceTabletIcon,
  FileDashedIcon,
  FilePdfIcon,
  HandWavingIcon,
  MoonIcon,
  MoonStarsIcon,
  PaperPlaneTiltIcon,
  PlusCircleIcon,
  SpeakerHighIcon,
  ClipboardTextIcon,
  SunIcon,
} from './icons';
import { type ReactNode, useEffect, useState } from 'react';
import { useLocation, useNavigate } from 'react-router';
import { useNow } from '../app/clock';
import { useAudiences, useInstructions, useNotices, usePhotoRequests, useSettings } from '../app/data';
import { type LookMode, lookModes, useLook } from '../app/look';
import { useNavPages } from '../app/simple';
import { useSession } from '../app/session';
import { instructionName, noticeText } from '../app/words';
import type { AudienceRequest, Instruction, Notice, NoticeKind, PhotoRequest } from '../data/models';
import { SoundSettings } from '../features/SoundSettings';
import { useI18n } from '../i18n';
import { hijriLabel } from '../lib/time';
import { useMedia } from '../lib/media';
import { type Clearable, SwipeRow, useClear, useKept } from './Swipe';
import { Button, Empty, Menu, Popover, RoundButton, Segmented, Tile, type Tone, useAct } from './kit';

const lookIcons: Record<LookMode, Icon> = {
  auto: CircleHalfIcon,
  light: SunIcon,
  night: MoonIcon,
  device: DeviceTabletIcon,
};
const lookNames: Record<LookMode, string> = {
  auto: 'lookAuto',
  light: 'lookLight',
  night: 'lookNight',
  device: 'lookDevice',
};

export function LookButton() {
  const { t } = useI18n();
  const { mode, night, setMode } = useLook();
  return (
    <Menu
      label={t('lookTitle')}
      items={lookModes.map((m) => ({
        label: t(lookNames[m]),
        hint: t(`${lookNames[m]}Hint`),
        icon: lookIcons[m],
        checked: m === mode,
        onPick: () => setMode(m),
      }))}
      button={(p) => <RoundButton icon={night ? MoonIcon : SunIcon} label={t('lookTitle')} {...p} />}
    />
  );
}

/** The same choice, laid out in the phone's menu. */
export function LookSwitch() {
  const { t } = useI18n();
  const { mode, setMode } = useLook();
  return (
    <section className="look-switch">
      <h2>{t('lookTitle')}</h2>
      <Segmented
        wide
        label={t('lookTitle')}
        value={mode}
        onChange={setMode}
        options={lookModes.map((m) => ({
          value: m,
          label: t(lookNames[m]),
          icon: lookIcons[m],
        }))}
      />
      <p className="muted">{t(`${lookNames[mode]}Hint`)}</p>
    </section>
  );
}

export function LanguageSwitch({ wide }: { wide?: boolean }) {
  const { t, lang, setLang } = useI18n();
  return (
    <Segmented
      wide={wide}
      label={t('webLanguage')}
      value={lang}
      onChange={setLang}
      options={[
        { value: 'fr', label: 'Français', lang: 'fr' },
        { value: 'ar', label: 'العربية', lang: 'ar' },
      ]}
    />
  );
}

export function OfficeSwitch() {
  const { t } = useI18n();
  const { office, setOffice, canSwitchOffice } = useSession();
  if (!canSwitchOffice) return null;
  return (
    <Segmented
      wide
      label={t('officeSwitch')}
      value={office}
      onChange={setOffice}
      options={[
        { value: 'minister', label: t('officeMinister') },
        { value: 'sg', label: t('officeSgShort') },
      ]}
    />
  );
}

const noticeIcons: Record<NoticeKind, [Icon, Tone]> = {
  added: [PlusCircleIcon, 'ok'],
  rescheduled: [ArrowsLeftRightIcon, 'accent'],
  cancelled: [CalendarXIcon, 'urgent'],
  delegated: [PaperPlaneTiltIcon, 'info'],
  speechAdded: [FilePdfIcon, 'ok'],
  speechMissing: [FileDashedIcon, 'urgent'],
};

/** A notice, or the word that something waits: gone from the bell, the thing itself stays on its page. */
const clears = {
  notice: (n: Notice) => ({ kind: 'notice' as const, id: n.id, at: n.createdAt }),
  request: (r: AudienceRequest) => ({ kind: 'request' as const, id: r.id, at: r.createdAt }),
  task: (i: Instruction) => ({ kind: 'task' as const, id: i.id, at: i.updatedAt ?? i.createdAt }),
  photo: (p: PhotoRequest) => ({ kind: 'photo' as const, id: p.id, at: p.requestedAt }),
};

export function Bell() {
  const i18n = useI18n();
  const { t, waited } = i18n;
  const { api } = useSession();
  const now = useNow();
  const act = useAct();
  const go = useNavigate();
  const kept = useKept();
  const clear = useClear();
  const notices = kept(useNotices().data ?? [], clears.notice);
  const requests = kept(
    (useAudiences().data ?? []).filter((r) => r.status === 'pending'),
    clears.request,
  );
  const done = kept(
    (useInstructions().data ?? []).filter((i) => i.status === 'done'),
    clears.task,
  );
  const photos = kept(usePhotoRequests().data ?? [], clears.photo);
  const unread = notices.filter((n) => !n.read);
  const [sounds, setSounds] = useState(false);
  const all: Clearable[] = [
    ...requests.map(clears.request),
    ...done.map(clears.task),
    ...photos.map(clears.photo),
    ...notices.map(clears.notice),
  ];
  const count = unread.length + requests.length + done.length + photos.length;

  const row = (what: Clearable, icon: Icon, tone: Tone, text: string, since: Date, fresh: boolean, open: () => void) => (
    <SwipeRow as="li" key={what.id} clear={what}>
      <button type="button" className={`notice ${fresh ? 'unread' : ''}`} onClick={open}>
        <Tile icon={icon} tone={tone} />
        <span>
          <p>{text}</p>
          <small>{waited(since, now)}</small>
        </span>
      </button>
    </SwipeRow>
  );

  return (
    <>
      <Popover
        role="dialog"
        button={(p) => (
          <RoundButton icon={BellRingingIcon} badge={count} label={`${t('notices')} · ${t('notifCount', { count })}`} {...p} />
        )}
        panel={(close) => {
          const open = (path: string) => () => {
            close();
            void go(path);
          };
          const read = (n: Notice) => () => {
            if (!n.read) void act(() => api.markNoticeRead(n));
            if (n.link?.startsWith('/')) open(n.link)();
            else if (n.kind === 'speechAdded' || n.kind === 'speechMissing') open('/speeches')();
            else open('/agenda')();
          };
          return (
            <section className="pop-panel notices" role="dialog" aria-label={t('notices')}>
              <header>
                <h2>{t('notices')}</h2>
                {unread.length > 0 && (
                  <button
                    type="button"
                    className="link"
                    style={{ marginInlineStart: 'auto' }}
                    onClick={() =>
                      void act(async () => {
                        await Promise.all(unread.map((n) => api.markNoticeRead(n)));
                      })
                    }
                  >
                    <ChecksIcon size={17} aria-hidden />
                    {t('markAllRead')}
                  </button>
                )}
              </header>
              {count + notices.length === 0 && (
                <div data-first tabIndex={-1}>
                  <Empty icon={BellIcon}>{t('notifAllClear')}</Empty>
                </div>
              )}
              <ul>
                {requests.map((r) =>
                  row(
                    clears.request(r),
                    HandWavingIcon,
                    r.urgent ? 'urgent' : 'info',
                    t(r.kind === 'meeting' ? 'notifMeetingRequest' : 'notifAudience', { name: r.fromName }),
                    r.createdAt,
                    true,
                    open('/audiences'),
                  ),
                )}
                {done.map((i) =>
                  row(
                    clears.task(i),
                    ClipboardTextIcon,
                    'ok',
                    `${t('notifInstructionDone', { name: i.toName })} · ${instructionName(i, i18n)}`,
                    i.updatedAt ?? i.createdAt,
                    true,
                    open(`/instructions?id=${i.id}`),
                  ),
                )}
                {photos.map((p) =>
                  row(
                    clears.photo(p),
                    CameraIcon,
                    'accent',
                    t('notifPhoto', { name: p.personName }),
                    p.requestedAt,
                    true,
                    open('/manage'),
                  ),
                )}
                {notices
                  .slice(0, 30)
                  .map((n) => row(clears.notice(n), ...noticeIcons[n.kind], noticeText(n, i18n), n.createdAt, !n.read, read(n)))}
              </ul>
              <footer>
                <button
                  type="button"
                  className="link"
                  onClick={() => {
                    close();
                    setSounds(true);
                  }}
                >
                  <SpeakerHighIcon size={18} aria-hidden />
                  {t('soundsTitle')}
                </button>
                {all.length > 0 && (
                  <button type="button" className="link clear-all" onClick={() => void clear(all)}>
                    {t('removeAll')}
                  </button>
                )}
              </footer>
            </section>
          );
        }}
      />
      {sounds && <SoundSettings onClose={() => setSounds(false)} />}
    </>
  );
}

/** « 12 Rajab 1448 », when the ministry keeps the protocol calendar on. */
export function useHijri() {
  const { lang } = useI18n();
  const s = useSettings();
  return (d: Date) => (s.modulesOff.includes('protocol') ? null : hijriLabel(d, lang, s.hijriAdjust));
}

export function HijriLine({ date }: { date: string }) {
  const { t } = useI18n();
  return (
    <p className="hijri" title={t('webHijri')}>
      <MoonStarsIcon size={16} aria-hidden /> {date}
    </p>
  );
}

export const usePageTitle = (title: string) =>
  useEffect(() => {
    document.title = `${title} · Smart Secretariat`;
  }, [title]);

export function PageHeader({
  title,
  subtitle,
  back,
  home,
  extra,
  action,
}: {
  title: string;
  subtitle?: string;
  back?: boolean;
  /** The first page: the browser tab says « Accueil ». */
  home?: boolean;
  /** One more tool, at the end. */
  extra?: ReactNode;
  /** The page's main act: a round button on a phone, a line below it elsewhere. */
  action?: { icon: Icon; label: string; onClick: () => void; quiet?: boolean };
}): ReactNode {
  const { t } = useI18n();
  // A phone lying down has no line to spare either.
  const phone = useMedia('(max-width: 599px), (max-height: 560px) and (max-width: 1023px)');
  const go = useNavigate();
  usePageTitle(home ? t('navHome') : title);
  const { pathname } = useLocation();
  const pages = useNavPages();
  return (
    <>
      <header className="head">
        {(back ?? (!home && pages[0]?.path !== pathname)) && (
          <RoundButton
            icon={CaretLeftIcon}
            flip
            label={t('back')}
            onClick={() => void ((history.state as { idx?: number } | null)?.idx ? go(-1) : go('/'))}
          />
        )}
        <div className="head-text">
          <h1>{title}</h1>
          {subtitle && <p>{subtitle}</p>}
        </div>
        <div className="tools">
          <div className="capsule">
            <LookButton />
            <Bell />
          </div>
          {extra}
          {phone && action && <RoundButton solid icon={action.icon} label={action.label} onClick={action.onClick} />}
        </div>
      </header>
      {!phone && action && (
        <div className="toolbar">
          <Button kind={action.quiet ? 'outline' : 'primary'} icon={action.icon} onClick={action.onClick}>
            {action.label}
          </Button>
        </div>
      )}
    </>
  );
}
