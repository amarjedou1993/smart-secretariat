import type { Icon } from "../ui/glyph";
import {
  ArrowBendUpRightIcon,
  ArrowRightIcon,
  ClipboardTextIcon,
  HandWavingIcon,
  SealCheckIcon,
  SignatureIcon,
  UsersFourIcon,
} from "../ui/icons";
import { useState } from "react";
import { Link } from "react-router";
import { useNow } from "../app/clock";
import { useAudiences, useInstructions, useWaitingFolders } from "../app/data";
import { useSession } from "../app/session";
import {
  type AudienceRequest,
  type Instruction,
  isFolderLate,
  type SignFolder,
} from "../data/models";
import { useI18n } from "../i18n";
import { useMedia } from "../lib/media";
import { Button, Dialog, Empty, Tile, type Tone, useAct } from "../ui/kit";
import { NoteDialog } from "../ui/NoteDialog";
import { PageHeader } from "../ui/tools";
import { RequestDetail } from "./audience";
import { FolderDetail, priorityTone, useDecideFolder } from "./folders/folder";
import { instructionName } from "../app/words";
import { InstructionVoice } from "./voice";

type Subject =
  | { folder: SignFolder }
  | { request: AudienceRequest }
  | { instruction: Instruction };

interface Item {
  id: string;
  /** Lower comes first. */
  rank: number;
  icon: Icon;
  tone: Tone;
  kind: string;
  title: string;
  meta: string;
  action: string;
  /** Without one, the button opens the detail. */
  run?: () => void;
  /** Where the secretariat finds it, once handed over. */
  link: string;
  subject: Subject;
}

/** What waits for the head of the office, the most pressing first. */
export function useDecideItems(): Item[] {
  const i18n = useI18n();
  const { t, pick, waited } = i18n;
  const { api } = useSession();
  const now = useNow();
  const act = useAct();
  const decide = useDecideFolder();
  const folders = useWaitingFolders();
  const requests = useAudiences().data ?? [];
  const instructions = useInstructions().data ?? [];
  return [
    ...folders.map((f): Item => {
      const late = isFolderLate(f, now);
      return {
        id: `f-${f.id}`,
        rank: { veryUrgent: 0, urgent: late ? 1 : 3, normal: late ? 2 : 6 }[
          f.priority
        ],
        icon: SignatureIcon,
        tone: priorityTone[f.priority],
        kind: t("homeKindFolder"),
        title: f.subject,
        meta: `${pick(f.fromNameFr, f.fromNameAr)} · ${waited(f.receivedAt, now)}`,
        action: decide.label,
        run: () => void decide.run(f),
        link: `/folders?id=${f.id}`,
        subject: { folder: f },
      };
    }),
    ...requests
      .filter((r) => r.status === "pending")
      .map((r): Item => {
        const meeting = r.kind === "meeting";
        return {
          id: `a-${r.id}`,
          rank: r.urgent ? 1 : 4,
          icon: meeting ? UsersFourIcon : HandWavingIcon,
          tone: r.urgent ? "urgent" : "info",
          kind: t(meeting ? "homeKindMeetingRequest" : "homeKindAudience"),
          title: r.subject,
          meta: `${r.fromName} · ${waited(r.createdAt, now)}`,
          action: t("homeReply"),
          link: `/audiences?id=${r.id}`,
          subject: { request: r },
        };
      }),
    ...instructions
      .filter((i) => i.status === "done")
      .map(
        (i): Item => ({
          id: `i-${i.id}`,
          rank: 5,
          icon: ClipboardTextIcon,
          tone: "muted",
          kind: t("homeKindInstruction"),
          title: instructionName(i, i18n),
          meta: i.toName,
          action: t("validate"),
          run: () =>
            void act(() => api.validateInstruction(i), t("insValidated")),
          link: "/",
          subject: { instruction: i },
        }),
      ),
  ].sort((a, b) => a.rank - b.rank);
}

