import type { Icon } from "../../ui/glyph";
import {
  ArrowCounterClockwiseIcon,
  ArrowUUpLeftIcon,
  CalendarBlankIcon,
  CheckIcon,
  FileTextIcon,
  HandArrowUpIcon,
  HourglassIcon,
  LightningIcon,
  PencilSimpleIcon,
  SealCheckIcon,
  SignatureIcon,
  TrayIcon,
} from "../../ui/icons";
import { useState } from "react";
import { useNow } from "../../app/clock";
import { useSession, useUser } from "../../app/session";
import { useHead } from "../../app/words";
import {
  type FolderPriority,
  isFolderLate,
  isFolderWanted,
  type SignFolder,
} from "../../data/models";
import { isPrincipal } from "../../data/roles";
import { useI18n } from "../../i18n";
import { sameDay } from "../../lib/time";
import { Button, Fact, Pill, type Tone, useAct, FactBox } from "../../ui/kit";
import { NoteDialog } from "../../ui/NoteDialog";
import { photoUrl } from "../../ui/photos";
import { FolderEditor } from "./FolderEditor";

export const priorityKey: Record<FolderPriority, string> = {
  veryUrgent: "folderPriorityVeryUrgent",
  urgent: "folderPriorityUrgent",
  normal: "folderPriorityNormal",
};
export const priorityTone: Record<FolderPriority, Tone> = {
  veryUrgent: "urgent",
  urgent: "accent",
  normal: "muted",
};

/** Marks the paper folder signed, or approved by the SG for the Minister. */
export function useDecideFolder() {
  const { t } = useI18n();
  const { api, office } = useSession();
  const act = useAct();
  const visa = office === "sg";
  return {
    label: t(visa ? "folderVisa" : "folderSign"),
    icon: visa ? SealCheckIcon : SignatureIcon,
    run: (f: SignFolder) =>
      visa
        ? act(() => api.visaFolder(f), t("folderForwarded"))
        : act(
            () => api.signFolder(f),
            t("folderStatusSigned"),
            () => api.reopenFolder(f),
          ),
  };
}

export function SheetThumb({
  folder,
  large,
}: {
  folder: SignFolder;
  large?: boolean;
}) {
  const { t } = useI18n();
  const url = photoUrl(folder.photo);
  const cls = `sheet-thumb ${large ? "large" : ""}`;
  return url ? (
    <img
      className={cls}
      src={url}
      alt={large ? t("folderPhoto") : ""}
      loading="lazy"
    />
  ) : (
    <span className={cls} aria-hidden>
      <FileTextIcon size={large ? 34 : 22} />
    </span>
  );
}

export function FolderPriorityPill({ folder }: { folder: SignFolder }) {
  const { t } = useI18n();
  return (
    <Pill
      tone={priorityTone[folder.priority]}
      icon={folder.priority === "normal" ? undefined : LightningIcon}
      filled={folder.priority === "veryUrgent"}
    >
      {t(priorityKey[folder.priority])}
    </Pill>
  );
}

/** [due]: only when it is awaited; the path says the rest. */
export function FolderFacts({
  folder: f,
  due,
}: {
  folder: SignFolder;
  due?: boolean;
}) {
  const { t, waited, shortDay, hm } = useI18n();
  const now = useNow();
  const head = useHead();
  const late = isFolderLate(f, now);
  return (
    <p className="facts">
      {f.status === "waiting" && !due && !f.dueAt && (
        <Fact icon={HourglassIcon}>
          {t("folderWaitingSince", { time: waited(f.receivedAt, now) })}
        </Fact>
      )}
      {f.status !== "waiting" && (
        <Fact
          icon={f.status === "returned" ? ArrowUUpLeftIcon : CheckIcon}
          tone={f.status === "returned" ? "accent" : "ok"}
        >
          {t(
            {
              signed: "folderStatusSigned",
              returned: "folderStatusReturned",
              handedBack: "folderStatusHandedBack",
            }[f.status],
          )}
        </Fact>
      )}
      {f.visaAt && !due && (
        <Fact icon={SealCheckIcon} tone="ok">
          {t("folderVisaed")}
        </Fact>
      )}
      {isFolderWanted(f) && (
        <Fact icon={HandArrowUpIcon} tone="accent">
          {t("folderWanted", { head })}
        </Fact>
      )}
      {f.status === "waiting" && f.dueAt && (
        <Fact icon={CalendarBlankIcon} tone={late ? "urgent" : undefined}>
          {late
            ? t("folderOverdue")
            : sameDay(f.dueAt, now)
              ? t("folderDueToday", { time: hm(f.dueAt) })
              : t("folderDueOn", { date: shortDay(f.dueAt) })}
        </Fact>
      )}
    </p>
  );
}

