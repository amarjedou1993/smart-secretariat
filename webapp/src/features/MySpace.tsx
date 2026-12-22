import type { Icon } from "../ui/glyph";
import {
  ArrowRightIcon,
  BuildingsIcon,
  CameraIcon,
  HandWavingIcon,
  HourglassMediumIcon,
  MegaphoneSimpleIcon,
  UsersFourIcon,
  SignatureIcon,
  ClipboardTextIcon,
} from "../ui/icons";
import { useRef, useState } from "react";
import { useNow } from "../app/clock";
import {
  useMe,
  useModules,
  useMyAudiences,
  useMyFolders,
  useMyInstructions,
  useMyMeetings,
  useMyPhoto,
  useMySummons,
  usePresence,
} from "../app/data";
import { useSession, useUser } from "../app/session";
import { useOfficeName } from "../app/words";
import {
  type AudienceRequest,
  endOf,
  type Instruction,
  isInstructionOpen,
  type Meeting,
  type Person,
  type Presence,
  type SignFolder,
} from "../data/models";
import { onlyMySpace } from "../data/roles";
import { useI18n } from "../i18n";
import { portraitOf } from "../lib/image";
import { useMedia } from "../lib/media";
import {
  Dialog,
  Empty,
  Loaded,
  Pill,
  Portrait,
  presenceKey,
  Segmented,
  Tile,
  type Tone,
  useAct,
  BoxTitle,
} from "../ui/kit";
import { More, Group } from "../ui/Split";
import { PageHeader } from "../ui/tools";
import { greeting } from "./home";
import { InstructionCard, InstructionDetail } from "./instructions";
import { MeetingCard, MeetingDetail } from "./meetings/meeting";
import { MyRequest, RequestForm } from "./requests";
import { SummonStatusPill } from "./summons";
import { UserMenu } from "./UserMenu";

type Tab = "me" | "requests" | "follow";

/** A director's, an adviser's whole app; the SG's page besides the office. */
export function MySpace() {
  const { t } = useI18n();
  const user = useUser();
  const on = useModules();
  const now = useNow();
  const me = useMe();
  const wide = useMedia("(min-width: 1100px)");
  const requests = useMyAudiences();
  const instructions = useMyInstructions();
  const meetings = useMyMeetings();
  const folders = (useMyFolders().data ?? []).filter(
    (f) => f.status !== "handedBack",
  );
  const [chosen, setTab] = useState<Tab | null>(null);
  const [asking, setAsking] = useState<AudienceRequest["kind"] | null>(null);

  const tasks = (instructions.data ?? []).filter(
    (i) => i.status !== "validated" && i.status !== "cancelled",
  );
  const fresh = tasks.some((i) => i.status === "sent");
  const todo = tasks.filter(isInstructionOpen).length;
  const tab = chosen ?? (fresh ? "follow" : "me");

  const ask = on("audiences") && me && (
    <div className="ask">
      <Ask
        primary
        icon={HandWavingIcon}
        title={t("requestAudience")}
        body={t("webRequestAudienceBody")}
        onClick={() => setAsking("audience")}
      />
      {on("meetings") && (
        <Ask
          icon={UsersFourIcon}
          title={t("requestMeeting")}
          body={t("webRequestMeetingBody")}
          onClick={() => setAsking("meeting")}
        />
      )}
    </div>
  );
  const myMeetings = on("meetings") && (
    <Group
      icon={UsersFourIcon}
      tone="people"
      label={t("myMeetings")}
      count={
        (meetings.data ?? []).filter((m) => endOf(m) > now && !m.cancelled)
          .length
      }
    >
      <Loaded live={meetings}>
        {(all) => <Meetings all={all.filter((m) => endOf(m) > now)} />}
      </Loaded>
    </Group>
  );
  const myTasks = on("instructions") && (
    <Group
      icon={ClipboardTextIcon}
      tone="instructions"
      label={t("myInstructions")}
      count={todo}
    >
      <Loaded live={instructions}>
        {(all) => (
          <Tasks
            all={[
              ...tasks,
              ...all.filter((i) => i.status === "validated").slice(0, 3),
            ]}
          />
        )}
      </Loaded>
    </Group>
  );
  const myRequests = on("audiences") && (
    <Group
      icon={HandWavingIcon}
      tone="people"
      label={t("myRequests")}
      count={requests.data?.length ?? 0}
    >
      <Loaded live={requests}>
        {(all) => <Requests all={all} now={now} />}
      </Loaded>
    </Group>
  );
  const folderBox = folders.length > 0 && <Folders all={folders} />;

  const tabs: { value: Tab; label: string }[] = [
    { value: "me", label: t("mySpaceTabMe") },
    ...(on("audiences")
      ? [{ value: "requests" as const, label: t("mySpaceTabRequests") }]
      : []),
    {
      value: "follow",
      label: todo
        ? `${t("mySpaceTabFollow")} · ${todo}`
        : t("mySpaceTabFollow"),
    },
  ];
  return (
    <>
      <PageHeader
        home={onlyMySpace(user.role)}
        title={t("navMySpace")}
        subtitle={t("mySpaceSubtitle")}
        extra={onlyMySpace(user.role) && !wide ? <UserMenu /> : undefined}
      />
      {wide ? (
        <div className="space">
          <div className="stack">
            <Profile me={me} />
            <Calls />
            {folderBox}
          </div>
          <div className="stack">
            {ask}
            {myMeetings}
            {myTasks}
            {myRequests}
          </div>
        </div>
      ) : (
        <div className="stack">
          <Segmented
            wide
            label={t("navMySpace")}
            value={tab}
            onChange={setTab}
            options={tabs}
          />
          {tab === "me" && (
            <>
              <Profile me={me} />
              <Calls />
              {myMeetings}
            </>
          )}
          {tab === "requests" && (
            <>
              {ask}
              {myRequests}
            </>
          )}
          {tab === "follow" && (
            <>
              {myTasks}
              {folderBox}
            </>
          )}
        </div>
      )}
      {asking && me && (
        <RequestForm me={me} kind={asking} onClose={() => setAsking(null)} />
      )}
    </>
  );
}

