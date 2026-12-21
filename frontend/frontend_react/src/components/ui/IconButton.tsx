import type React from "react";
import { cn } from "@/lib/cn";
import { Icon } from "./Icon";

export type IconButtonVariant = "standard" | "tonal" | "filled" | "outlined";

export interface IconButtonProps
  extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  icon: string;
  variant?: IconButtonVariant;
  size?: "sm" | "md" | "lg" | number | string;
  iconSize?: number;
  title?: string;
  ariaLabel?: string;
}

export function IconButton({
  icon,
  variant = "standard",
  size = "md",
  iconSize,
  title,
  ariaLabel,
  disabled,
  className = "",
  type = "button",
  style,
  ...props
}: IconButtonProps) {
  const variantClasses: Record<IconButtonVariant, string> = {
    standard:
      "text-ink-2 hover:text-ink hover:bg-ink/[0.06] active:bg-ink/[0.1]",
    tonal: "bg-ink/[0.06] text-ink hover:bg-ink/[0.1]",
    filled: "bg-accent-fill text-accent-ink hover:bg-accent-fill/90",
    outlined:
      "bg-surface text-ink-2 shadow-[inset_0_0_0_1px_var(--lg-hairline-strong)] hover:bg-ink/[0.04] hover:text-ink",
  };

  let resolvedSizePx: string;
  let resolvedIconSize = iconSize ?? 18;
  if (typeof size === "number") {
    resolvedSizePx = `${size}px`;
  } else if (size === "sm") {
    resolvedSizePx = "28px";
    resolvedIconSize = iconSize ?? 16;
  } else if (size === "md") {
    resolvedSizePx = "32px";
    resolvedIconSize = iconSize ?? 18;
  } else if (size === "lg") {
    resolvedSizePx = "44px";
    resolvedIconSize = iconSize ?? 20;
  } else {
    resolvedSizePx = size;
  }

  const resolvedLabel = ariaLabel || props["aria-label"] || title;

  return (
    <button
      type={type}
      disabled={disabled}
      title={title || resolvedLabel}
      aria-label={resolvedLabel}
      className={cn(
        "lg-press lg-hit relative inline-flex shrink-0 cursor-pointer select-none items-center justify-center rounded-pill transition-[transform,background-color,color] duration-fast ease-lg-out focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-strong focus-visible:ring-offset-2 focus-visible:ring-offset-canvas disabled:pointer-events-none disabled:opacity-40",
        variantClasses[variant],
        className
      )}
      style={{ width: resolvedSizePx, height: resolvedSizePx, ...style }}
      {...props}
    >
      <Icon name={icon} size={resolvedIconSize} />
    </button>
  );
}
