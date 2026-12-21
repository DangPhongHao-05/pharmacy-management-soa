import type React from "react";
import { cn } from "@/lib/cn";

interface SpinnerProps {
  size?: "sm" | "md" | "lg" | number;
  className?: string;
  style?: React.CSSProperties;
}

export function Spinner({ size = "md", className = "", style }: SpinnerProps) {
  let sizeClass = "size-5";
  let styleOverride: React.CSSProperties = { ...style };

  if (typeof size === "number") {
    styleOverride = {
      ...styleOverride,
      width: `${size}px`,
      height: `${size}px`,
    };
    sizeClass = "";
  } else if (size === "sm") {
    sizeClass = "size-4";
  } else if (size === "lg") {
    sizeClass = "size-7";
  }

  return (
    <svg
      className={cn(
        "shrink-0 animate-spin [animation-duration:700ms] text-current",
        sizeClass,
        className
      )}
      style={styleOverride}
      xmlns="http://www.w3.org/2000/svg"
      fill="none"
      viewBox="0 0 24 24"
      aria-hidden="true"
    >
      <circle
        className="opacity-20"
        cx="12"
        cy="12"
        r="10"
        stroke="currentColor"
        strokeWidth="3"
      />
      <path
        className="opacity-95"
        fill="currentColor"
        d="M4 12a8 8 0 018-8v3.5a4.5 4.5 0 00-4.5 4.5H4z"
      />
    </svg>
  );
}
