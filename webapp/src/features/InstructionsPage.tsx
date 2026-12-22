import {
  CheckCircleIcon,
  PlusIcon,
  SealCheckIcon,
  ClockIcon,
  PaperPlaneTiltIcon,
} from "../ui/icons";
import { useState } from "react";
import { useNow } from "../app/clock";
import { useInstructions } from "../app/data";
import { useHead } from "../app/words";
import {
  type Instruction,
  isInstructionLate,
  isInstructionOpen,
} from "../data/models";
import { useI18n } from "../i18n";
import { Empty, Loaded } from "../ui/kit";
import { FigureTile } from "../ui/figures";
import { Split } from "../ui/Split";
import { PageHeader } from "../ui/tools";
import { VoiceCard } from "./VoiceCard";
import {
  InstructionCard,
  InstructionDetail,
  NewInstruction,
} from "./instructions";

/** What was asked, and where everyone stands. */
export function InstructionsPage() {
  const { t } = useI18n();
  const live = useInstructions();
  const now = useNow();
  const [adding, setAdding] = useState(false);
  const sections = (all: Instruction[]) => [
    {
      label: t("toValidate"),
      icon: SealCheckIcon,
      tone: "instructions" as const,
      items: all.filter((i) => i.status === "done"),
    },
    {
      label: t("lateSection"),
      icon: ClockIcon,
      tone: "agenda" as const,
      items: all.filter((i) => isInstructionLate(i, now)),
    },
    {
      label: t("openSection"),
      icon: PaperPlaneTiltIcon,
      tone: "progress" as const,
      items: all
        .filter((i) => isInstructionOpen(i) && !isInstructionLate(i, now))
        .sort(
          (a, b) =>
            (a.dueAt?.getTime() ?? Infinity) -
              (b.dueAt?.getTime() ?? Infinity) || 0,
        ),
      empty: <Empty icon={CheckCircleIcon}>{t("noOpenInstructions")}</Empty>,
    },
    {
      label: t("closedSection"),
      icon: CheckCircleIcon,
      tone: "ok" as const,
      items: all.filter((i) => i.status === "validated"),
    },
  ];
  return (
    <>
      <PageHeader
        title={t("navInstructions")}
        subtitle={t("instructionsSubtitle", { head: useHead() })}
        action={{
          icon: PlusIcon,
          label: t("newInstruction"),
          onClick: () => setAdding(true),
        }}
      />
      <Loaded live={live}>
        {(all) => (
          <Split
            top={
              <>
                <VoiceCard />
                <div className="tiles three">
                  {sections(all)
                    .slice(0, 3)
                    .map((s) => (
                      <FigureTile
                        key={s.label}
                        icon={s.icon}
                        tone={s.tone}
                        label={s.label}
                        value={s.items.length}
                      />
                    ))}
                </div>
              </>
            }
            sections={sections(all)}
            title={t("instructionTitle")}
            card={(i, on, open) => (
              <InstructionCard
                key={i.id}
                instruction={i}
                on={on}
                onOpen={open}
              />
            )}
            detail={(i) => <InstructionDetail instruction={i} />}
          />
        )}
      </Loaded>
      {adding && <NewInstruction onClose={() => setAdding(false)} />}
    </>
  );
}
