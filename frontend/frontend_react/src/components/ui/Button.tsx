import type React from "react";
import { Button as LGButton, type ButtonProps as LGButtonProps } from "@/components/lg";
import { cn } from "@/lib/cn";
import { Icon } from "./Icon";
import { Spinner } from "./Spinner";

export type ButtonVariant =
  | "filled"
  | "primary"
  | "tonal"
  | "outlined"
  | "text"
  | "danger"
  | "danger-text";

export interface ButtonProps
  extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: ButtonVariant;
  size?: "sm" | "md" | "lg";
  icon?: React.ReactNode;
  trailingIcon?: React.ReactNode;
  loading?: boolean;
  children?: React.ReactNode;
}

const VARIANT_MAP: Record<ButtonVariant, LGButtonProps["variant"]> = {
  filled: "accent",
  primary: "primary",
  tonal: "secondary",
  outlined: "secondary",
  text: "ghost",
  danger: "destructive",
  "danger-text": "ghost",
};

const SIZE_MAP: Record<NonNullable<ButtonProps["size"]>, LGButtonProps["size"]> = {
  sm: "xs",
  md: "ui",
  lg: "md",
};

export function Button({
  variant = "filled",
  size = "md",
  icon,
  trailingIcon,
  loading = false,
  disabled,
  children,
  className = "",
  type = "button",
  ...props
}: ButtonProps) {
  const renderIcon = (iconItem: React.ReactNode) => {
    if (!iconItem) return null;
    if (typeof iconItem === "string") {
      return <Icon name={iconItem} size={size === "sm" ? 14 : 16} />;
    }
    return iconItem;
  };

  return (
    <LGButton
      type={type}
      variant={VARIANT_MAP[variant]}
      size={SIZE_MAP[size]}
      disabled={disabled || loading}
      className={cn(
        variant === "danger-text" && "text-danger-text hover:bg-danger/10",
        className
      )}
      {...props}
    >
      {loading ? (
        <Spinner size="sm" />
      ) : icon ? (
        renderIcon(icon)
      ) : null}

      {children && (
        <span className="leading-none whitespace-nowrap">{children}</span>
      )}

      {!loading && trailingIcon && renderIcon(trailingIcon)}
    </LGButton>
  );
}
