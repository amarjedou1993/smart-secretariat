import { CheckIcon, WarningIcon } from '@phosphor-icons/react';
import { useState } from 'react';
import { useNow } from '../../app/clock';
import { useAppointments, useModules, useSettings, useVisitorCategories } from '../../app/data';
import { useSession } from '../../app/session';
import { type Appointment, endOf } from '../../data/models';
import { useI18n } from '../../i18n';
import {
  addMinutes,
  dateValue,
  fromValues,
  nextSlot,
  prayerClash,
  repeatDates,
  timeValue,
} from '../../lib/time';
import { Button, categoryIcon, Chips, Dialog, Field, SwitchRow, useSubmit } from '../../ui/kit';
import { HolidayNote } from '../protocol';

const durations = [15, 30, 45, 60, 90];
type Every = 'none' | 'daily' | 'weekly';

export interface AppointmentPreset {
  visitorName: string;
  organisation: string;
  categoryId: string;
  subject: string;
}

export function AppointmentEditor({
  existing: a,
  preset,
  start: suggested,
  onClose,
}: {
  existing?: Appointment;
  preset?: AppointmentPreset;
  start?: Date;
  onClose: () => void;
}) {
  const { t, pick, duration, hm, range } = useI18n();
  const { api, office } = useSession();
  const settings = useSettings();
  const wall = useModules()('wall');
  const now = useNow();
  const { list } = useVisitorCategories();
  const initial = a?.start ?? suggested ?? nextSlot(now);
  const [name, setName] = useState(a?.visitorName ?? preset?.visitorName ?? '');
  const [organisation, setOrganisation] = useState(a?.organisation ?? preset?.organisation ?? '');
  const [categoryId, setCategory] = useState<string | null>(a?.categoryId ?? preset?.categoryId ?? null);
  const [subject, setSubject] = useState(a?.subject ?? preset?.subject ?? '');
  const [place, setPlace] = useState(a?.location ?? '');
  const [date, setDate] = useState(dateValue(initial));
  const [time, setTime] = useState(timeValue(initial));
  const [minutes, setMinutes] = useState(a?.minutes ?? 30);
  const [onWall, setOnWall] = useState(a?.onWall ?? false);
  const [every, setEvery] = useState<Every>('none');
  const [times, setTimes] = useState(4);
  const [tried, setTried] = useState(false);
  const { busy, submit } = useSubmit(onClose);

  const start = fromValues(date, time);
  const starts = start ? repeatDates(start, every, times) : [];
  const clash = starts.map((s) => prayerClash(s, minutes, settings)).find(Boolean);
  const day = useAppointments(start ?? now, 1).data ?? [];
  const other =
    start &&
    day.find(
      (o) => o.id !== a?.id && o.status === 'scheduled' && o.start < addMinutes(start, minutes) && endOf(o) > start,
    );
  const whenError = !start
    ? t('webErrTime')
    : clash
      ? t('errPrayerClash', { start: hm(clash.start), end: hm(clash.end) })
      : undefined;

  const save = () => {
    setTried(true);
    if (!name.trim() || !categoryId || !start || whenError) return;
    const draft = {
      hostId: a?.hostId ?? office,
      visitorName: name,
      organisation,
      categoryId,
      subject,
      location: place,
      start,
      minutes,
      onWall,
    };
    void submit(
      () => (a ? api.editAppointment(a, draft) : api.createAppointments(draft, starts)),
      starts.length > 1 ? t('repeatCreated', { n: starts.length }) : t('saved'),
    );
  };

  return (
    <Dialog
      title={t(a ? 'editAppointment' : preset ? 'giveAppointment' : 'newAppointment')}
      onClose={onClose}
      foot={
        <>
          <Button kind="ghost" onClick={onClose}>
            {t('cancel')}
          </Button>
          <Button icon={CheckIcon} busy={busy} onClick={save}>
            {t('save')}
          </Button>
        </>
      }
    >
      <div className="form">
        <Field
          label={t('visitorNameLabel')}
          maxLength={120}
          autoComplete="off"
          value={name}
          onChange={setName}
          error={tried && !name.trim() ? t('errVisitorName') : undefined}
        />
        <div className="two">
          <Field label={t('dateLabel')} type="date" value={date} onChange={setDate} />
          <Field label={t('timeLabel')} type="time" step={300} value={time} onChange={setTime} />
        </div>
        <Chips
          label={t('durationLabel')}
          value={minutes}
          onChange={setMinutes}
          options={[...new Set([...durations, minutes])]
            .sort((x, y) => x - y)
            .map((m) => ({ value: m, label: duration(m) }))}
        />
        {whenError && (tried || clash) && (
          <p className="note tone-urgent" role="alert">
            <WarningIcon size={18} weight="bold" aria-hidden />
            {whenError}
          </p>
        )}
        <HolidayNote start={start} />
        {other && !whenError && (
          <p className="note tone-accent" role="status">
            <WarningIcon size={18} weight="bold" aria-hidden />
            {t('agendaConflict', { name: other.visitorName, time: range(other.start, endOf(other)) })}
          </p>
        )}
        <Chips
          label={t('visitorCategoryLabel')}
          value={categoryId}
          onChange={setCategory}
          error={tried && !categoryId ? t('chooseCategory') : undefined}
          options={list.map((c) => ({ value: c.id, label: pick(c.nameFr, c.nameAr), icon: categoryIcon(c) }))}
        />
        <Field
          label={t('organisationLabel')}
          maxLength={120}
          autoComplete="off"
          value={organisation}
          onChange={setOrganisation}
        />
        <Field label={t('subjectLabel')} maxLength={200} autoComplete="off" value={subject} onChange={setSubject} />
        <Field label={t('locationLabel')} maxLength={120} autoComplete="off" value={place} onChange={setPlace} />
        {!a && (
          <Chips
            label={t('repeatLabel')}
            value={every}
            onChange={setEvery}
            options={[
              { value: 'none', label: t('repeatNone') },
              { value: 'daily', label: t('repeatDaily') },
              { value: 'weekly', label: t('repeatWeekly') },
            ]}
          />
        )}
        {every !== 'none' && (
          <Chips
            hideLabel
            label={t('repeatLabel')}
            value={times}
            onChange={setTimes}
            options={[2, 4, 8, 12].map((n) => ({ value: n, label: t('repeatTimes', { n }) }))}
          />
        )}
        {wall && <SwitchRow label={t('wallShow')} hint={t('wallShowHint')} on={onWall} onChange={setOnWall} />}
      </div>
    </Dialog>
  );
}
