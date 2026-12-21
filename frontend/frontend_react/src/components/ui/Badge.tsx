import type React from "react";
import { Badge as LGBadge, type Tone } from "@/components/lg";
import { cn } from "@/lib/cn";
import { Icon } from "./Icon";

export type BadgeTone =
  | "brand"
  | "success"
  | "warning"
  | "danger"
  | "info"
  | "neutral";

export interface BadgeProps {
  tone?: BadgeTone;
  icon?: string;
  mono?: boolean;
  dot?: boolean;
  children: React.ReactNode;
  className?: string;
}

const TONE_MAP: Record<BadgeTone, Tone> = {
  brand: "info",
  success: "success",
  warning: "warning",
  danger: "danger",
  info: "info",
  neutral: "neutral",
};

export function Badge({
  tone = "neutral",
  icon,
  mono = false,
  dot,
  children,
  className = "",
}: BadgeProps) {
  const showDot = dot ?? !icon;

  return (
    <LGBadge
      tone={TONE_MAP[tone]}
      dot={showDot}
      className={cn(mono && "font-mono tabular-nums", className)}
    >
      {icon && <Icon name={icon} size={12} />}
      <span>{children}</span>
    </LGBadge>
  );
}
