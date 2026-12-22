import { CheckIcon, MagnifyingGlassIcon } from "./icons";
import { useId, useState } from "react";
import { usePeople, usePresence } from "../app/data";
import type { Person } from "../data/models";
import { useI18n } from "../i18n";
import { matches } from "../lib/search";
import { Portrait } from "./kit";
import { More } from "./Split";

/** The people one may call, invite or instruct: not the Minister, not oneself. */
export function useColleagues(except?: string): Person[] {
  return (usePeople().data ?? []).filter(
    (p) => p.role !== "minister" && p.id !== except,
  );
}

/** Tick several people in the directory, with a filter by name or function. */
export function PeoplePicker({
  label,
  value,
  onChange,
  except,
  error,
}: {
  label: string;
  value: string[];
  onChange: (ids: string[]) => void;
  except?: string;
  error?: string;
}) {
  const { t, pick } = useI18n();
  const id = useId();
  const [query, setQuery] = useState("");
  const people = useColleagues(except);
  const presence = usePresence();
  // The chosen ones first, as they were when the window opened: a tick must
  // not move the row from under the finger.
  const [first] = useState(value);
  const found = people
    .filter((p) => matches(query.trim(), p.fullName, p.titleFr, p.titleAr))
    .sort((a, b) => +first.includes(b.id) - +first.includes(a.id));
  return (
    <fieldset
      className="field"
      aria-describedby={error ? `${id}-e` : undefined}
    >
      <legend>
        {label}
        {value.length > 0 && <span className="count">{value.length}</span>}
      </legend>
      <label className="search">
        <span className="sr">{t("filterSearchPeople")}</span>
        <MagnifyingGlassIcon size={19} aria-hidden />
        <input
          className="input"
          type="search"
          maxLength={80}
          placeholder={t("filterSearchPeople")}
          value={query}
          onChange={(e) => setQuery(e.target.value)}
        />
      </label>
      <div className={`picker inner ${error ? "err-edge" : ""}`} tabIndex={-1}>
        <More
          size={6}
          items={found}
          row={(p) => {
            const on = value.includes(p.id);
            return (
              <label key={p.id} className="pick-row">
                <input
                  type="checkbox"
                  className="sr"
                  checked={on}
                  onChange={() =>
                    onChange(
                      on ? value.filter((x) => x !== p.id) : [...value, p.id],
                    )
                  }
                />
                <Portrait
                  person={p}
                  name={p.fullName}
                  presence={presence[p.id]}
                />
                <span>
                  <b dir="auto">{p.fullName}</b>
                  <small>{pick(p.titleFr, p.titleAr)}</small>
                </span>
                <i className="tick">
                  {on && <CheckIcon size={14} aria-hidden />}
                </i>
              </label>
            );
          }}
        />
        {!found.length && <p className="muted none">{t("noResults")}</p>}
      </div>
      {error && (
        <p className="err" id={`${id}-e`} role="alert">
          {error}
        </p>
      )}
    </fieldset>
  );
}
