import type React from "react";
import { cn } from "@/lib/cn";
import { Icon } from "./Icon";

export interface FilterChipProps
  extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  label: string;
  selected?: boolean;
  icon?: string;
  leadingColorDot?: string;
  onClick?: () => void;
}

export function FilterChip({
  label,
  selected = false,
  icon,
  leadingColorDot,
  onClick,
  className = "",
  disabled,
  ...props
}: FilterChipProps) {
  return (
    <button
      type="button"
      onClick={onClick}
      disabled={disabled}
      aria-pressed={selected}
      className={cn(
        "lg-press lg-hit inline-flex h-8 cursor-pointer select-none items-center gap-1.5 rounded-ui-control px-3 text-ui-callout font-medium tabular-nums transition-[transform,background-color,color,box-shadow] duration-fast ease-lg-out focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-strong focus-visible:ring-offset-2 focus-visible:ring-offset-canvas disabled:pointer-events-none disabled:opacity-40",
        selected
          ? "bg-ink text-canvas"
          : "bg-surface text-ink-2 shadow-[inset_0_0_0_1px_var(--lg-hairline-strong)] hover:bg-ink/[0.04] hover:text-ink",
        className
      )}
      {...props}
    >
      {leadingColorDot ? (
        <span
          className={cn("h-2 w-2 shrink-0 rounded-pill", leadingColorDot)}
        />
      ) : selected ? (
        <Icon name="check" size={14} />
      ) : icon ? (
        <Icon name={icon} size={14} className="text-ink-2" />
      ) : null}
      <span className="whitespace-nowrap">{label}</span>
    </button>
  );
}