const statuses: Presence[] = ["office", "meeting", "away"];
const presenceTone: Record<Presence, Tone> = {
  office: "ok",
  meeting: "accent",
  away: "urgent",
};

function Profile({ me }: { me?: Person }) {
  const i18n = useI18n();
  const { t, pick } = i18n;
  const { api } = useSession();
  const user = useUser();
  const now = useNow();
  const act = useAct();
  const pending = useMyPhoto();
  const presence = usePresence()[user.personId];
  const input = useRef<HTMLInputElement>(null);
  const [bad, setBad] = useState(false);
  const name = me?.fullName ?? user.displayName;
  const send = async (file?: File) => {
    if (!file || !me) return;
    const photo = await portraitOf(file);
    setBad(!photo);
    if (photo) void act(() => api.submitPhoto(me, photo), t("photoSent"));
  };
  return (
    <section className="box my-card">
      <div className="who-am-i">
        <button
          type="button"
          disabled={!me}
          aria-label={t("changePhoto")}
          title={t("changePhoto")}
          onClick={() => input.current?.click()}
        >
          <Portrait
            person={me && { ...me, photoUrl: pending?.photo ?? me.photoUrl }}
            name={name}
          />
          <i>
            <CameraIcon size={14} aria-hidden />
          </i>
        </button>
        <input
          ref={input}
          type="file"
          hidden
          accept="image/*"
          onChange={(e) => {
            void send(e.target.files?.[0]);
            e.target.value = "";
          }}
        />
        <div>
          <p className="muted">{greeting(i18n, now)}</p>
          <h2 dir="auto">{name}</h2>
          {me && <p className="role">{pick(me.titleFr, me.titleAr)}</p>}
        </div>
      </div>
      {bad && (
        <p className="err" role="alert" style={{ padding: "0 12px 12px" }}>
          {t("photoError")}
        </p>
      )}
      {pending && (
        <p
          className="note tone-accent"
          style={{ marginBlockEnd: 10, alignItems: "center" }}
        >
          <HourglassMediumIcon size={18} aria-hidden />
          <span style={{ flex: 1 }}>{t("photoPending")}</span>
          <button
            type="button"
            className="link"
            onClick={() => void act(() => api.withdrawPhoto(pending.personId))}
          >
            {t("withdraw")}
          </button>
        </p>
      )}
      <div className="inner my-status">
        <h3 id="my-status">{t("myStatus")}</h3>
        <div role="group" aria-labelledby="my-status">
          {statuses.map((p) => (
            <button
              key={p}
              type="button"
              aria-pressed={presence === p}
              className={`tone-${presenceTone[p]}`}
              onClick={() => void act(() => api.setPresence(p))}
            >
              <i aria-hidden />
              {t(presenceKey(p))}
            </button>
          ))}
        </div>
      </div>
    </section>
  );
}

function Calls() {
  const { t, hm } = useI18n();
  const officeName = useOfficeName();
  const calls = useMySummons();
  return (
    <section className="part">
      <div className="box-head">
        <BoxTitle icon={MegaphoneSimpleIcon} tone="progress">
          {t("myCalls")}
        </BoxTitle>
      </div>
      <div className="box">
        {calls.length ? (
          <ul className="inner rows">
            {calls.slice(0, 4).map((s) => (
              <li key={s.id} className="received">
                <time>{hm(s.createdAt)}</time>
                <b className="clip" style={{ flex: 1 }}>
                  {officeName(s.fromName)}
                </b>
                <SummonStatusPill summon={s} />
              </li>
            ))}
          </ul>
        ) : (
          <Empty icon={MegaphoneSimpleIcon}>{t("noCallsToday")}</Empty>
        )}
      </div>
    </section>
  );
}

