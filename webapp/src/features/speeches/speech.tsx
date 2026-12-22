import {
  ArrowSquareOutIcon,
  BookOpenTextIcon,
  DownloadSimpleIcon,
  FileArrowUpIcon,
  FileDashedIcon,
  FilePdfIcon,
  TrashIcon,
  UploadSimpleIcon,
  WarningIcon,
} from "../../ui/icons";
import { useEffect, useRef, useState } from "react";
import { useRights, useVersions } from "../../app/entrusted";
import { useSession, useUser } from "../../app/session";
import { isPdf } from "../../data/clientSpeeches";
import type { SharedEvent, Speech } from "../../data/models";
import { isDesk } from "../../data/roles";
import { type I18n, useI18n } from "../../i18n";
import { Button, Dialog, Empty, Pill, Tile, useSubmit } from "../../ui/kit";
import { UrgencyChoice, UrgentPill } from "../events";

const fileSize = ({ t }: I18n, bytes: number) => {
  const mb = bytes / 1024 / 1024;
  return mb < 1
    ? t("kilobytes", { n: Math.ceil(bytes / 1024) })
    : t("megabytes", { n: String(Math.round(mb * 10) / 10) });
};
const nameOf = (s: Speech) => s.name.replace(/\.pdf$/i, "");

/** « Prêt », « Discours attendu ». */
export function SpeechPill({ speech }: { speech?: Speech }) {
  const { t } = useI18n();
  return speech ? (
    <Pill tone="ok" icon={FilePdfIcon}>
      {t("speechReady")} · v{speech.number}
    </Pill>
  ) : (
    <Pill tone="accent" icon={FileDashedIcon}>
      {t("speechWanted")}
    </Pill>
  );
}

/** The PDF inside the app: to read, print or keep. */
export function SpeechReader({
  speech: s,
  onClose,
}: {
  speech: Speech;
  onClose: () => void;
}) {
  const { t } = useI18n();
  const { api } = useSession();
  const [url, setUrl] = useState<string | null>(null);
  const [failed, setFailed] = useState(false);
  useEffect(() => {
    let made = "";
    let gone = false;
    api.readFile(s.file).then(
      (blob) => {
        if (gone) return;
        made = URL.createObjectURL(blob);
        setUrl(made);
      },
      (e: unknown) => {
        console.warn("speech", e);
        if (!gone) setFailed(true);
      },
    );
    return () => {
      gone = true;
      if (made) URL.revokeObjectURL(made);
    };
  }, [api, s.file]);
  return (
    <Dialog
      wide
      title={nameOf(s)}
      onClose={onClose}
      foot={
        url && (
          <>
            <a className="btn ghost" href={url} download={s.name}>
              <DownloadSimpleIcon size={18} aria-hidden />
              {t("webDownload")}
            </a>
            <a
              className="btn primary"
              href={url}
              target="_blank"
              rel="noreferrer"
            >
              <ArrowSquareOutIcon size={18} className="flip" aria-hidden />
              {t("webOpenApart")}
            </a>
          </>
        )
      }
    >
      <div className="pdf inner">
        {failed ? (
          <Empty icon={WarningIcon}>{t("speechOpenFailed")}</Empty>
        ) : !url ? (
          <p className="empty" role="status">
            {t("webLoading")}
          </p>
        ) : navigator.pdfViewerEnabled ? (
          <iframe src={url} title={s.name} />
        ) : (
          <Empty icon={FilePdfIcon}>{t("webNoPdfHere")}</Empty>
        )}
      </div>
    </Dialog>
  );
}

/**
 * The speech of an event, inside its details: the current version to read,
 * the earlier ones, and « Déposer » for those who may. Nothing at all for the
 * people who have no part in it.
 */
export function SpeechBox({ event: e }: { event: SharedEvent }) {
  const { t } = useI18n();
  const rights = useRights();
  const versions = useVersions(e);
  const [reading, setReading] = useState<Speech | null>(null);
  const [sending, setSending] = useState(false);
  if (!rights.reads.includes(e.hostId) || (!versions.length && !e.speechWanted))
    return null;
  const sends =
    rights.sends.includes(e.hostId) && (e.kind !== "visit" || e.speechWanted);
  const [current, ...earlier] = versions;
  return (
    <section className="facts-box speech-box" aria-label={t("moduleSpeeches")}>
      <p className="chips">
        <SpeechPill speech={current} />
        {current?.urgent && <UrgentPill />}
      </p>
      {current ? (
        <>
          <ul>
            <Version speech={current} current onRead={setReading} />
            {earlier.map((s) => (
              <Version key={s.id} speech={s} onRead={setReading} />
            ))}
          </ul>
          <Button
            wide
            icon={BookOpenTextIcon}
            onClick={() => setReading(current)}
          >
            {t("speechRead")}
          </Button>
        </>
      ) : (
        rights.adds.includes(e.hostId) && (
          <p className="muted small">{t("speechWantedHint")}</p>
        )
      )}
      {sends && (
        <Button
          wide
          kind={current ? "ghost" : "primary"}
          icon={UploadSimpleIcon}
          onClick={() => setSending(true)}
        >
          {t(current ? "speechSendVersion" : "speechSend")}
        </Button>
      )}
      {reading && (
        <SpeechReader speech={reading} onClose={() => setReading(null)} />
      )}
      {sending && <SpeechUpload event={e} onClose={() => setSending(false)} />}
    </section>
  );
}

