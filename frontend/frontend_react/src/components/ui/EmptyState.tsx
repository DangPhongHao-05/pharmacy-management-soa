import type React from "react";
import { cn } from "@/lib/cn";
import { Icon } from "./Icon";

export interface EmptyStateProps {
  icon?: string;
  tone?: "neutral" | "brand" | "danger";
  title: string;
  description?: string;
  actions?: React.ReactNode;
  className?: string;
}

export function EmptyState({
  icon = "inbox",
  tone = "neutral",
  title,
  description,
  actions,
  className = "",
}: EmptyStateProps) {
  const iconBoxClasses =
    tone === "danger"
      ? "bg-danger/[0.12] text-danger-text"
      : "bg-ink/[0.05] text-ink-2";

  return (
    <div
      className={cn(
        "flex flex-col items-center justify-center px-6 py-12 text-center",
        className
      )}
    >
      <div
        className={cn(
          "mb-3 flex size-11 items-center justify-center rounded-pill",
          iconBoxClasses
        )}
      >
        <Icon name={icon} size={22} />
      </div>
      <h3 className="text-ui-title-3 text-ink">{title}</h3>
      {description && (
        <p className="mt-1 max-w-[36ch] text-ui-callout text-ink-2 leading-relaxed">
          {description}
        </p>
      )}
      {actions && (
        <div className="mt-4 flex flex-wrap items-center justify-center gap-2.5">
          {actions}
        </div>
      )}
    </div>
  );
}
