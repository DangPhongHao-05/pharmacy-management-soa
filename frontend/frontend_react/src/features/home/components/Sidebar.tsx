import { useEffect } from "react";
import { cn } from "@/lib/cn";
import { Icon, IconButton } from "../../../components/ui";

export type SidebarRoute =
  | "/"
  | "/pos"
  | "/customers"
  | "/medicines"
  | "/imports"
  | "/alerts"
  | "/suppliers"
  | "/employees"
  | "/reports"
  | "/profile"
  | "/settings";

interface SidebarProps {
  currentPath: string;
  isOpen: boolean;
  onCloseMobile: () => void;
  onOpenMobileMenu: () => void;
  onNavigate: (path: SidebarRoute) => void;
  alertCount?: number;
  isManager?: boolean;
}

export function Sidebar({
  currentPath,
  isOpen,
  onCloseMobile,
  onOpenMobileMenu,
  onNavigate,
  alertCount = 0,
  isManager = false,
}: SidebarProps) {
  useEffect(() => {
    if (!isOpen) return;
    const handleKeyDown = (e: KeyboardEvent) => {
      if (e.key === "Escape" && window.innerWidth < 1024) {
        onCloseMobile();
      }
    };
    document.addEventListener("keydown", handleKeyDown);
    return () => document.removeEventListener("keydown", handleKeyDown);
  }, [isOpen, onCloseMobile]);

  const handleNavigate = (path: SidebarRoute) => {
    onNavigate(path);
    if (typeof window !== "undefined" && window.innerWidth < 1024) {
      onCloseMobile();
    }
  };

  const navGroups: Array<{
    title?: string;
    items: Array<{
      path: SidebarRoute;
      label: string;
      icon: string;
      count?: number;
    }>;
  }> = [
    {
      items: [{ path: "/", label: "Tổng quan", icon: "home" }],
    },
    {
      title: "Vận hành",
      items: [
        { path: "/pos", label: "Bán hàng (POS)", icon: "add_shopping_cart" },
        { path: "/customers", label: "Khách hàng & Điểm", icon: "badge" },
        { path: "/medicines", label: "Kho & Thuốc", icon: "science" },
        { path: "/imports", label: "Nhập kho", icon: "inventory_2" },
        {
          path: "/alerts",
          label: "Cảnh báo kho",
          icon: "notifications",
          count: alertCount,
        },
      ],
    },
    {
      title: "Quản trị",
      items: [
        { path: "/suppliers", label: "Nhà cung cấp", icon: "domain" },
        ...(isManager
          ? [
              { path: "/employees" as SidebarRoute, label: "Nhân viên", icon: "group" },
              {
                path: "/reports" as SidebarRoute,
                label: "Thống kê & Báo cáo",
                icon: "analytics",
              },
            ]
          : []),
      ],
    },
  ];

  const renderCount = (count?: number) => {
    if (count === undefined || count <= 0) return null;
    return (
      <span className="shrink-0 rounded bg-ink/[0.06] px-1.5 py-0.5 text-ui-caption font-medium tabular-nums text-ink-2">
        {count}
      </span>
    );
  };

  const mobileTabItems: Array<{
    key: string;
    label: string;
    icon: string;
    badge?: number;
    isActive: boolean;
    onClick: () => void;
  }> = [
    {
      key: "home",
      label: "Tổng quan",
      icon: "home",
      isActive: currentPath === "/",
      onClick: () => onNavigate("/"),
    },
    {
      key: "pos",
      label: "Bán hàng",
      icon: "add_shopping_cart",
      isActive: currentPath === "/pos",
      onClick: () => onNavigate("/pos"),
    },
    {
      key: "medicines",
      label: "Kho thuốc",
      icon: "science",
      isActive: currentPath === "/medicines",
      onClick: () => onNavigate("/medicines"),
    },
    {
      key: "alerts",
      label: "Cảnh báo",
      icon: "notifications",
      badge: alertCount,
      isActive: currentPath === "/alerts",
      onClick: () => onNavigate("/alerts"),
    },
    {
      key: "menu",
      label: "Menu",
      icon: "menu",
      isActive: isOpen,
      onClick: onOpenMobileMenu,
    },
  ];

  return (
    <>
      {isOpen && (
        <div
          className="fixed inset-0 z-nav bg-scrim lg:hidden"
          onClick={onCloseMobile}
          aria-hidden="true"
        />
      )}

      <aside
        aria-label="Thanh điều hướng chính"
        className={cn(
          "fixed inset-y-0 left-0 z-nav flex w-sidebar flex-col border-r border-hairline bg-surface transition-[transform,opacity] duration-base ease-lg-out lg:sticky lg:top-0 lg:h-dvh lg:shrink-0 lg:translate-x-0 lg:opacity-100",
          isOpen
            ? "translate-x-0 opacity-100"
            : "-translate-x-full opacity-0 pointer-events-none lg:hidden"
        )}
      >
        {/* Top Brand */}
        <div className="relative flex h-toolbar shrink-0 items-center justify-between gap-2 border-b border-hairline px-3">
          <button
            type="button"
            onClick={() => handleNavigate("/")}
            className="flex min-w-0 cursor-pointer items-center gap-2 rounded-ui-control px-1.5 py-1 text-left focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-strong"
          >
            <span className="flex size-7 shrink-0 items-center justify-center rounded-ui-control bg-accent-fill text-accent-ink">
              <Icon name="science" size={16} />
            </span>
            <span
              className="truncate text-ui-title-3 font-semibold text-ink"
              translate="no"
            >
              PharmacySOA
            </span>
          </button>

          <div className="lg:hidden">
            <IconButton
              icon="close"
              size="sm"
              onClick={onCloseMobile}
              ariaLabel="Đóng thanh điều hướng"
            />
          </div>
        </div>

        {/* Navigation Body */}
        <div className="flex flex-1 flex-col overflow-y-auto overscroll-contain px-2.5 py-3">
          <div className="space-y-1">
            {navGroups.map((group, gi) => (
              <div key={group.title ?? `nav-grp-${gi}`}>
                {group.title && (
                  <div className="lg-sidebar__section-title">{group.title}</div>
                )}
                <nav className="grid grid-cols-1 gap-0.5">
                  {group.items.map((item) => {
                    const isActive = currentPath === item.path;
                    return (
                      <button
                        key={item.path}
                        type="button"
                        aria-current={isActive ? "page" : undefined}
                        onClick={() => handleNavigate(item.path)}
                        className="lg-sidebar__item w-full cursor-pointer text-left focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-strong"
                      >
                        <Icon name={item.icon} size={18} />
                        <span className="flex-1 truncate">{item.label}</span>
                        {renderCount(item.count)}
                      </button>
                    );
                  })}
                </nav>
              </div>
            ))}
          </div>
        </div>

        {/* Sticky Bottom Account Links */}
        <div className="grid shrink-0 grid-cols-1 gap-0.5 border-t border-hairline p-2.5">
          <button
            type="button"
            aria-current={currentPath === "/profile" ? "page" : undefined}
            onClick={() => handleNavigate("/profile")}
            className="lg-sidebar__item w-full cursor-pointer text-left focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-strong"
          >
            <Icon name="person" size={18} />
            <span className="truncate">Hồ sơ cá nhân</span>
          </button>

          <button
            type="button"
            aria-current={currentPath === "/settings" ? "page" : undefined}
            onClick={() => handleNavigate("/settings")}
            className="lg-sidebar__item w-full cursor-pointer text-left focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-strong"
          >
            <Icon name="settings" size={18} />
            <span className="truncate">Cài đặt hệ thống</span>
          </button>
        </div>
      </aside>

      {/* Mobile Docked Bottom Navigation (< 768px) */}
      <nav className="lg-tabbar" aria-label="Điều hướng nhanh">
        {mobileTabItems.map((item) => (
          <button
            key={item.key}
            type="button"
            aria-current={item.isActive ? "page" : undefined}
            onClick={item.onClick}
            className="lg-tabbar__tab relative cursor-pointer"
          >
            <span className="relative inline-flex">
              <Icon name={item.icon} size={20} />
              {item.badge !== undefined && item.badge > 0 && (
                <span className="absolute -top-1 -right-2 flex h-3.5 min-w-3.5 items-center justify-center rounded-pill bg-accent-fill px-1 text-ui-caption font-semibold tabular-nums text-accent-ink">
                  {item.badge > 99 ? "99+" : item.badge}
                </span>
              )}
            </span>
            <span className="truncate">{item.label}</span>
          </button>
        ))}
      </nav>
    </>
  );
}