export function DecideList({ items }: { items: Item[] }) {
  const { t } = useI18n();
  const { api, office } = useSession();
  const phone = useMedia("(max-width: 599px)");
  const [opened, setOpened] = useState<string | null>(null);
  const [handing, setHanding] = useState<Item | null>(null);
  const [handed, setHanded] = useState<ReadonlySet<string>>(new Set());
  const current = items.find((i) => i.id === opened);
  const close = () => setOpened(null);
  if (!items.length)
    return <Empty icon={SealCheckIcon}>{t("homeDecideNone")}</Empty>;
  return (
    <>
      <ul className="inner rows">
        {items.map((it) => (
          <li key={it.id} className="decide">
            <Tile icon={it.icon} tone={it.tone} />
            <div className="decide-text">
              <p className={`kicker tone-${it.tone}`}>{it.kind}</p>
              <h3 dir="auto">
                <button type="button" onClick={() => setOpened(it.id)}>
                  {it.title}
                </button>
              </h3>
              <p className="meta">{it.meta}</p>
            </div>
            <div className="acts">
              <Button
                kind={phone ? "soft" : "outline"}
                onClick={it.run ?? (() => setOpened(it.id))}
              >
                {it.action}
              </Button>
              <button
                type="button"
                className="dots"
                aria-label={`${t("delegateToDesk")} · ${it.title}`}
                title={t("delegateToDesk")}
                disabled={handed.has(it.id)}
                onClick={() => setHanding(it)}
              >
                <ArrowBendUpRightIcon size={20} className="flip" aria-hidden />
              </button>
            </div>
          </li>
        ))}
      </ul>
      {current && (
        <Dialog title={current.kind} onClose={close}>
          {"folder" in current.subject && (
            <FolderDetail folder={current.subject.folder} onDone={close} />
          )}
          {"request" in current.subject && (
            <RequestDetail request={current.subject.request} onDone={close} />
          )}
          {"instruction" in current.subject && (
            <InstructionDetail
              instruction={current.subject.instruction}
              onValidate={current.run!}
            />
          )}
        </Dialog>
      )}
      {handing && (
        <NoteDialog
          title={t("delegateToDesk")}
          label={handing.title}
          hint={t("delegateNoteHint")}
          action={t("send")}
          icon={ArrowBendUpRightIcon}
          done={t("delegateDone")}
          onSend={async (note) => {
            await api.delegate(office, handing.title, handing.link, note);
            setHanded(new Set([...handed, handing.id]));
          }}
          onClose={() => setHanding(null)}
        />
      )}
    </>
  );
}

function InstructionDetail({
  instruction: i,
  onValidate,
}: {
  instruction: Instruction;
  onValidate: () => void;
}) {
  const i18n = useI18n();
  const { t } = i18n;
  return (
    <div>
      <h3 dir="auto" style={{ fontSize: "1.25rem" }}>
        {instructionName(i, i18n)}
      </h3>
      <p className="muted">{i.toName}</p>
      <InstructionVoice instruction={i} />
      {i.details && (
        <p className="sect" dir="auto">
          {i.details}
        </p>
      )}
      {i.progressNote && (
        <section className="sect">
          <h4 className="kicker">{t("noteFrom", { name: i.toName })}</h4>
          <p className="quote" dir="auto">
            {i.progressNote}
          </p>
        </section>
      )}
      <div className="detail-acts">
        <Button icon={SealCheckIcon} wide onClick={onValidate}>
          {t("validate")}
        </Button>
      </div>
    </div>
  );
}

export function DecidePage() {
  const { t } = useI18n();
  const items = useDecideItems();
  return (
    <>
      <PageHeader title={t("navDecide")} subtitle={t("decideSubtitle")} />
      <section className="box decide-page">
        <h2 className="sr">{t("homeDecide")}</h2>
        <DecideList items={items} />
      </section>
    </>
  );
}

export function DecideMore({ count }: { count: number }) {
  const { t } = useI18n();
  return (
    <Link className="more" to="/decide">
      {t("homeDecideMore", { count })}
      <ArrowRightIcon size={16} className="flip" aria-hidden />
    </Link>
  );
}
