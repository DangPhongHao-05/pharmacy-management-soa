import React, { useId } from "react";
import { cn } from "@/lib/cn";
import { Icon } from "./Icon";

export interface SelectOption {
  value: string;
  label: string;
  disabled?: boolean;
}

export interface SelectProps
  extends Omit<React.SelectHTMLAttributes<HTMLSelectElement>, "size"> {
  label?: string;
  inlineLabel?: string;
  leadingIcon?: string;
  options?: SelectOption[];
  size?: "sm" | "md";
  wrapperClassName?: string;
}

export function Select({
  label,
  inlineLabel,
  leadingIcon,
  options,
  size = "md",
  className = "",
  wrapperClassName = "",
  id,
  children,
  ...props
}: SelectProps) {
  const generatedId = useId();
  const selectId = id || generatedId;
  const heightClass =
    size === "sm"
      ? "h-8 text-ui-callout"
      : "h-9 text-ui-body pointer-coarse:h-11 pointer-coarse:text-[1rem]";

  return (
    <div className={wrapperClassName}>
      {label && (
        <label
          htmlFor={selectId}
          className="mb-1.5 block text-ui-subhead text-ink"
        >
          {label}
        </label>
      )}
      <div
        className={cn(
          "relative inline-flex w-full items-center rounded-ui-control bg-surface shadow-[inset_0_0_0_1px_var(--lg-hairline-strong)] transition-[background-color,box-shadow] duration-fast ease-lg-out hover:shadow-[inset_0_0_0_1px_rgb(var(--lg-ink)/0.25)] focus-within:bg-surface focus-within:shadow-[inset_0_0_0_1.5px_rgb(var(--lg-accent-strong)),0_0_0_3px_rgb(var(--lg-accent)/0.16)]",
          heightClass
        )}
      >
        {leadingIcon && (
          <Icon
            name={leadingIcon}
            size={15}
            className="pointer-events-none ml-2.5 shrink-0 text-ink-2"
          />
        )}
        {inlineLabel && (
          <span className="pointer-events-none select-none whitespace-nowrap pl-2.5 text-ui-subhead text-ink-2">
            {inlineLabel}
          </span>
        )}
        <select
          id={selectId}
          className={cn(
            "h-full w-full cursor-pointer appearance-none bg-transparent pr-8 font-medium text-ink focus:outline-none disabled:cursor-not-allowed disabled:opacity-40",
            inlineLabel || leadingIcon ? "pl-2" : "pl-3",
            size === "sm" ? "text-ui-callout" : "text-ui-body",
            className
          )}
          {...props}
        >
          {options
            ? options.map((opt) => (
                <option
                  key={opt.value}
                  value={opt.value}
                  disabled={opt.disabled}
                  className="bg-surface text-ink"
                >
                  {opt.label}
                </option>
              ))
            : children}
        </select>
        <Icon
          name="expand_more"
          size={14}
          className="pointer-events-none absolute right-2.5 text-ink-2"
        />
      </div>
    </div>
  );
}
