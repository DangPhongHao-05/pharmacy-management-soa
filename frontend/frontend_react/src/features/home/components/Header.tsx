import { useState, useRef, useEffect, Fragment } from "react";
import { useTheme } from "../../../hooks/useTheme";
import type { UserProfile } from "../../auth/types/AuthType";
import type {
  ExpiryAlertBatch,
  LowStockAlert,
} from "../../pharmacy/types/pharmacy";
import { formatDate } from "../../pharmacy/utils/format";
import { Avatar, Badge, Icon } from "../../../components/ui";
import { ToolbarButton as LGToolbarButton } from "@/components/lg";

export interface BreadcrumbSegment {
  label: string;
  onClick?: () => void;
}

interface HeaderProps {
  user: UserProfile | null;
  onLogout: () => void;
  onToggleSidebar: () => void;
  isSidebarOpen: boolean;
  breadcrumbs: BreadcrumbSegment[];
  onOpenCommandPalette: () => void;
  onNavigate: (path: string) => void;
  expiringAlerts: ExpiryAlertBatch[];
  lowStockAlerts: LowStockAlert[];
  onRefreshAlerts?: () => void;
}

export function Header({
  user,
  onLogout,
  onToggleSidebar,
  isSidebarOpen,
  breadcrumbs,
  onOpenCommandPalette,
  onNavigate,
  expiringAlerts,
  lowStockAlerts,
  onRefreshAlerts,
}: HeaderProps) {
  const { isDark, toggleTheme } = useTheme();
  const [scrolled, setScrolled] = useState(false);
  const [showAddMenu, setShowAddMenu] = useState(false);
  const [showUserMenu, setShowUserMenu] = useState(false);
  const [showNotifications, setShowNotifications] = useState(false);

  const addMenuRef = useRef<HTMLDivElement>(null);
  const userMenuRef = useRef<HTMLDivElement>(null);
  const notifRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const onScroll = () => setScrolled(window.scrollY > 4);
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => window.removeEventListener("scroll", onScroll);
  }, []);

  useEffect(() => {
    const handleClickOutside = (event: MouseEvent) => {
      const target = event.target as Node;
      if (addMenuRef.current && !addMenuRef.current.contains(target)) {
        setShowAddMenu(false);
      }
      if (userMenuRef.current && !userMenuRef.current.contains(target)) {
        setShowUserMenu(false);
      }
      if (notifRef.current && !notifRef.current.contains(target)) {
        setShowNotifications(false);
      }
    };

    const handleKeyDown = (event: KeyboardEvent) => {
      if (event.key === "Escape") {
        setShowAddMenu(false);
        setShowUserMenu(false);
        setShowNotifications(false);
      }
    };

    document.addEventListener("mousedown", handleClickOutside);
    document.addEventListener("keydown", handleKeyDown);
    return () => {
      document.removeEventListener("mousedown", handleClickOutside);
      document.removeEventListener("keydown", handleKeyDown);
    };
  }, []);

  const displayName = user?.display_name || user?.username || "Dược sĩ";
  const alertCount = expiringAlerts.length + lowStockAlerts.length;
  const roleLabel =
    (user?.role || "").toUpperCase() === "MANAGER"
      ? "Quản lý"
      : (user?.role || "").toUpperCase() === "ADMIN"
      ? "Quản trị viên"
      : "Nhân viên";

  return (
    <header
      className="lg-toolbar justify-between gap-3"
      data-scrolled={scrolled ? "" : undefined}
    >
      {/* Leading: Sidebar Toggle + Contextual Breadcrumbs */}
      <div className="flex min-w-0 flex-1 items-center gap-2">
        <LGToolbarButton
          onClick={onToggleSidebar}
          aria-expanded={isSidebarOpen}
          aria-label={
            isSidebarOpen ? "Thu gọn thanh điều hướng" : "Mở thanh điều hướng"
          }
          className="lg-hit cursor-pointer"
        >
          <Icon name="menu" size={18} />
        </LGToolbarButton>

        <nav
          aria-label="Vị trí hiện tại"
          className="flex min-w-0 items-center gap-1 text-ui-callout"
        >
          {breadcrumbs.map((seg, idx) => {
            const isLast = idx === breadcrumbs.length - 1;
            return (
              <Fragment key={`${seg.label}-${idx}`}>
                {idx > 0 && (
                  <Icon
                    name="chevron_right"
                    size={13}
                    className="shrink-0 text-ink-3"
                  />
                )}
                {seg.onClick && !isLast ? (
                  <button
                    type="button"
                    onClick={seg.onClick}
                    className="max-w-xs cursor-pointer truncate rounded px-1.5 py-0.5 font-medium text-ink-2 transition-colors hover:bg-ink/[0.05] hover:text-ink"
                  >
                    {seg.label}
                  </button>
                ) : (
                  <span
                    className={
                      isLast
                        ? "max-w-xs truncate px-1 font-semibold text-ink"
                        : "max-w-xs truncate px-1 text-ink-2"
                    }
                  >
                    {seg.label}
                  </span>
                )}
              </Fragment>
            );
          })}
        </nav>
      </div>

      {/* Trailing: Command Palette + Quick POS + Quick Add + Alerts + Theme + Account */}
      <div className="flex shrink-0 items-center gap-1.5 sm:gap-2">
        {/* Command Palette Trigger */}
        <button
          type="button"
          onClick={onOpenCommandPalette}
          aria-label="Mở bảng tìm kiếm nhanh"
          className="hidden h-8 w-52 cursor-pointer items-center justify-between gap-2 rounded-ui-control border border-hairline-strong bg-canvas-subtle px-2.5 text-ui-callout text-ink-2 transition-colors hover:bg-ink/[0.05] hover:text-ink focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-strong md:flex lg:w-64"
        >
          <span className="flex items-center gap-2 truncate">
            <Icon name="search" size={15} className="shrink-0 text-ink-3" />
            <span className="truncate">Tìm nhanh…</span>
          </span>
          <kbd className="rounded border border-hairline bg-surface px-1.5 py-0.5 font-mono text-ui-caption text-ink-3">
            Ctrl K
          </kbd>
        </button>

        <div className="md:hidden">
          <LGToolbarButton
            onClick={onOpenCommandPalette}
            aria-label="Tìm nhanh"
            className="lg-hit cursor-pointer"
          >
            <Icon name="search" size={18} />
          </LGToolbarButton>
        </div>

        {/* Quick POS Action Trigger */}
        <button
          type="button"
          onClick={() => onNavigate("/pos")}
          aria-label="Mở bán hàng POS"
          title="Mở bán hàng POS"
          className="lg-hit inline-flex h-8 cursor-pointer items-center gap-1.5 rounded-ui-control border border-hairline-strong bg-surface px-2.5 text-ui-callout font-medium text-ink transition-colors hover:bg-ink/[0.04] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-strong"
        >
          <Icon name="add_shopping_cart" size={16} className="text-ink-2" />
          <span className="hidden sm:inline">Bán hàng</span>
        </button>

        {/* Utility Toolbar Actions */}
        <div className="flex items-center gap-0.5">
          {/* Quick Add Menu */}
          <div className="relative" ref={addMenuRef}>
            <LGToolbarButton
              onClick={() => {
                setShowUserMenu(false);
                setShowNotifications(false);
                setShowAddMenu((prev) => !prev);
              }}
              aria-haspopup="menu"
              aria-expanded={showAddMenu}
              aria-label="Thao tác nhanh"
              pressed={showAddMenu}
              className="lg-hit cursor-pointer"
            >
              <Icon name="add" size={18} />
            </LGToolbarButton>

            {showAddMenu && (
              <div
                role="menu"
                aria-label="Thao tác nhanh"
                className="lg-menu absolute right-0 top-full z-popover mt-2 w-56 rounded-ui-card border border-hairline-strong bg-surface shadow-elev-2"
              >
                <button
                  type="button"
                  role="menuitem"
                  onClick={() => {
                    setShowAddMenu(false);
                    onNavigate("/pos");
                  }}
                  className="lg-menu__item cursor-pointer"
                >
                  <Icon name="add_shopping_cart" size={17} />
                  <span>Tạo đơn bán (POS)</span>
                </button>
                <button
                  type="button"
                  role="menuitem"
                  onClick={() => {
                    setShowAddMenu(false);
                    onNavigate("/imports");
                  }}
                  className="lg-menu__item cursor-pointer"
                >
                  <Icon name="inventory_2" size={17} />
                  <span>Lập phiếu nhập kho</span>
                </button>
                <button
                  type="button"
                  role="menuitem"
                  onClick={() => {
                    setShowAddMenu(false);
                    onNavigate("/medicines");
                  }}
                  className="lg-menu__item cursor-pointer"
                >
                  <Icon name="science" size={17} />
                  <span>Kho & Danh mục thuốc</span>
                </button>
                <button
                  type="button"
                  role="menuitem"
                  onClick={() => {
                    setShowAddMenu(false);
                    onNavigate("/suppliers");
                  }}
                  className="lg-menu__item cursor-pointer"
                >
                  <Icon name="domain" size={17} />
                  <span>Nhà cung cấp</span>
                </button>
              </div>
            )}
          </div>

          {/* Alerts / Notifications Bell */}
          <div className="relative" ref={notifRef}>
            <LGToolbarButton
              onClick={() => {
                setShowAddMenu(false);
                setShowUserMenu(false);
                setShowNotifications((prev) => {
                  const next = !prev;
                  if (next) onRefreshAlerts?.();
                  return next;
                });
              }}
              aria-label="Cảnh báo kho"
              pressed={showNotifications}
              className="lg-hit relative cursor-pointer"
            >
              <Icon name="notifications" size={18} />
              {alertCount > 0 && (
                <span
                  aria-hidden="true"
                  className="pointer-events-none absolute top-1.5 right-1.5 size-2 rounded-pill bg-accent-fill"
                />
              )}
            </LGToolbarButton>

            {showNotifications && (
              <div className="absolute right-0 top-full z-popover mt-2 w-80 rounded-ui-card border border-hairline-strong bg-surface p-2 shadow-elev-2 sm:w-96">
                <div className="flex items-center justify-between border-b border-hairline px-2.5 py-2">
                  <span className="text-ui-headline text-ink">
                    Cảnh báo kho
                    {alertCount > 0 && (
                      <span className="ml-1.5 text-ui-subhead tabular-nums text-ink-2">
                        ({alertCount})
                      </span>
                    )}
                  </span>
                  <button
                    type="button"
                    onClick={() => {
                      setShowNotifications(false);
                      onNavigate("/alerts");
                    }}
                    className="cursor-pointer text-ui-subhead font-medium text-accent-strong hover:underline"
                  >
                    Xem tất cả
                  </button>
                </div>

                <div className="max-h-80 divide-y divide-hairline overflow-y-auto">
                  {alertCount > 0 ? (
                    <>
                      {expiringAlerts.slice(0, 6).map((b) => {
                        const expired =
                          b.alertLevel === "EXPIRED" || b.daysUntilExpiry <= 0;
                        return (
                          <button
                            key={`exp-${b.batchId}`}
                            type="button"
                            onClick={() => {
                              setShowNotifications(false);
                              onNavigate("/alerts");
                            }}
                            className="w-full cursor-pointer rounded-ui-control bg-accent/[0.04] px-2.5 py-2.5 text-left transition-colors hover:bg-ink/[0.04]"
                          >
                            <div className="flex items-start gap-2">
                              <span
                                className={
                                  expired
                                    ? "mt-1.5 size-1.5 shrink-0 rounded-pill bg-danger"
                                    : "mt-1.5 size-1.5 shrink-0 rounded-pill bg-warning"
                                }
                              />
                              <div className="min-w-0 flex-1">
                                <p className="truncate text-ui-callout font-medium leading-snug text-ink">
                                  {expired ? "Hết hạn" : "Sắp hết hạn"}:{" "}
                                  {b.medicineName}
                                </p>
                                <p className="mt-0.5 text-ui-caption tabular-nums text-ink-2">
                                  Lô {b.batchNumber} · HSD{" "}
                                  {formatDate(b.expiryDate)}
                                </p>
                              </div>
                            </div>
                          </button>
                        );
                      })}
                      {lowStockAlerts.slice(0, 6).map((item) => (
                        <button
                          key={`low-${item.medicineId}`}
                          type="button"
                          onClick={() => {
                            setShowNotifications(false);
                            onNavigate("/alerts");
                          }}
                          className="w-full cursor-pointer rounded-ui-control px-2.5 py-2.5 text-left transition-colors hover:bg-ink/[0.04]"
                        >
                          <div className="flex items-start gap-2">
                            <span className="mt-1.5 size-1.5 shrink-0 rounded-pill bg-accent-strong" />
                            <div className="min-w-0 flex-1">
                              <p className="truncate text-ui-callout font-medium leading-snug text-ink">
                                Tồn kho thấp: {item.medicineName}
                              </p>
                              <p className="mt-0.5 text-ui-caption tabular-nums text-ink-2">
                                Khả dụng: {item.availableQuantity}{" "}
                                {item.baseUnit} (Ngưỡng: {item.threshold})
                              </p>
                            </div>
                          </div>
                        </button>
                      ))}
                    </>
                  ) : (
                    <div className="py-8 text-center text-ui-callout text-ink-2">
                      Không có cảnh báo tồn kho hay hạn dùng.
                    </div>
                  )}
                </div>
              </div>
            )}
          </div>

          <LGToolbarButton
            onClick={toggleTheme}
            aria-label={
              isDark ? "Chuyển sang giao diện sáng" : "Chuyển sang giao diện tối"
            }
            title={isDark ? "Giao diện sáng" : "Giao diện tối"}
            className="lg-hit cursor-pointer"
          >
            <Icon name={isDark ? "sun" : "moon"} size={18} />
          </LGToolbarButton>
        </div>

        {/* User Profile Menu */}
        <div className="relative" ref={userMenuRef}>
          <button
            type="button"
            onClick={() => {
              setShowAddMenu(false);
              setShowNotifications(false);
              setShowUserMenu((prev) => !prev);
            }}
            aria-haspopup="menu"
            aria-expanded={showUserMenu}
            aria-label="Mở menu tài khoản người dùng"
            className="lg-hit flex cursor-pointer items-center gap-2 rounded-ui-control p-1 pr-2 transition-colors duration-fast hover:bg-ink/[0.05] focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-accent-strong"
          >
            <Avatar src={user?.avatar_url} name={displayName} size="sm" />
            <span className="hidden max-w-xs truncate text-ui-subhead font-medium text-ink lg:block">
              {displayName}
            </span>
            <Icon
              name="expand_more"
              size={14}
              className="hidden text-ink-3 lg:block"
            />
          </button>

          {showUserMenu && (
            <div
              role="menu"
              aria-label="Tài khoản người dùng"
              className="lg-menu absolute right-0 top-full z-popover mt-2 w-68 rounded-ui-card border border-hairline-strong bg-surface p-1.5 shadow-elev-2"
            >
              <div className="flex items-center gap-3 border-b border-hairline px-2 py-2.5">
                <Avatar src={user?.avatar_url} name={displayName} size="lg" />
                <div className="min-w-0 flex-1">
                  <p className="truncate text-ui-headline text-ink">
                    {displayName}
                  </p>
                  <p className="truncate text-ui-caption text-ink-2">
                    {user?.email || `@${user?.username || "user"}`}
                  </p>
                  <div className="mt-1">
                    <Badge tone="neutral">{roleLabel}</Badge>
                  </div>
                </div>
              </div>

              <div className="pt-1.5">
                <button
                  type="button"
                  role="menuitem"
                  onClick={() => {
                    setShowUserMenu(false);
                    onNavigate("/profile");
                  }}
                  className="lg-menu__item cursor-pointer"
                >
                  <Icon name="person" size={17} />
                  <span>Hồ sơ cá nhân</span>
                </button>
                <button
                  type="button"
                  role="menuitem"
                  onClick={() => {
                    setShowUserMenu(false);
                    onNavigate("/settings");
                  }}
                  className="lg-menu__item cursor-pointer"
                >
                  <Icon name="settings" size={17} />
                  <span>Cài đặt hệ thống</span>
                </button>
              </div>

              <div className="lg-menu__sep" role="separator" />

              <button
                type="button"
                role="menuitem"
                data-destructive=""
                onClick={() => {
                  setShowUserMenu(false);
                  onLogout();
                }}
                className="lg-menu__item cursor-pointer"
              >
                <Icon name="logout" size={17} />
                <span>Đăng xuất</span>
              </button>
            </div>
          )}
        </div>
      </div>
    </header>
  );
}
