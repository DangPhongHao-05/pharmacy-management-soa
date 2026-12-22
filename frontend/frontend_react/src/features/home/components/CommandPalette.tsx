import { useEffect, useMemo, useRef, useState } from "react";
import { cn } from "@/lib/cn";
import { Icon } from "../../../components/ui";

interface CommandItem {
  id: string;
  group: "actions" | "navigation";
  label: string;
  description?: string;
  icon: string;
  badge?: string;
  onSelect: () => void;
}

interface CommandPaletteProps {
  isOpen: boolean;
  onClose: () => void;
  onNavigate: (path: string) => void;
  isDark: boolean;
  onToggleTheme: () => void;
  alertCount?: number;
  isManager?: boolean;
}

const GROUP_LABELS: Record<CommandItem["group"], string> = {
  actions: "Thao tác nhanh",
  navigation: "Điều hướng",
};

export function CommandPalette({
  isOpen,
  onClose,
  onNavigate,
  isDark,
  onToggleTheme,
  alertCount = 0,
  isManager = false,
}: CommandPaletteProps) {
  const [query, setQuery] = useState("");
  const [activeIndex, setActiveIndex] = useState(0);
  const inputRef = useRef<HTMLInputElement>(null);

  const items: CommandItem[] = useMemo(() => {
    const actionItems: CommandItem[] = [
      {
        id: "act-pos",
        group: "actions",
        label: "Tạo đơn bán hàng (POS)",
        description: "Chọn lô FEFO, lập giỏ hàng và thu tiền / VietQR",
        icon: "add_shopping_cart",
        onSelect: () => onNavigate("/pos"),
      },
      {
        id: "act-import",
        group: "actions",
        label: "Lập phiếu nhập kho",
        description: "Tạo phiếu nhập theo nhà cung cấp và lô thuốc",
        icon: "inventory_2",
        onSelect: () => onNavigate("/imports"),
      },
      {
        id: "act-alerts",
        group: "actions",
        label: "Xem cảnh báo kho",
        description: "Kiểm tra lô sắp hết hạn và thuốc tồn kho thấp",
        icon: "notifications",
        badge: alertCount > 0 ? String(alertCount) : undefined,
        onSelect: () => onNavigate("/alerts"),
      },
      {
        id: "act-theme",
        group: "actions",
        label: isDark
          ? "Chuyển sang giao diện sáng"
          : "Chuyển sang giao diện tối",
        description: "Thay đổi chế độ màu toàn hệ thống",
        icon: isDark ? "sun" : "moon",
        onSelect: onToggleTheme,
      },
    ];

    const navItems: CommandItem[] = [
      {
        id: "nav-home",
        group: "navigation",
        label: "Tổng quan",
        description: "Bảng điều khiển doanh thu và tình trạng tồn kho",
        icon: "home",
        onSelect: () => onNavigate("/"),
      },
      {
        id: "nav-pos",
        group: "navigation",
        label: "Bán hàng (POS)",
        description: "Quầy bán lẻ và lịch sử hóa đơn",
        icon: "add_shopping_cart",
        onSelect: () => onNavigate("/pos"),
      },
      {
        id: "nav-customers",
        group: "navigation",
        label: "Khách hàng & Điểm",
        description: "Hội viên, liên kết Zalo Bot, đổi và điều chỉnh điểm",
        icon: "badge",
        onSelect: () => onNavigate("/customers"),
      },
      {
        id: "nav-medicines",
        group: "navigation",
        label: "Kho & Thuốc",
        description: "Danh mục thuốc, lô hàng, quy đổi đơn vị và thẻ kho",
        icon: "science",
        onSelect: () => onNavigate("/medicines"),
      },
      {
        id: "nav-imports",
        group: "navigation",
        label: "Nhập kho",
        description: "Quản lý phiếu nhập kho nháp và đã xác nhận",
        icon: "inventory_2",
        onSelect: () => onNavigate("/imports"),
      },
      {
        id: "nav-alerts",
        group: "navigation",
        label: "Cảnh báo kho",
        description: "Theo dõi hạn sử dụng và ngưỡng tồn tối thiểu",
        icon: "notifications",
        onSelect: () => onNavigate("/alerts"),
      },
      {
        id: "nav-suppliers",
        group: "navigation",
        label: "Nhà cung cấp",
        description: "Danh bạ và thông tin liên hệ nhà cung cấp",
        icon: "domain",
        onSelect: () => onNavigate("/suppliers"),
      },
      ...(isManager
        ? [
            {
              id: "nav-employees",
              group: "navigation" as const,
              label: "Nhân viên",
              description: "Quản lý tài khoản và phân quyền nhân sự",
              icon: "group",
              onSelect: () => onNavigate("/employees"),
            },
            {
              id: "nav-reports",
              group: "navigation" as const,
              label: "Thống kê & Báo cáo",
              description: "Doanh thu theo ngày, thuốc bán chạy và tồn kho",
              icon: "analytics",
              onSelect: () => onNavigate("/reports"),
            },
          ]
        : []),
      {
        id: "nav-profile",
        group: "navigation",
        label: "Hồ sơ cá nhân",
        description: "Cập nhật tên, email và mật khẩu",
        icon: "person",
        onSelect: () => onNavigate("/profile"),
      },
      {
        id: "nav-settings",
        group: "navigation",
        label: "Cài đặt hệ thống",
        description: "Giao diện, thông tin nhà thuốc và trạng thái dịch vụ SOA",
        icon: "settings",
        onSelect: () => onNavigate("/settings"),
      },
    ];

    return [...actionItems, ...navItems];
  }, [isDark, alertCount, isManager, onNavigate, onToggleTheme]);

  const filteredItems = useMemo(() => {
    const q = query.trim().toLowerCase();
    if (!q) return items;
    return items.filter(
      (item) =>
        item.label.toLowerCase().includes(q) ||
        (item.description && item.description.toLowerCase().includes(q)) ||
        (item.badge && item.badge.toLowerCase().includes(q))
    );
  }, [items, query]);

  const safeActiveIndex =
    filteredItems.length === 0
      ? -1
      : Math.min(activeIndex, filteredItems.length - 1);

  useEffect(() => {
    if (!isOpen) return;
    const timer = window.setTimeout(() => {
      inputRef.current?.focus();
    }, 10);
    return () => window.clearTimeout(timer);
  }, [isOpen]);

  useEffect(() => {
    if (!isOpen) return;
    const handleKeyDown = (e: KeyboardEvent) => {
      if (e.key === "Escape") {
        e.preventDefault();
        onClose();
      } else if (e.key === "ArrowDown") {
        e.preventDefault();
        if (filteredItems.length > 0) {
          setActiveIndex((prev) => (prev + 1) % filteredItems.length);
        }
      } else if (e.key === "ArrowUp") {
        e.preventDefault();
        if (filteredItems.length > 0) {
          setActiveIndex(
            (prev) => (prev - 1 + filteredItems.length) % filteredItems.length
          );
        }
      } else if (e.key === "Enter" && safeActiveIndex >= 0) {
        e.preventDefault();
        const chosen = filteredItems[safeActiveIndex];
        if (chosen) {
          onClose();
          chosen.onSelect();
        }
      }
    };
    window.addEventListener("keydown", handleKeyDown);
    return () => window.removeEventListener("keydown", handleKeyDown);
  }, [isOpen, filteredItems, safeActiveIndex, onClose]);

  if (!isOpen) return null;

  const grouped = (["actions", "navigation"] as const)
    .map((groupKey) => ({
      group: groupKey,
      label: GROUP_LABELS[groupKey],
      items: filteredItems.filter((item) => item.group === groupKey),
    }))
    .filter((g) => g.items.length > 0);

  let runningIndex = -1;

  return (
    <div
      className="lg-root fixed inset-0 z-modal flex items-start justify-center bg-scrim px-4 pt-[12vh] overscroll-contain"
      data-density="product"
      onMouseDown={(e) => {
        if (e.target === e.currentTarget) {
          onClose();
        }
      }}
      role="dialog"
      aria-modal="true"
      aria-label="Tìm kiếm và điều hướng nhanh"
    >
      <div className="w-full max-w-lg overflow-hidden rounded-ui-window border border-hairline-strong bg-surface shadow-elev-3">
        <div className="flex items-center gap-2.5 border-b border-hairline px-4 py-3">
          <Icon name="search" size={18} className="shrink-0 text-ink-3" />
          <input
            ref={inputRef}
            type="text"
            value={query}
            onChange={(e) => {
              setQuery(e.target.value);
              setActiveIndex(0);
            }}
            placeholder="Tìm chức năng, chuyển trang hoặc thao tác nhanh…"
            aria-label="Tìm kiếm nhanh"
            className="w-full bg-transparent text-ui-body text-ink placeholder:text-ink-3 focus:outline-none"
          />
          {query && (
            <button
              type="button"
              onClick={() => {
                setQuery("");
                setActiveIndex(0);
                inputRef.current?.focus();
              }}
              className="cursor-pointer rounded-ui-control px-1.5 py-0.5 text-ui-caption text-ink-2 hover:bg-ink/[0.06]"
            >
              Xóa
            </button>
          )}
          <kbd className="hidden rounded border border-hairline bg-canvas-subtle px-1.5 py-0.5 font-mono text-ui-caption text-ink-3 sm:inline-block">
            Esc
          </kbd>
        </div>

        <div className="max-h-[55vh] overflow-y-auto p-2">
          {grouped.length === 0 ? (
            <div className="py-10 text-center text-ui-callout text-ink-2">
              Không tìm thấy kết quả phù hợp cho &ldquo;{query}&rdquo;.
            </div>
          ) : (
            <div className="space-y-3">
              {grouped.map((section) => (
                <div key={section.group}>
                  <div className="px-2.5 pb-1 text-ui-caption font-semibold uppercase tracking-wider text-ink-3">
                    {section.label}
                  </div>
                  <div className="space-y-0.5">
                    {section.items.map((item) => {
                      runningIndex += 1;
                      const isActive = runningIndex === safeActiveIndex;
                      const currentIdx = runningIndex;
                      return (
                        <button
                          key={item.id}
                          type="button"
                          onMouseEnter={() => setActiveIndex(currentIdx)}
                          onClick={() => {
                            onClose();
                            item.onSelect();
                          }}
                          className={cn(
                            "flex w-full cursor-pointer items-center gap-3 rounded-ui-control px-2.5 py-2 text-left transition-colors duration-fast",
                            isActive
                              ? "bg-accent/[0.1] text-ink"
                              : "text-ink hover:bg-ink/[0.04]"
                          )}
                        >
                          <Icon
                            name={item.icon}
                            size={17}
                            className={
                              isActive
                                ? "shrink-0 text-accent-strong"
                                : "shrink-0 text-ink-2"
                            }
                          />
                          <div className="min-w-0 flex-1">
                            <div className="truncate text-ui-body font-medium text-ink">
                              {item.label}
                            </div>
                            {item.description && (
                              <div className="truncate text-ui-caption text-ink-2">
                                {item.description}
                              </div>
                            )}
                          </div>
                          {item.badge && (
                            <span className="shrink-0 rounded border border-hairline bg-canvas-subtle px-1.5 py-0.5 font-mono text-ui-caption text-ink-2">
                              {item.badge}
                            </span>
                          )}
                        </button>
                      );
                    })}
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>

        <div className="flex items-center justify-between border-t border-hairline bg-canvas-subtle px-4 py-2 text-ui-caption text-ink-3">
          <span>↑↓ Di chuyển · ↵ Chọn</span>
          <span>Esc Đóng</span>
        </div>
      </div>
    </div>
  );
}
