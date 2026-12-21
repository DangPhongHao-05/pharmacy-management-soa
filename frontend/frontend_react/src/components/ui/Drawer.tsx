import React, { useEffect, useId } from "react";
import { cn } from "@/lib/cn";
import { Icon } from "./Icon";
import { IconButton } from "./IconButton";

export interface DrawerProps {
  isOpen: boolean;
  onClose: () => void;
  title: string;
  subtitle?: React.ReactNode;
  icon?: string;
  maxWidthClass?: string;
  children: React.ReactNode;
  footer?: React.ReactNode;
  titleId?: string;
}

export function Drawer({
  isOpen,
  onClose,
  title,
  subtitle,
  icon,
  maxWidthClass = "max-w-xl",
  children,
  footer,
  titleId,
}: DrawerProps) {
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

  return (
    <div
      className="lg-root fixed inset-0 z-modal flex justify-end bg-scrim overscroll-contain"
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
          "flex h-full w-full flex-col border-l border-hairline bg-surface shadow-elev-3",
          maxWidthClass
        )}
      >
        <div className="flex shrink-0 items-start justify-between gap-3 border-b border-hairline px-5 py-4 sm:px-6">
          <div className="flex min-w-0 items-center gap-2.5">
            {icon && (
              <Icon name={icon} size={20} className="shrink-0 text-ink-2" />
            )}
            <div className="min-w-0">
              <h2
                id={resolvedTitleId}
                className="truncate text-ui-title-2 leading-snug text-ink"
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
            ariaLabel="Đóng bảng chi tiết"
          />
        </div>

        <div className="flex-1 overflow-y-auto overscroll-contain px-5 py-4 sm:px-6 sm:py-5">
          {children}
        </div>

        {footer && (
          <div className="flex shrink-0 flex-wrap items-center justify-end gap-2.5 border-t border-hairline bg-canvas-subtle px-5 py-3.5 sm:px-6">
            {footer}
          </div>
        )}
      </div>
    </div>
  );
}
