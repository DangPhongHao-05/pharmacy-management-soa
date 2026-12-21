import React, { useEffect, useId } from "react";
import { cn } from "@/lib/cn";
import { Icon } from "./Icon";
import { IconButton } from "./IconButton";

export interface ModalProps {
  isOpen: boolean;
  onClose: () => void;
  title: string;
  subtitle?: React.ReactNode;
  icon?: string;
  iconTone?: "brand" | "info" | "warning" | "danger" | "neutral";
  maxWidthClass?: string;
  children: React.ReactNode;
  footer?: React.ReactNode;
  titleId?: string;
}

export function Modal({
  isOpen,
  onClose,
  title,
  subtitle,
  icon,
  iconTone = "neutral",
  maxWidthClass = "max-w-lg",
  children,
  footer,
  titleId,
}: ModalProps) {
  const generatedTitleId = useId();
  const resolvedTitleId = titleId || generatedTitleId;

  useEffect(() => {
    if (!isOpen) return;

    const handleKeyDown = (e: KeyboardEvent) => {
      if (e.key === "Escape") {
        onClose();
      }
    };

    const previousOverflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    document.addEventListener("keydown", handleKeyDown);

    return () => {
      document.body.style.overflow = previousOverflow;
      document.removeEventListener("keydown", handleKeyDown);
    };
  }, [isOpen, onClose]);

  if (!isOpen) return null;

  const iconColor =
    iconTone === "danger"
      ? "text-danger-text"
      : iconTone === "warning"
      ? "text-warning-text"
      : "text-ink-2";

  return (
    <div
      className="lg-root fixed inset-0 z-modal flex items-center justify-center bg-scrim p-4 overscroll-contain"
      data-density="product"
      onMouseDown={(e) => {
        if (e.target === e.currentTarget) {
          onClose();
        }
      }}
      role="dialog"
      aria-modal="true"
      aria-labelledby={resolvedTitleId}
    >
      <div
        className={cn(
          "flex max-h-[90dvh] w-full flex-col overflow-hidden rounded-ui-window border border-hairline bg-surface shadow-elev-3",
          maxWidthClass
        )}
      >
        {/* Header */}
        <div className="flex items-start justify-between gap-3 border-b border-hairline px-5 py-4 sm:px-6">
          <div className="flex min-w-0 items-center gap-2.5">
            {icon && (
              <Icon
                name={icon}
                size={20}
                className={cn("shrink-0", iconColor)}
              />
            )}
            <div className="min-w-0">
              <h2
                id={resolvedTitleId}
                className="text-ui-title-2 leading-snug text-ink"
              >
                {title}
              </h2>
              {subtitle && (
                <div className="mt-0.5 truncate text-ui-callout text-ink-2">
                  {subtitle}
                </div>
              )}
            </div>
          </div>

          <IconButton
            icon="close"
            size="sm"
            onClick={onClose}
            ariaLabel="Đóng hộp thoại"
          />
        </div>

        {/* Scrollable Body */}
        <div className="flex-1 overflow-y-auto overscroll-contain px-5 py-4 sm:px-6 sm:py-5">
          {children}
        </div>

        {/* Optional Footer */}
        {footer && (
          <div className="flex flex-wrap items-center justify-end gap-2.5 border-t border-hairline bg-canvas-subtle px-5 py-3.5 sm:px-6">
            {footer}
          </div>
        )}
      </div>
    </div>
  );
}
