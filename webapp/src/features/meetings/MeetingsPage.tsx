import { CalendarPlusIcon, UsersThreeIcon, BroadcastIcon, ClockIcon } from '@phosphor-icons/react';
import { useState } from 'react';
import { useNow } from '../../app/clock';
import { useMeetings } from '../../app/data';
import { endOf, isMeetingLive, type Meeting } from '../../data/models';
import { useI18n } from '../../i18n';
import { Button, Empty, Loaded } from '../../ui/kit';
import { Split } from '../../ui/Split';
import { PageHeader } from '../../ui/tools';
import { MeetingCard, MeetingDetail } from './meeting';
import { MeetingEditor } from './MeetingEditor';

export function MeetingsPage() {
  const { t } = useI18n();
  const now = useNow();
  const live = useMeetings();
  const [adding, setAdding] = useState(false);
  const past = (m: Meeting) => m.cancelled || endOf(m) <= now;
  const empty = <Empty icon={UsersThreeIcon}>{t('noMeetings')}</Empty>;
  return (
    <>
      <PageHeader back title={t('navMeetings')} subtitle={t('meetingsSubtitle')} />
      <div className="toolbar">
        <Button icon={CalendarPlusIcon} onClick={() => setAdding(true)}>
          {t('newMeeting')}
        </Button>
      </div>
      <Loaded live={live}>
        {(all) => (
          <Split
            sections={[
              { label: t('liveNow'), icon: BroadcastIcon, tone: 'agenda', items: all.filter((m) => isMeetingLive(m, now)) },
              { label: t('upcomingMeetings'), icon: UsersThreeIcon, tone: 'people', items: all.filter((m) => !past(m) && m.start > now), empty },
              { label: t('pastMeetings'), icon: ClockIcon, tone: 'muted', items: all.filter(past).reverse() },
            ]}
            title={t('webMeeting')}
            card={(m, on, open) => <MeetingCard key={m.id} meeting={m} on={on} onOpen={open} />}
            detail={(m) => <MeetingDetail meeting={m} />}
          />
        )}
      </Loaded>
      {adding && <MeetingEditor onClose={() => setAdding(false)} />}
    </>
  );
}
