import { Icon } from "./Icon";
import { IconButton } from "./IconButton";

export type ToastType = "success" | "error" | "info";

export interface ToastProps {
  message: string;
  type?: ToastType;
  onDismiss?: () => void;
}

export function Toast({ message, type = "info", onDismiss }: ToastProps) {
  const iconName =
    type === "error" ? "error" : type === "success" ? "check_circle" : "info";

  const iconColor =
    type === "error"
      ? "text-danger-text"
      : type === "success"
      ? "text-success-text"
      : "text-accent-strong";

  return (
    <div
      role="status"
      aria-live="polite"
      className="pointer-events-none fixed inset-x-0 bottom-20 z-toast flex justify-center px-4 md:bottom-6"
    >
      <div className="pointer-events-auto flex max-w-[28rem] items-center gap-3 rounded-ui-card border border-hairline-strong bg-surface py-2.5 pl-4 pr-2 shadow-elev-2">
        <Icon name={iconName} size={18} className={`shrink-0 ${iconColor}`} />
        <span className="min-w-0 flex-1 text-ui-callout font-medium leading-snug text-ink break-words">
          {message}
        </span>
        {onDismiss && (
          <IconButton
            icon="close"
            size="sm"
            onClick={onDismiss}
            ariaLabel="Đóng thông báo"
          />
        )}
      </div>
    </div>
  );
}
