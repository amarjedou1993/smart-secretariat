import { CalendarPlusIcon, UsersFourIcon, UsersThreeIcon, BroadcastIcon, ClockIcon } from '../../ui/icons';
import { useState } from 'react';
import { useNow } from '../../app/clock';
import { useMeetings } from '../../app/data';
import { endOf, isMeetingLive, type Meeting } from '../../data/models';
import { useI18n } from '../../i18n';
import { Empty, Loaded } from '../../ui/kit';
import { useKept } from '../../ui/Swipe';
import { Split } from '../../ui/Split';
import { PageHeader } from '../../ui/tools';
import { clearMeeting, MeetingCard, MeetingDetail } from './meeting';
import { MeetingEditor } from './MeetingEditor';

export function MeetingsPage() {
  const { t } = useI18n();
  const now = useNow();
  const kept = useKept();
  const live = useMeetings();
  const [adding, setAdding] = useState(false);
  const past = (m: Meeting) => m.cancelled || endOf(m) <= now;
  const empty = <Empty icon={UsersFourIcon}>{t('noMeetings')}</Empty>;
  return (
    <>
      <PageHeader
        title={t('navMeetings')}
        subtitle={t('meetingsSubtitle')}
        action={{
          icon: CalendarPlusIcon,
          label: t('newMeeting'),
          onClick: () => setAdding(true),
        }}
      />
      <Loaded live={live}>
        {(all) => (
          <Split
            sections={[
              {
                label: t('liveNow'),
                icon: BroadcastIcon,
                tone: 'agenda',
                items: all.filter((m) => isMeetingLive(m, now)),
              },
              {
                label: t('upcomingMeetings'),
                icon: UsersThreeIcon,
                tone: 'people',
                items: all.filter((m) => !past(m) && m.start > now),
                empty,
              },
              {
                label: t('pastMeetings'),
                icon: ClockIcon,
                tone: 'muted',
                items: kept(all.filter(past), clearMeeting).reverse(),
              },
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
