import { useCallback, useEffect, useRef, useState } from "react";
import { SegmentedControl, UICard, useToast } from "@/components/lg";
import {
  Badge,
  Button,
  ConfirmDialog,
  Drawer,
  EmptyState,
  IconButton,
  Modal,
  PageHeader,
  Select,
  Spinner,
  TextField,
} from "@/components/ui";
import { useAuth } from "@/features/auth/context/AuthContext";
import { isManagerRole } from "@/features/auth/utils/roles";
import { coreApi } from "../api/coreApi";
import type {
  ImportReceipt,
  MedicineCatalog,
  MedicineUnit,
  Supplier,
} from "../types/pharmacy";
import {
  formatDate,
  formatDateTime,
  formatVnd,
  getErrorMessage,
  toDateInputValue,
} from "../utils/format";

interface DraftLine {
  medicineId: string;
  batchNumber: string;
  expiryDate: string;
  unitName: string;
  conversionFactor: number;
  quantity: string;
  importPrice: string;
}

export function ImportsView() {
  const pushToast = useToast();
  const { user } = useAuth();
  const isManager = isManagerRole(user?.role);
  const [receipts, setReceipts] = useState<ImportReceipt[]>([]);
  const [suppliers, setSuppliers] = useState<Supplier[]>([]);
  const [medicines, setMedicines] = useState<MedicineCatalog[]>([]);
  const [statusFilter, setStatusFilter] = useState("");
  const [supplierFilter, setSupplierFilter] = useState("");
  const [loading, setLoading] = useState(true);

  // Create/Edit modal
  const [formOpen, setFormOpen] = useState(false);
  const [editingId, setEditingId] = useState<number | null>(null);
  const [formSupplierId, setFormSupplierId] = useState("");
  const [lines, setLines] = useState<DraftLine[]>([]);
  const [unitsByMed, setUnitsByMed] = useState<Record<number, MedicineUnit[]>>(
    {}
  );
  const fetchedUnitIdsRef = useRef<Set<number>>(new Set());
  const [formBusy, setFormBusy] = useState(false);

  const loadUnitsForMedicine = useCallback(async (medicineId: number) => {
    if (!medicineId || fetchedUnitIdsRef.current.has(medicineId)) return;
    fetchedUnitIdsRef.current.add(medicineId);
    const units = await coreApi.getUnitConversions(medicineId).catch(() => []);
    setUnitsByMed((prev) => ({ ...prev, [medicineId]: units }));
  }, []);

  // Detail drawer
  const [detail, setDetail] = useState<ImportReceipt | null>(null);
  const [confirmTarget, setConfirmTarget] = useState<ImportReceipt | null>(
    null
  );
  const [deleteTarget, setDeleteTarget] = useState<ImportReceipt | null>(null);
  const [actionBusy, setActionBusy] = useState(false);

  const load = useCallback(async () => {
    setLoading(true);
    try {
      const [recs, sups, meds] = await Promise.all([
        coreApi.getImportReceipts({
          status: statusFilter || undefined,
          supplierId: supplierFilter ? Number(supplierFilter) : undefined,
        }),
        coreApi.getSuppliers(),
        coreApi.getMedicines(),
      ]);
      setReceipts(recs);
      setSuppliers(sups);
      setMedicines(meds);
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không tải được phiếu nhập kho"),
        tone: "danger",
      });
    } finally {
      setLoading(false);
    }
  }, [statusFilter, supplierFilter, pushToast]);

  useEffect(() => {
    const id = window.setTimeout(() => void load(), 0);
    return () => window.clearTimeout(id);
  }, [load]);

  const defaultBatch = () => {
    const now = new Date();
    return `LOT-${now.getFullYear()}${String(now.getMonth() + 1).padStart(
      2,
      "0"
    )}`;
  };

  const defaultExpiry = () => {
    const d = new Date();
    d.setFullYear(d.getFullYear() + 1);
    return toDateInputValue(d);
  };

  const openCreate = () => {
    if (suppliers.length === 0 || medicines.length === 0) {
      pushToast({
        title: "Cần có dữ liệu Nhà cung cấp và Thuốc trước khi lập phiếu",
        tone: "danger",
      });
      return;
    }
    const firstMed = medicines[0];
    setEditingId(null);
    setFormSupplierId(String(suppliers[0].id));
    setLines([
      {
        medicineId: String(firstMed.id),
        batchNumber: defaultBatch(),
        expiryDate: defaultExpiry(),
        unitName: firstMed.baseUnit,
        conversionFactor: 1,
        quantity: "100",
        importPrice: "1200",
      },
    ]);
    void loadUnitsForMedicine(firstMed.id);
    setFormOpen(true);
  };

  const openEdit = (r: ImportReceipt) => {
    setDetail(null);
    setEditingId(r.id);
    setFormSupplierId(String(r.supplierId));
    setLines(
      r.details.map((d) => {
        const med = medicines.find((m) => m.id === d.medicineId);
        void loadUnitsForMedicine(d.medicineId);
        return {
          medicineId: String(d.medicineId),
          batchNumber: d.batchNumber,
          expiryDate: d.expiryDate.slice(0, 10),
          unitName: med?.baseUnit ?? "",
          conversionFactor: 1,
          quantity: String(d.quantity),
          importPrice: String(d.importPrice),
        };
      })
    );
    setFormOpen(true);
  };

  const openDetail = async (id: number) => {
    try {
      setDetail(await coreApi.getImportReceiptById(id));
    } catch (err) {
      pushToast({ title: getErrorMessage(err), tone: "danger" });
    }
  };

  const grandTotal = lines.reduce(
    (sum, l) => sum + (Number(l.quantity) || 0) * (Number(l.importPrice) || 0),
    0
  );

  const handleSave = async () => {
    if (!formSupplierId || lines.length === 0) return;

    for (let i = 0; i < lines.length; i += 1) {
      const l = lines[i];
      const qty = Number(l.quantity);
      const price = Number(l.importPrice);
      if (!Number.isInteger(qty) || qty <= 0) {
        pushToast({
          title: `Dòng #${i + 1}: Số lượng phải là số nguyên dương`,
          tone: "danger",
        });
        return;
      }
      if (!Number.isFinite(price) || price <= 0) {
        pushToast({
          title: `Dòng #${i + 1}: Giá nhập phải lớn hơn 0`,
          tone: "danger",
        });
        return;
      }
    }

    setFormBusy(true);
    try {
      const payload = {
        supplierId: Number(formSupplierId),
        details: lines.map((l) => {
          const qty = Number(l.quantity);
          const price = Number(l.importPrice);
          const factor = l.conversionFactor > 0 ? l.conversionFactor : 1;
          return {
            medicineId: Number(l.medicineId),
            batchNumber: l.batchNumber.trim(),
            expiryDate: l.expiryDate,
            quantity: qty * factor,
            importPrice:
              factor > 1
                ? Math.round((price / factor) * 100) / 100
                : price,
          };
        }),
      };
      if (editingId) {
        await coreApi.updateImportReceipt(editingId, payload);
        pushToast({
          title: `Đã cập nhật phiếu nhập #${editingId}`,
          tone: "success",
        });
      } else {
        await coreApi.createImportReceipt(payload);
        pushToast({ title: "Đã lập phiếu nhập kho nháp", tone: "success" });
      }
      setFormOpen(false);
      load();
    } catch (err) {
      pushToast({ title: getErrorMessage(err), tone: "danger" });
    } finally {
      setFormBusy(false);
    }
  };

  return (
    <div className="space-y-5">
      <PageHeader
        title="Nhập kho"
        description="Lập phiếu nhập nháp, theo dõi nhà cung cấp và xác nhận nhập tồn theo lô"
        actions={
          <>
            <Button variant="outlined" size="sm" icon="refresh" onClick={load}>
              Làm mới
            </Button>
            <Button
              variant="filled"
              size="sm"
              icon="add"
              onClick={openCreate}
            >
              Lập phiếu nhập
            </Button>
          </>
        }
      />

      {/* Flat Filter Toolbar */}
      <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
        <SegmentedControl
          aria-label="Lọc trạng thái phiếu nhập"
          size="sm"
          value={statusFilter}
          onChange={setStatusFilter}
          options={[
            { value: "", label: "Tất cả" },
            { value: "PENDING", label: "Chờ duyệt" },
            { value: "CONFIRMED", label: "Đã xác nhận" },
          ]}
        />
        <div className="flex flex-wrap items-center gap-2">
          <Select
            size="sm"
            inlineLabel="Nhà cung cấp:"
            aria-label="Lọc theo nhà cung cấp"
            value={supplierFilter}
            onChange={(e) => setSupplierFilter(e.target.value)}
            options={[
              { value: "", label: "Tất cả NCC" },
              ...suppliers.map((s) => ({ value: String(s.id), label: s.name })),
            ]}
          />
        </div>
      </div>

      <UICard padded={false}>
        {loading ? (
          <div className="flex flex-col items-center justify-center space-y-3 py-16 text-ink-2">
            <Spinner size="lg" className="text-accent-strong" />
            <p className="text-ui-body font-medium">
              Đang tải danh sách phiếu nhập…
            </p>
          </div>
        ) : receipts.length === 0 ? (
          <EmptyState
            icon="inventory_2"
            title="Chưa có phiếu nhập kho nào"
            description="Nhấn Lập phiếu nhập để tạo phiếu nhập hàng mới từ nhà cung cấp."
          />
        ) : (
          <>
            {/* Desktop Table */}
            <div className="hidden md:block lg-table__scroll">
              <table className="lg-table">
                <caption className="sr-only">Danh sách phiếu nhập kho</caption>
                <thead>
                  <tr>
                    <th scope="col">Mã Phiếu</th>
                    <th scope="col">Nhà Cung Cấp</th>
                    <th scope="col">Ngày Lập</th>
                    <th scope="col" data-align="end">
                      Số Dòng
                    </th>
                    <th scope="col">Trạng Thái</th>
                    <th scope="col" data-align="end">
                      Tổng Tiền
                    </th>
                    <th scope="col" data-align="end">
                      Thao Tác
                    </th>
                  </tr>
                </thead>
                <tbody>
                  {receipts.map((r) => (
                    <tr key={r.id}>
                      <td className="font-semibold tabular-nums">#{r.id}</td>
                      <td className="text-ink">
                        {r.supplierName || `NCC #${r.supplierId}`}
                      </td>
                      <td className="tabular-nums text-ink-2">
                        {formatDateTime(r.createdAt)}
                      </td>
                      <td data-align="end" className="tabular-nums">
                        {r.details.length}
                      </td>
                      <td>
                        <Badge
                          tone={r.status === "PENDING" ? "warning" : "success"}
                        >
                          {r.status === "PENDING" ? "Chờ duyệt" : "Đã xác nhận"}
                        </Badge>
                      </td>
                      <td
                        data-align="end"
                        className="font-semibold tabular-nums"
                      >
                        {formatVnd(r.totalAmount)}
                      </td>
                      <td data-align="end">
                        <Button
                          variant="text"
                          size="sm"
                          onClick={() => openDetail(r.id)}
                        >
                          Chi tiết
                        </Button>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>

            {/* Mobile List */}
            <div className="divide-y divide-hairline md:hidden">
              {receipts.map((r) => (
                <article key={r.id} className="space-y-2 p-card-ui">
                  <div className="flex items-center justify-between gap-2">
                    <span className="text-ui-headline tabular-nums text-ink">
                      Phiếu #{r.id}
                    </span>
                    <Badge
                      tone={r.status === "PENDING" ? "warning" : "success"}
                    >
                      {r.status === "PENDING" ? "Chờ duyệt" : "Đã xác nhận"}
                    </Badge>
                  </div>
                  <p className="text-ui-callout text-ink-2">
                    {r.supplierName || `NCC #${r.supplierId}`} ·{" "}
                    {r.details.length} dòng
                  </p>
                  <div className="flex items-center justify-between gap-2">
                    <div>
                      <p className="text-ui-headline tabular-nums text-ink">
                        {formatVnd(r.totalAmount)}
                      </p>
                      <p className="text-ui-caption tabular-nums text-ink-3">
                        {formatDateTime(r.createdAt)}
                      </p>
                    </div>
                    <Button
                      variant="outlined"
                      size="sm"
                      onClick={() => openDetail(r.id)}
                    >
                      Chi tiết
                    </Button>
                  </div>
                </article>
              ))}
            </div>
          </>
        )}
      </UICard>

      {/* Create/Edit Modal */}
      <Modal
        isOpen={formOpen}
        onClose={() => setFormOpen(false)}
        title={
          editingId
            ? `Sửa phiếu nhập #${editingId}`
            : "Lập phiếu nhập kho (Nháp)"
        }
        subtitle="Hỗ trợ thêm nhiều dòng thuốc và tự quy đổi về đơn vị gốc khi lưu."
        icon="inventory_2"
        maxWidthClass="max-w-3xl"
        footer={
          <>
            <Button variant="outlined" onClick={() => setFormOpen(false)}>
              Hủy
            </Button>
            <Button variant="filled" loading={formBusy} onClick={handleSave}>
              {editingId ? "Cập nhật phiếu" : "Lưu phiếu nháp"}
            </Button>
          </>
        }
      >
        <div className="space-y-4">
          <Select
            label="Nhà cung cấp"
            value={formSupplierId}
            onChange={(e) => setFormSupplierId(e.target.value)}
            options={suppliers.map((s) => ({
              value: String(s.id),
              label: s.name,
            }))}
          />

          <div className="flex items-center justify-between">
            <h4 className="text-ui-headline text-ink">
              Chi tiết thuốc nhập ({lines.length})
            </h4>
            <Button
              variant="outlined"
              size="sm"
              icon="add"
              onClick={() => {
                const firstMed = medicines[0];
                if (firstMed) {
                  void loadUnitsForMedicine(firstMed.id);
                }
                setLines((p) => [
                  ...p,
                  {
                    medicineId: String(firstMed?.id ?? ""),
                    batchNumber: `${defaultBatch()}-${p.length + 1}`,
                    expiryDate: defaultExpiry(),
                    unitName: firstMed?.baseUnit ?? "",
                    conversionFactor: 1,
                    quantity: "50",
                    importPrice: "1000",
                  },
                ]);
              }}
            >
              Thêm dòng
            </Button>
          </div>

          <div className="max-h-[50vh] space-y-3 overflow-y-auto pr-1">
            {lines.map((line, idx) => {
              const med = medicines.find(
                (m) => m.id === Number(line.medicineId)
              );
              const baseUnit = med?.baseUnit || "";
              const convUnits = med ? unitsByMed[med.id] ?? [] : [];
              const unitOptions = [
                {
                  value: baseUnit,
                  label: `${baseUnit || "Đơn vị gốc"} (Đơn vị gốc)`,
                },
                ...convUnits
                  .filter(
                    (u) => u.unitName.toLowerCase() !== baseUnit.toLowerCase()
                  )
                  .map((u) => ({
                    value: u.unitName,
                    label: `${u.unitName} (x${u.factor} ${baseUnit})`,
                  })),
              ];
              const displayUnit = line.unitName || baseUnit;
              const qtyNum = Number(line.quantity) || 0;
              const priceNum = Number(line.importPrice) || 0;
              const lineTotal = qtyNum * priceNum;
              const baseQty = qtyNum * line.conversionFactor;
              const basePrice =
                line.conversionFactor > 1
                  ? Math.round((priceNum / line.conversionFactor) * 100) / 100
                  : priceNum;

              return (
                <div
                  key={idx}
                  className="space-y-3 rounded-ui-card border border-hairline bg-surface-2 p-3.5"
                >
                  <div className="flex items-center justify-between gap-2 border-b border-hairline pb-2">
                    <div className="flex items-center gap-2">
                      <Badge tone="neutral" dot={false}>
                        Dòng #{idx + 1}
                      </Badge>
                      {med && (
                        <span className="hidden truncate text-ui-caption text-ink-2 sm:inline">
                          {med.name}
                        </span>
                      )}
                    </div>
                    <div className="flex items-center gap-2">
                      <span className="text-ui-callout font-semibold tabular-nums text-ink">
                        {formatVnd(lineTotal)}
                      </span>
                      {lines.length > 1 && (
                        <IconButton
                          icon="delete"
                          size="sm"
                          ariaLabel="Xóa dòng"
                          onClick={() =>
                            setLines((p) => p.filter((_, i) => i !== idx))
                          }
                          className="text-danger-text hover:bg-danger/[0.12]"
                        />
                      )}
                    </div>
                  </div>

                  <div className="grid grid-cols-1 gap-3 sm:grid-cols-12">
                    <Select
                      label="Thuốc"
                      value={line.medicineId}
                      onChange={(e) => {
                        const nextId = Number(e.target.value);
                        const nextMed = medicines.find((m) => m.id === nextId);
                        void loadUnitsForMedicine(nextId);
                        setLines((p) =>
                          p.map((x, i) =>
                            i === idx
                              ? {
                                  ...x,
                                  medicineId: e.target.value,
                                  unitName: nextMed?.baseUnit ?? "",
                                  conversionFactor: 1,
                                }
                              : x
                          )
                        );
                      }}
                      options={medicines.map((m) => ({
                        value: String(m.id),
                        label: `${m.name} (${m.baseUnit})`,
                      }))}
                      wrapperClassName="sm:col-span-7"
                    />
                    <Select
                      label="Đơn vị nhập"
                      value={displayUnit}
                      onChange={(e) => {
                        const nextUnit = e.target.value;
                        const matched = convUnits.find(
                          (u) => u.unitName === nextUnit
                        );
                        setLines((p) =>
                          p.map((x, i) =>
                            i === idx
                              ? {
                                  ...x,
                                  unitName: nextUnit,
                                  conversionFactor: matched?.factor ?? 1,
                                }
                              : x
                          )
                        );
                      }}
                      options={unitOptions}
                      wrapperClassName="sm:col-span-5"
                    />
                  </div>

                  <div className="grid grid-cols-2 gap-3 sm:grid-cols-4">
                    <TextField
                      label="Số lô"
                      required
                      value={line.batchNumber}
                      onChange={(e) =>
                        setLines((p) =>
                          p.map((x, i) =>
                            i === idx ? { ...x, batchNumber: e.target.value } : x
                          )
                        )
                      }
                    />
                    <TextField
                      label="Hạn sử dụng"
                      required
                      type="date"
                      value={line.expiryDate}
                      onChange={(e) =>
                        setLines((p) =>
                          p.map((x, i) =>
                            i === idx ? { ...x, expiryDate: e.target.value } : x
                          )
                        )
                      }
                    />
                    <TextField
                      label={
                        displayUnit ? `Số lượng (${displayUnit})` : "Số lượng"
                      }
                      required
                      type="number"
                      min={1}
                      value={line.quantity}
                      onChange={(e) =>
                        setLines((p) =>
                          p.map((x, i) =>
                            i === idx ? { ...x, quantity: e.target.value } : x
                          )
                        )
                      }
                    />
                    <TextField
                      label={
                        displayUnit
                          ? `Giá nhập / ${displayUnit} (đ)`
                          : "Giá nhập (đ)"
                      }
                      required
                      type="number"
                      min={1}
                      value={line.importPrice}
                      onChange={(e) =>
                        setLines((p) =>
                          p.map((x, i) =>
                            i === idx
                              ? { ...x, importPrice: e.target.value }
                              : x
                          )
                        )
                      }
                    />
                  </div>

                  {line.conversionFactor > 1 && baseUnit && (
                    <div className="flex flex-wrap items-center justify-between gap-2 rounded-ui-control border border-accent/25 bg-accent/[0.08] px-3 py-1.5 text-ui-caption tabular-nums text-accent-strong">
                      <span>
                        Quy đổi nhập kho: <strong>{baseQty} {baseUnit}</strong>
                      </span>
                      <span>
                        Đơn giá gốc: <strong>{formatVnd(basePrice)}/{baseUnit}</strong>
                      </span>
                    </div>
                  )}
                </div>
              );
            })}
          </div>

          <div className="flex justify-between border-t border-hairline pt-3 text-ui-title-3 text-ink">
            <span>Tổng giá trị phiếu nhập</span>
            <span className="tabular-nums">{formatVnd(grandTotal)}</span>
          </div>
        </div>
      </Modal>

      {/* Detail Drawer (matching EquipmentDetailModal pattern) */}
      <Drawer
        isOpen={Boolean(detail)}
        onClose={() => setDetail(null)}
        title={`Chi tiết phiếu nhập #${detail?.id ?? ""}`}
        subtitle={
          detail
            ? `${
                detail.supplierName || `NCC #${detail.supplierId}`
              } · ${formatDateTime(detail.createdAt)}`
            : ""
        }
        icon="description"
        maxWidthClass="max-w-lg"
        footer={
          detail &&
          (detail.status === "PENDING" ? (
            <div className="flex w-full flex-wrap items-center justify-between gap-2">
              {isManager ? (
                <Button
                  variant="danger-text"
                  size="sm"
                  icon="delete"
                  onClick={() => setDeleteTarget(detail)}
                >
                  Xóa nháp
                </Button>
              ) : (
                <span />
              )}
              <div className="flex flex-wrap items-center gap-2">
                <Button
                  variant="outlined"
                  size="sm"
                  icon="edit"
                  onClick={() => openEdit(detail)}
                >
                  Chỉnh sửa
                </Button>
                {isManager && (
                  <Button
                    variant="filled"
                    size="sm"
                    icon="check"
                    onClick={() => setConfirmTarget(detail)}
                  >
                    Xác nhận nhập kho
                  </Button>
                )}
              </div>
            </div>
          ) : (
            <Button
              variant="primary"
              size="sm"
              onClick={() => setDetail(null)}
            >
              Đóng
            </Button>
          ))
        }
      >
        {detail && (
          <div className="space-y-4">
            <div className="flex flex-wrap items-center gap-2">
              <Badge
                tone={detail.status === "PENDING" ? "warning" : "success"}
              >
                {detail.status === "PENDING"
                  ? "Nháp (Chờ duyệt)"
                  : "Đã xác nhận"}
              </Badge>
              <Badge tone="neutral">
                {detail.details.length} dòng sản phẩm
              </Badge>
            </div>

            <div className="divide-y divide-hairline rounded-ui-control border border-hairline bg-canvas-subtle">
              {detail.details.map((d, i) => (
                <div
                  key={d.id ?? i}
                  className="flex items-start justify-between gap-3 px-3.5 py-2.5"
                >
                  <div className="min-w-0 flex-1">
                    <p className="truncate text-ui-headline text-ink">
                      {d.medicineName || `Thuốc #${d.medicineId}`}
                    </p>
                    <p className="text-ui-caption tabular-nums text-ink-2">
                      Lô {d.batchNumber} · HSD {formatDate(d.expiryDate)}
                    </p>
                  </div>
                  <div className="shrink-0 text-right tabular-nums">
                    <p className="text-ui-headline text-ink">
                      {d.quantity} × {formatVnd(d.importPrice)}
                    </p>
                    <p className="text-ui-caption text-ink-2">
                      {formatVnd(d.quantity * d.importPrice)}
                    </p>
                  </div>
                </div>
              ))}
            </div>

            <div className="flex justify-between rounded-ui-control bg-canvas-subtle px-4 py-3 text-ui-title-3 text-ink">
              <span>Tổng tiền</span>
              <span className="tabular-nums">
                {formatVnd(detail.totalAmount)}
              </span>
            </div>
          </div>
        )}
      </Drawer>

      <ConfirmDialog
        isOpen={Boolean(confirmTarget)}
        onClose={() => setConfirmTarget(null)}
        tone="warning"
        loading={actionBusy}
        title={`Xác nhận nhập kho #${confirmTarget?.id ?? ""}`}
        description="Số lượng thuốc sẽ được cộng vào tồn kho theo từng lô và không thể chỉnh sửa sau đó."
        confirmLabel="Xác nhận"
        onConfirm={async () => {
          if (!confirmTarget) return;
          setActionBusy(true);
          try {
            await coreApi.confirmImportReceipt(confirmTarget.id);
            pushToast({
              title: `Đã xác nhận phiếu nhập #${confirmTarget.id}`,
              tone: "success",
            });
            setConfirmTarget(null);
            setDetail(null);
            load();
          } catch (err) {
            pushToast({ title: getErrorMessage(err), tone: "danger" });
          } finally {
            setActionBusy(false);
          }
        }}
      />

      <ConfirmDialog
        isOpen={Boolean(deleteTarget)}
        onClose={() => setDeleteTarget(null)}
        loading={actionBusy}
        title={`Xóa phiếu nhập #${deleteTarget?.id ?? ""}`}
        description="Bạn có chắc chắn muốn xóa phiếu nhập nháp này?"
        confirmLabel="Xóa"
        onConfirm={async () => {
          if (!deleteTarget) return;
          setActionBusy(true);
          try {
            await coreApi.deleteImportReceipt(deleteTarget.id);
            pushToast({
              title: `Đã xóa phiếu nháp #${deleteTarget.id}`,
              tone: "success",
            });
            setDeleteTarget(null);
            setDetail(null);
            load();
          } catch (err) {
            pushToast({ title: getErrorMessage(err), tone: "danger" });
          } finally {
            setActionBusy(false);
          }
        }}
      />
    </div>
  );
}