function Version({
  speech: s,
  current,
  onRead,
}: {
  speech: Speech;
  current?: boolean;
  onRead: (s: Speech) => void;
}) {
  const { t, dayTime } = useI18n();
  const user = useUser();
  const [removing, setRemoving] = useState(false);
  return (
    <li className={current ? "current" : ""}>
      <button type="button" className="version" onClick={() => onRead(s)}>
        <FilePdfIcon size={20} aria-hidden />
        <span>
          <b dir="auto">{s.name}</b>
          <small>
            {t("speechVersion", { n: s.number })} ·{" "}
            {t("speechBy", {
              name: s.uploadedByName,
              when: dayTime(s.uploadedAt),
            })}
          </small>
        </span>
      </button>
      {(s.uploadedBy === user.uid || isDesk(user.role)) && (
        <button
          type="button"
          className="dots"
          aria-label={`${t("speechRemove")} · ${t("speechVersion", { n: s.number })}`}
          title={t("speechRemove")}
          onClick={() => setRemoving(true)}
        >
          <TrashIcon size={18} aria-hidden />
        </button>
      )}
      {removing && <Remove speech={s} onClose={() => setRemoving(false)} />}
    </li>
  );
}

function Remove({
  speech: s,
  onClose,
}: {
  speech: Speech;
  onClose: () => void;
}) {
  const { t } = useI18n();
  const { api } = useSession();
  const { busy, submit } = useSubmit(onClose);
  return (
    <Dialog
      narrow
      title={t("speechRemove")}
      onClose={onClose}
      foot={
        <Button
          kind="danger"
          busy={busy}
          onClick={() =>
            void submit(() => api.removeSpeech(s), t("speechRemoved"))
          }
        >
          {t("speechRemove")}
        </Button>
      }
    >
      <p>{t("speechRemoveConfirm", { name: s.name })}</p>
    </Dialog>
  );
}

export function SpeechUpload({
  event: e,
  onClose,
}: {
  event: SharedEvent;
  onClose: () => void;
}) {
  const i18n = useI18n();
  const { t, dayTime } = i18n;
  const { api } = useSession();
  const [file, setFile] = useState<{ name: string; data: Uint8Array } | null>(
    null,
  );
  const [problem, setProblem] = useState<string | null>(null);
  const [urgent, setUrgent] = useState(!!e.urgent);
  const [over, setOver] = useState(false);
  const input = useRef<HTMLInputElement>(null);
  const { busy, submit } = useSubmit(onClose);
  const max = fileSize(i18n, api.maxFileBytes);

  const take = async (f?: File) => {
    if (!f) return;
    setFile(null);
    // Refused before it is read into memory, then before it is sent.
    if (f.size > api.maxFileBytes)
      return setProblem(t("speechTooLarge", { max }));
    const data = new Uint8Array(await f.arrayBuffer());
    if (!isPdf(data)) return setProblem(t("speechNotPdf"));
    setProblem(null);
    setFile({ name: f.name.slice(0, 160), data });
  };
  return (
    <Dialog
      title={t("speechSend")}
      onClose={onClose}
      foot={
        <Button
          busy={busy}
          onClick={() =>
            file
              ? void submit(
                  () => api.sendSpeech(e, { ...file, urgent }),
                  t("speechSent"),
                )
              : setProblem(problem ?? t("speechNotPdf"))
          }
        >
          {t(busy ? "speechSending" : "send")}
        </Button>
      }
    >
      <div className="form">
        <div>
          <h3 dir="auto" className="speech-for">
            {e.title}
          </h3>
          <p className="muted small">
            {[dayTime(e.start), e.location].filter(Boolean).join(" · ")}
          </p>
        </div>
        <div>
          <button
            type="button"
            className={`drop inner ${over ? "over" : ""} ${problem ? "bad" : file ? "good" : ""}`}
            aria-describedby={problem ? "speech-problem" : undefined}
            onClick={() => input.current?.click()}
            onDragOver={(x) => {
              x.preventDefault();
              setOver(true);
            }}
            onDragLeave={() => setOver(false)}
            onDrop={(x) => {
              x.preventDefault();
              setOver(false);
              void take(x.dataTransfer.files[0]);
            }}
          >
            <Tile
              big
              icon={file ? FilePdfIcon : FileArrowUpIcon}
              tone={file ? "ok" : "accent"}
            />
            <span>
              <b dir="auto">{file?.name ?? t("speechPick")}</b>
              <small>
                {file
                  ? fileSize(i18n, file.data.length)
                  : t("speechPickHint", { max })}
              </small>
            </span>
          </button>
          <input
            ref={input}
            type="file"
            hidden
            accept="application/pdf,.pdf"
            aria-label={t("speechPick")}
            onChange={(x) => {
              void take(x.target.files?.[0]);
              x.target.value = "";
            }}
          />
          {problem && (
            <p className="err" id="speech-problem" role="alert">
              {problem}
            </p>
          )}
        </div>
        <UrgencyChoice urgent={urgent} onChange={setUrgent} />
      </div>
    </Dialog>
  );
}