function Ask({
  icon,
  title,
  body,
  primary,
  onClick,
}: {
  icon: Icon;
  title: string;
  body: string;
  primary?: boolean;
  onClick: () => void;
}) {
  return (
    <button
      type="button"
      className={`box ask-card ${primary ? "ink" : ""}`}
      onClick={onClick}
    >
      <Tile icon={icon} tone={primary ? "accent" : "info"} big />
      <span>
        <b>{title}</b>
        <small>{body}</small>
      </span>
      <ArrowRightIcon size={20} className="flip" aria-hidden />
    </button>
  );
}

function Meetings({ all }: { all: Meeting[] }) {
  const { t } = useI18n();
  const [opened, open] = useState<string | null>(null);
  const current = all.find((m) => m.id === opened);
  if (!all.length)
    return <Nothing icon={UsersFourIcon}>{t("webNoMyMeetings")}</Nothing>;
  return (
    <>
      <More
        items={all}
        size={4}
        row={(m) => (
          <MeetingCard key={m.id} mine meeting={m} onOpen={() => open(m.id)} />
        )}
      />
      {current && (
        <Dialog title={t("webMeeting")} onClose={() => open(null)}>
          <MeetingDetail meeting={current} />
        </Dialog>
      )}
    </>
  );
}

function Tasks({ all }: { all: Instruction[] }) {
  const { t } = useI18n();
  const [opened, open] = useState<string | null>(null);
  const current = all.find((i) => i.id === opened);
  if (!all.length)
    return (
      <Nothing icon={MegaphoneSimpleIcon}>{t("noOpenInstructions")}</Nothing>
    );
  return (
    <>
      <More
        items={all}
        size={5}
        row={(i) => (
          <InstructionCard
            key={i.id}
            mine
            instruction={i}
            onOpen={() => open(i.id)}
          />
        )}
      />
      {current && (
        <Dialog title={t("instructionTitle")} onClose={() => open(null)}>
          <InstructionDetail mine instruction={current} />
        </Dialog>
      )}
    </>
  );
}

function Requests({ all, now }: { all: AudienceRequest[]; now: Date }) {
  const { t } = useI18n();
  if (!all.length)
    return <Nothing icon={HandWavingIcon}>{t("noRequests")}</Nothing>;
  const open = (r: AudienceRequest) =>
    r.status === "pending" ||
    r.status === "proposed" ||
    (r.status === "accepted" && !!r.scheduledStart && r.scheduledStart > now);
  const ordered = [...all.filter(open), ...all.filter((r) => !open(r))];
  return (
    <More
      items={ordered}
      size={5}
      row={(r) => <MyRequest key={r.id} request={r} />}
    />
  );
}

const Nothing = ({ icon, children }: { icon: Icon; children: string }) => (
  <Empty icon={icon}>{children}</Empty>
);

const folderState: Record<SignFolder["status"], [string, Tone]> = {
  waiting: ["folderStatusWaiting", "muted"],
  signed: ["folderStatusSigned", "ok"],
  returned: ["folderStatusReturned", "accent"],
  handedBack: ["folderStatusHandedBack", "muted"],
};
/** The folders my directorate sent for signature: ready to collect first. */
function Folders({ all }: { all: SignFolder[] }) {
  const { t } = useI18n();
  const ready = (f: SignFolder) => +(f.status !== "waiting");
  const rows = [...all].sort(
    (a, b) =>
      ready(b) - ready(a) || a.receivedAt.getTime() - b.receivedAt.getTime(),
  );
  return (
    <section className="part">
      <div className="box-head">
        <BoxTitle icon={SignatureIcon} tone="folders">
          {t("myFoldersTitle")}
        </BoxTitle>
        <span className="count">{all.length}</span>
      </div>
      <div className="box">
        <ul className="inner rows">
          {rows.map((f) => {
            const [word, tone] = folderState[f.status];
            return (
              <li key={f.id} className="my-folder">
                <BuildingsIcon size={18} className="muted" aria-hidden />
                <div>
                  <b dir="auto">{f.subject}</b>
                  {f.remark && <small dir="auto">{f.remark}</small>}
                  <Pill tone={tone}>
                    {t(word, {
                      head: t(f.hostId === "sg" ? "headSg" : "headMinister"),
                    })}
                  </Pill>
                </div>
              </li>
            );
          })}
        </ul>
      </div>
    </section>
  );
}
