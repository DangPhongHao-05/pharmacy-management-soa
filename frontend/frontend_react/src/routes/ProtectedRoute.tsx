import React from "react";
import { Navigate, Outlet, useLocation } from "react-router";
import { UICard } from "@/components/lg";
import { tokenStorage } from "../utils/TokenStorage";
import { useAuth } from "../features/auth/context/AuthContext";
import { Icon, Spinner } from "../components/ui";

export const ProtectedRoute: React.FC<{ children?: React.ReactNode }> = ({ children }) => {
  const { isInitializing } = useAuth();
  const location = useLocation();

  const hasAnyToken = tokenStorage.hasTokens();

  // Khi truy cập bất cứ trang nào, nếu localStorage không có lưu token nào -> về trang đăng nhập
  if (!hasAnyToken) {
    return <Navigate to="/signin" state={{ from: location }} replace />;
  }

  if (isInitializing) {
    return (
      <div
        className="lg-root flex min-h-dvh flex-col items-center justify-center bg-canvas-subtle px-4 text-ink"
        data-density="product"
      >
        <UICard className="flex flex-col items-center gap-3 px-6 py-5 shadow-elev-1">
          <Icon name="science" size={24} className="text-accent-strong" />
          <div className="flex items-center gap-2 text-ui-body font-medium text-ink-2">
            <Spinner size="sm" className="text-accent-strong" />
            <span>Đang tải thông tin người dùng…</span>
          </div>
        </UICard>
      </div>
    );
  }

  return <>{children ?? <Outlet />}</>;
};
