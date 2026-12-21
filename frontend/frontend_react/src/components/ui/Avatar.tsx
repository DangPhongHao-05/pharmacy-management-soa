import { useState } from "react";
import { cn } from "@/lib/cn";

export interface AvatarProps {
  src?: string | null;
  name?: string | null;
  size?: "xs" | "sm" | "md" | "lg" | "xl";
  rounded?: "full" | "lg";
  bgClassName?: string;
  className?: string;
}

const SIZE_MAP = {
  xs: { box: "size-6 text-[0.625rem]", px: 24 },
  sm: { box: "size-8 text-ui-caption", px: 32 },
  md: { box: "size-9 text-ui-subhead", px: 36 },
  lg: { box: "size-10 text-ui-subhead", px: 40 },
  xl: { box: "size-14 text-ui-title-2", px: 56 },
};

function extractInitials(name?: string | null): string {
  const cleaned = (name || "").trim();
  if (!cleaned) return "U";

  const words = cleaned.split(/\s+/).filter(Boolean);
  if (words.length === 1) {
    return Array.from(words[0]).slice(0, 2).join("").toUpperCase();
  }
  const first = Array.from(words[0])[0] || "";
  const last = Array.from(words[words.length - 1])[0] || "";
  return `${first}${last}`.toUpperCase();
}

export function Avatar({
  src,
  name,
  size = "md",
  rounded = "full",
  bgClassName = "bg-surface-3 text-ink-2",
  className = "",
}: AvatarProps) {
  const [imgError, setImgError] = useState(false);
  const { box, px } = SIZE_MAP[size];
  const radiusClass =
    rounded === "full" ? "rounded-pill" : "rounded-ui-control";
  const displayName = name || "Người dùng";

  if (src && !imgError) {
    return (
      <img
        src={src}
        alt={displayName}
        width={px}
        height={px}
        loading="lazy"
        onError={() => setImgError(true)}
        className={cn(
          "shrink-0 object-cover border border-hairline",
          box,
          radiusClass,
          className
        )}
      />
    );
  }

  return (
    <div
      aria-hidden="true"
      className={cn(
        "flex shrink-0 select-none items-center justify-center font-medium",
        box,
        radiusClass,
        bgClassName,
        className
      )}
    >
      {extractInitials(name)}
    </div>
  );
}