/** Everything about one folder, and what this person may do with it. */
export function FolderDetail({
  folder: f,
  onDone,
}: {
  folder: SignFolder;
  onDone?: () => void;
}) {
  const { t, pick, dayTime } = useI18n();
  const { api, office } = useSession();
  const user = useUser();
  const head = useHead();
  const act = useAct();
  const decide = useDecideFolder();
  const [asking, setAsking] = useState<"return" | "edit" | null>(null);
  const chief = isPrincipal(user.role);
  // The SG still sees what went on to the Minister, without deciding again.
  const here = f.hostId === office;
  const run = async (work: () => Promise<unknown>) => {
    if ((await work()) !== false) onDone?.();
  };
  const path: [Icon, string, Date | null | undefined][] = [
    [TrayIcon, t("folderEvReceived", { name: f.receivedBy }), f.receivedAt],
    [SealCheckIcon, t("folderEvVisaed", { name: f.visaBy ?? "" }), f.visaAt],
    [HandArrowUpIcon, t("folderEvWanted", { head }), f.wantedAt],
    [CheckIcon, t("folderEvBrought", { head }), f.broughtAt],
    [
      f.status === "returned" ? ArrowUUpLeftIcon : SignatureIcon,
      t(f.status === "returned" ? "folderEvReturned" : "folderEvSigned"),
      f.decidedAt,
    ],
    [CheckIcon, t("folderEvHandedBack"), f.handedBackAt],
  ];
  return (
    <div>
      <div style={{ display: "flex", gap: 16 }}>
        <SheetThumb folder={f} large />
        <div style={{ minWidth: 0 }}>
          <FolderPriorityPill folder={f} />
          <h3 dir="auto" className="detail-title">
            {f.subject}
          </h3>
          <p className="muted">{pick(f.fromNameFr, f.fromNameAr)}</p>
          <FolderFacts folder={f} due />
        </div>
      </div>
      <FactBox
        facts={[
          [t("folderNoteFrom"), f.note],
          [t("folderRemark", { head }), f.remark],
        ]}
      />
      <FactBox title={t("folderHistory")}>
        <ol className="path">
          {path
            .filter(([, , at]) => at)
            .sort((a, b) => a[2]!.getTime() - b[2]!.getTime())
            .map(([I, text, at]) => (
              <li key={text}>
                <I size={18} aria-hidden />
                <span>{text}</span>
                <time dateTime={at!.toISOString()}>{dayTime(at!)}</time>
              </li>
            ))}
        </ol>
      </FactBox>
      {here && (
        <div className="detail-acts">
          {f.status === "waiting" && (
            <>
              <Button
                icon={decide.icon}
                wide
                onClick={() => void run(() => decide.run(f))}
              >
                {decide.label}
              </Button>
              {chief && !isFolderWanted(f) && (
                <Button
                  kind="outline"
                  icon={HandArrowUpIcon}
                  wide
                  onClick={() =>
                    void act(() => api.wantFolder(f), t("folderWantedSent"))
                  }
                >
                  {t("folderWant")}
                </Button>
              )}
              {!chief && isFolderWanted(f) && (
                <Button
                  kind="outline"
                  icon={CheckIcon}
                  wide
                  onClick={() => void act(() => api.folderBrought(f))}
                >
                  {t("folderEvBrought", { head })}
                </Button>
              )}
              <Button
                kind="ghost"
                icon={ArrowUUpLeftIcon}
                flip
                wide
                onClick={() => setAsking("return")}
              >
                {t("folderReturn")}
              </Button>
              {!chief && (
                <Button
                  kind="ghost"
                  icon={PencilSimpleIcon}
                  wide
                  onClick={() => setAsking("edit")}
                >
                  {t("edit")}
                </Button>
              )}
            </>
          )}
          {(f.status === "signed" || f.status === "returned") && (
            <>
              {!chief && (
                <Button
                  icon={CheckIcon}
                  wide
                  onClick={() =>
                    void run(() =>
                      act(() => api.handBackFolder(f), t("folderEvHandedBack")),
                    )
                  }
                >
                  {t("folderHandBack")}
                </Button>
              )}
              <Button
                kind="ghost"
                icon={ArrowCounterClockwiseIcon}
                wide
                onClick={() => void run(() => act(() => api.reopenFolder(f)))}
              >
                {t("folderReopen")}
              </Button>
            </>
          )}
        </div>
      )}
      {asking === "return" && (
        <NoteDialog
          title={t("folderReturnTitle")}
          label={t("folderRemarkLabel")}
          hint={t("folderRemarkHint")}
          action={t("folderReturn")}
          icon={ArrowUUpLeftIcon}
          done={t("folderStatusReturned")}
          onSend={(note) => api.returnFolder(f, note)}
          onClose={() => setAsking(null)}
        />
      )}
      {asking === "edit" && (
        <FolderEditor existing={f} onClose={() => setAsking(null)} />
      )}
    </div>
  );
}
