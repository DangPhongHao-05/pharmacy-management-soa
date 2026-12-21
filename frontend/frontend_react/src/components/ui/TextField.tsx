import React, { useId } from "react";
import { cn } from "@/lib/cn";
import { Icon } from "./Icon";

export interface TextFieldProps {
  label?: string;
  error?: string;
  supportingText?: string;
  leadingIcon?: string;
  icon?: string;
  trailingElement?: React.ReactNode;
  multiline?: boolean;
  rows?: number;
  value?: string | number;
  onChange?: (
    e: React.ChangeEvent<HTMLInputElement | HTMLTextAreaElement>
  ) => void;
  onInput?: (
    e: React.FormEvent<HTMLInputElement | HTMLTextAreaElement>
  ) => void;
  type?: string;
  placeholder?: string;
  disabled?: boolean;
  required?: boolean;
  maxLength?: number;
  min?: number;
  max?: number;
  className?: string;
  id?: string;
  name?: string;
  autoFocus?: boolean;
  autoComplete?: string;
  spellCheck?: boolean;
  inputMode?: React.HTMLAttributes<HTMLInputElement>["inputMode"];
}

export function TextField({
  label,
  error,
  supportingText,
  leadingIcon,
  icon,
  trailingElement,
  multiline = false,
  rows = 3,
  value,
  onChange,
  onInput,
  type = "text",
  placeholder,
  disabled = false,
  required = false,
  maxLength,
  min,
  max,
  className = "",
  id,
  name,
  autoFocus,
  autoComplete,
  spellCheck,
  inputMode,
}: TextFieldProps) {
  const generatedId = useId();
  const inputId = id || generatedId;
  const errorId = `${inputId}-error`;
  const supportId = `${inputId}-support`;
  const effectiveLeadingIcon = leadingIcon || icon;
  const hasError = Boolean(error);

  return (
    <div className={cn("w-full", className)}>
      {label && (
        <label
          htmlFor={inputId}
          className="mb-1.5 block text-ui-subhead text-ink"
        >
          {label}{" "}
          {required && !label.includes("*") && (
            <span className="text-danger-text" aria-hidden="true">
              *
            </span>
          )}
        </label>
      )}

      <div
        className={cn(
          "relative flex items-center rounded-ui-control transition-[background-color,box-shadow] duration-fast ease-lg-out",
          disabled
            ? "cursor-not-allowed bg-canvas-subtle text-ink-3 shadow-[inset_0_0_0_1px_var(--lg-hairline)] opacity-60"
            : hasError
            ? "bg-surface shadow-[inset_0_0_0_1px_rgb(var(--lg-danger-text))] ring-3 ring-danger/15"
            : "bg-surface shadow-[inset_0_0_0_1px_var(--lg-hairline-strong)] hover:shadow-[inset_0_0_0_1px_rgb(var(--lg-ink)/0.25)] focus-within:bg-surface focus-within:shadow-[inset_0_0_0_1.5px_rgb(var(--lg-accent-strong)),0_0_0_3px_rgb(var(--lg-accent)/0.16)]"
        )}
      >
        {effectiveLeadingIcon && (
          <div
            className={cn(
              "pointer-events-none flex shrink-0 items-center pl-3 text-ink-2",
              multiline && "self-start pt-2.5"
            )}
          >
            <Icon name={effectiveLeadingIcon} size={16} />
          </div>
        )}

        {multiline ? (
          <textarea
            id={inputId}
            name={name}
            rows={rows}
            value={value}
            onChange={onChange}
            onInput={onInput}
            placeholder={placeholder}
            disabled={disabled}
            required={required}
            maxLength={maxLength}
            autoFocus={autoFocus}
            aria-invalid={hasError}
            aria-describedby={
              hasError ? errorId : supportingText ? supportId : undefined
            }
            className={cn(
              "min-h-[84px] w-full resize-y bg-transparent py-2 pr-3 text-ui-body text-ink placeholder:text-ink-3 focus:outline-none disabled:cursor-not-allowed",
              effectiveLeadingIcon ? "pl-2" : "pl-3"
            )}
          />
        ) : (
          <input
            id={inputId}
            name={name}
            type={type}
            value={value}
            onChange={onChange}
            onInput={onInput}
            placeholder={placeholder}
            disabled={disabled}
            required={required}
            maxLength={maxLength}
            min={min}
            max={max}
            autoFocus={autoFocus}
            autoComplete={autoComplete}
            spellCheck={spellCheck}
            inputMode={inputMode}
            aria-invalid={hasError}
            aria-describedby={
              hasError ? errorId : supportingText ? supportId : undefined
            }
            className={cn(
              "h-9 w-full bg-transparent text-ui-body text-ink placeholder:text-ink-3 focus:outline-none disabled:cursor-not-allowed pointer-coarse:h-11 pointer-coarse:text-[1rem]",
              effectiveLeadingIcon ? "pl-2" : "pl-3",
              trailingElement ? "pr-1" : "pr-3"
            )}
          />
        )}

        {trailingElement && (
          <div className="flex shrink-0 items-center pr-1.5">
            {trailingElement}
          </div>
        )}
      </div>

      {hasError ? (
        <p
          id={errorId}
          role="alert"
          className="mt-1.5 flex items-center gap-1.5 text-ui-caption text-danger-text"
        >
          <Icon name="error" size={14} className="shrink-0 text-danger-text" />
          <span>{error}</span>
        </p>
      ) : supportingText ? (
        <p id={supportId} className="mt-1.5 text-ui-caption text-ink-2">
          {supportingText}
        </p>
      ) : null}
    </div>
  );
}
