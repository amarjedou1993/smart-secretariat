import type { Icon as PhosphorIcon } from "@phosphor-icons/react";
import type { ComponentType, SVGProps } from "react";

/** Outlines by default; « fill » for the chosen tab, tiles, calls and voice. */
export interface IconProps extends Omit<SVGProps<SVGSVGElement>, "ref"> {
  size?: number | string;
  weight?: "fill";
}
export type Icon = ComponentType<IconProps>;

/** One of Cupertino Icons, drawn as a path: crisp at every size. */
export function glyph(outline: string, solid = outline): Icon {
  return function Glyph({ size = "1em", weight, ...rest }) {
    return (
      <svg
        width={size}
        height={size}
        viewBox="0 0 960 960"
        fill="currentColor"
        {...rest}
      >
        <path d={weight === "fill" ? solid : outline} />
      </svg>
    );
  };
}

/** The few that set lacks: Phosphor's, whose fine line weighs the same. */
export function line(I: PhosphorIcon): Icon {
  return function Line({ weight, ...rest }) {
    return <I weight={weight ?? "regular"} {...rest} />;
  };
}
