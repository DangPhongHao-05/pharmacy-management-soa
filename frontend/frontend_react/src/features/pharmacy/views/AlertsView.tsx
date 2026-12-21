import { useCallback, useEffect, useState } from "react";
import { UICard, useToast } from "@/components/lg";
import {
  Badge,
  Button,
  EmptyState,
  FilterChip,
  Icon,
  PageHeader,
  Select,
  Spinner,
} from "@/components/ui";
import { coreApi } from "../api/coreApi";
import type { ExpiryAlertBatch, LowStockAlert } from "../types/pharmacy";
import { formatDate, getErrorMessage } from "../utils/format";

export function AlertsView({
  onCountChange,
}: {
  onCountChange?: (n: number) => void;
}) {
  const pushToast = useToast();
  const [expiring, setExpiring] = useState<ExpiryAlertBatch[]>([]);
  const [lowStock, setLowStock] = useState<LowStockAlert[]>([]);
  const [expiringDays, setExpiringDays] = useState(90);
  const [threshold, setThreshold] = useState(50);
  const [filter, setFilter] = useState<"all" | "expiring" | "low">("all");
  const [loading, setLoading] = useState(true);

  const load = useCallback(async () => {
    setLoading(true);
    try {
      const [exp, low] = await Promise.all([
        coreApi.getExpiringAlerts(expiringDays),
        coreApi.getLowStockAlerts(threshold),
      ]);
      setExpiring(exp);
      setLowStock(low);
      onCountChange?.(exp.length + low.length);
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không tải được cảnh báo kho"),
        tone: "danger",
      });
    } finally {
      setLoading(false);
    }
  }, [expiringDays, threshold, onCountChange, pushToast]);

  useEffect(() => {
    const id = window.setTimeout(() => void load(), 0);
    return () => window.clearTimeout(id);
  }, [load]);

  const showExp = filter === "all" || filter === "expiring";
  const showLow = filter === "all" || filter === "low";
  const isEmpty =
    (showExp ? expiring.length : 0) + (showLow ? lowStock.length : 0) === 0;

  return (
    <div className="space-y-5">
      <PageHeader
        title="Cảnh báo kho"
        description="Theo dõi các lô thuốc sắp hết hạn dùng (FEFO) và mặt hàng tồn kho thấp"
        actions={
          <Button
            variant="outlined"
            size="sm"
            icon="refresh"
            onClick={load}
            loading={loading}
          >
            Làm mới
          </Button>
        }
      />

      {/* Flat Filter Toolbar */}
      <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
        <div className="flex flex-wrap items-center gap-1.5">
          <FilterChip
            label={`Tất cả (${expiring.length + lowStock.length})`}
            selected={filter === "all"}
            onClick={() => setFilter("all")}
          />
          <FilterChip
            label={`Hạn dùng (${expiring.length})`}
            selected={filter === "expiring"}
            onClick={() => setFilter("expiring")}
          />
          <FilterChip
            label={`Tồn thấp (${lowStock.length})`}
            selected={filter === "low"}
            onClick={() => setFilter("low")}
          />
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <Select
            size="sm"
            inlineLabel="Cảnh báo trước:"
            aria-label="Khoảng thời gian cảnh báo hạn dùng"
            value={String(expiringDays)}
            onChange={(e) => setExpiringDays(Number(e.target.value))}
            options={[
              { value: "30", label: "30 ngày" },
              { value: "60", label: "60 ngày" },
              { value: "90", label: "90 ngày" },
              { value: "180", label: "180 ngày" },
            ]}
          />
          <Select
            size="sm"
            inlineLabel="Ngưỡng tồn:"
            aria-label="Ngưỡng cảnh báo tồn kho thấp"
            value={String(threshold)}
            onChange={(e) => setThreshold(Number(e.target.value))}
            options={[
              { value: "20", label: "< 20" },
              { value: "50", label: "< 50" },
              { value: "100", label: "< 100" },
            ]}
          />
        </div>
      </div>

      <UICard padded={false}>
        {loading ? (
          <div className="flex flex-col items-center justify-center space-y-3 py-16 text-ink-2">
            <Spinner size="lg" className="text-accent-strong" />
            <p className="text-ui-body font-medium">
              Đang tải cảnh báo kho…
            </p>
          </div>
        ) : isEmpty ? (
          <EmptyState
            icon="check_circle"
            title="Không có cảnh báo nào"
            description="Tất cả lô thuốc hiện đang trong ngưỡng an toàn."
          />
        ) : (
          <ul className="divide-y divide-hairline">
            {showExp &&
              expiring.map((b) => {
                const expired =
                  b.alertLevel === "EXPIRED" || b.daysUntilExpiry <= 0;
                return (
                  <li
                    key={`exp-${b.batchId}`}
                    className="flex items-start gap-3 px-card-ui py-3.5"
                  >
                    <Icon
                      name={expired ? "error" : "warning"}
                      size={18}
                      className={
                        expired
                          ? "mt-0.5 text-danger-text"
                          : "mt-0.5 text-warning-text"
                      }
                    />
                    <div className="min-w-0 flex-1">
                      <div className="flex flex-wrap items-center gap-2">
                        <p className="text-ui-headline text-ink">
                          {expired ? "Lô đã hết hạn" : "Lô sắp hết hạn"}:{" "}
                          {b.medicineName}
                        </p>
                        <Badge tone={expired ? "danger" : "warning"}>
                          {expired
                            ? `Quá hạn ${Math.abs(b.daysUntilExpiry)} ngày`
                            : `Còn ${b.daysUntilExpiry} ngày`}
                        </Badge>
                      </div>
                      <p className="mt-0.5 text-ui-callout tabular-nums text-ink-2">
                        Số lô {b.batchNumber} · Tồn {b.quantity} {b.baseUnit} ·
                        HSD {formatDate(b.expiryDate)}
                      </p>
                    </div>
                  </li>
                );
              })}

            {showLow &&
              lowStock.map((item) => (
                <li
                  key={`low-${item.medicineId}`}
                  className="flex items-start gap-3 px-card-ui py-3.5"
                >
                  <Icon
                    name="inventory_2"
                    size={18}
                    className="mt-0.5 text-accent-strong"
                  />
                  <div className="min-w-0 flex-1">
                    <div className="flex flex-wrap items-center gap-2">
                      <p className="text-ui-headline text-ink">
                        Tồn kho thấp: {item.medicineName}
                      </p>
                      <Badge tone="info">Tồn thấp</Badge>
                    </div>
                    <p className="mt-0.5 text-ui-callout tabular-nums text-ink-2">
                      Khả dụng: {item.availableQuantity} {item.baseUnit}{" "}
                      (Ngưỡng tối thiểu: {item.threshold})
                    </p>
                  </div>
                </li>
              ))}
          </ul>
        )}
      </UICard>
    </div>
  );
}
