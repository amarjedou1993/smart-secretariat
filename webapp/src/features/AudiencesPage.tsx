import {
  CaretRightIcon,
  CheckIcon,
  HandWavingIcon,
  UsersFourIcon,
  CheckCircleIcon,
} from "../ui/icons";
import { useState } from "react";
import { useAudiences } from "../app/data";
import type { AudienceRequest } from "../data/models";
import { useI18n } from "../i18n";
import { useMedia, useOpened } from "../lib/media";
import { Button, Dialog, Empty, Loaded } from "../ui/kit";
import { Group, More } from "../ui/Split";
import { PageHeader } from "../ui/tools";
import {
  MeetingKicker,
  MeetingWith,
  RequestDetail,
  Requester,
  RequestFacts,
  TimeDialog,
} from "./audience";

const pageSize = 12;

export function AudiencesPage() {
  const { t } = useI18n();
  const live = useAudiences();
  return (
    <>
      <PageHeader
        back
        title={t("audiencesTitle")}
        subtitle={t("audiencesSubtitle")}
      />
      <Loaded live={live}>{(all) => <Requests all={all ?? []} />}</Loaded>
    </>
  );
}

function Requests({ all }: { all: AudienceRequest[] }) {
  const { t } = useI18n();
  const [opened, open] = useOpened();
  const [accepting, setAccepting] = useState<AudienceRequest | null>(null);
  const narrow = useMedia("(max-width: 1099px)");
  const pending = all
    .filter((r) => r.status === "pending")
    .sort(
      (a, b) =>
        +b.urgent - +a.urgent || a.createdAt.getTime() - b.createdAt.getTime(),
    );
  const answered = all.filter((r) => r.status !== "pending");
  const current =
    all.find((r) => r.id === opened) ??
    (narrow ? undefined : (pending[0] ?? answered[0]));

  const card = (r: AudienceRequest) => {
    const on = !narrow && r === current;
    return (
      <article key={r.id} className={`item-card ${on ? "on" : ""}`}>
        <div className="top">
          <div>
            <Requester request={r} />
            <MeetingKicker request={r} />
            <h3 dir="auto" style={{ marginBlockStart: 12 }}>
              <button
                type="button"
                aria-current={on || undefined}
                onClick={() => open(r.id)}
              >
                {r.subject}
              </button>
            </h3>
          </div>
          {r.status !== "pending" && (
            <CaretRightIcon size={18} className="flip muted" aria-hidden />
          )}
        </div>
        <RequestFacts request={r} />
        <MeetingWith request={r} />
        {r.status === "pending" && (
          <div className="acts">
            <Button
              icon={r.kind === "meeting" ? UsersFourIcon : CheckIcon}
              onClick={() => setAccepting(r)}
            >
              {t(r.kind === "meeting" ? "convokeAction" : "accept")}
            </Button>
            <CaretRightIcon size={18} className="flip muted" aria-hidden />
          </div>
        )}
      </article>
    );
  };

  return (
    <div className="split">
      <div className="card-list">
        <Group
          icon={HandWavingIcon}
          tone="instructions"
          label={t("toDecide")}
          count={pending.length}
          free
        >
          {pending.length ? (
            pending.map(card)
          ) : (
            <Empty icon={HandWavingIcon}>{t("noPendingAudiences")}</Empty>
          )}
        </Group>
        {answered.length > 0 && (
          <Group
            icon={CheckCircleIcon}
            tone="ok"
            label={t("answered")}
            count={answered.length}
            free
          >
            <More items={answered} row={card} size={pageSize} />
          </Group>
        )}
      </div>
      {!narrow && current && (
        <aside className="box beside">
          <RequestDetail key={current.id} request={current} />
        </aside>
      )}
      {narrow && current && (
        <Dialog
          title={t(
            current.kind === "meeting"
              ? "homeKindMeetingRequest"
              : "homeKindAudience",
          )}
          onClose={() => open(null)}
        >
          <RequestDetail request={current} onDone={() => open(null)} />
        </Dialog>
      )}
      {accepting && (
        <TimeDialog
          accept
          request={accepting}
          onClose={() => setAccepting(null)}
        />
      )}
    </div>
  );
}
