import { useCallback, useEffect, useState } from "react";
import {
  SearchField,
  SegmentedControl,
  Switch,
  UICard,
  useToast,
} from "@/components/lg";
import {
  Badge,
  Button,
  ConfirmDialog,
  EmptyState,
  FilterChip,
  Icon,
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
  BatchDetail,
  MedicineCategory,
  MedicineStockSummary,
  MedicineUnit,
  StockMovement,
} from "../types/pharmacy";
import { formatDate, formatDateTime, formatVnd, getErrorMessage } from "../utils/format";
import { compressImageFileToDataUrl } from "../utils/imageUpload";

export function MedicinesView() {
  const pushToast = useToast();
  const { user } = useAuth();
  const isManager = isManagerRole(user?.role);
  const [tab, setTab] = useState<"medicines" | "categories" | "movements">(
    "medicines"
  );

  const [categories, setCategories] = useState<MedicineCategory[]>([]);
  const [rows, setRows] = useState<MedicineStockSummary[]>([]);
  const [movements, setMovements] = useState<StockMovement[]>([]);
  const [loading, setLoading] = useState(true);

  // Filters
  const [search, setSearch] = useState("");
  const [debouncedSearch, setDebouncedSearch] = useState("");
  const [catFilter, setCatFilter] = useState("");
  const [statusFilter, setStatusFilter] = useState("");

  // Movement filters
  const [movMedId, setMovMedId] = useState("");
  const [movType, setMovType] = useState("");
  const [movFrom, setMovFrom] = useState("");
  const [movTo, setMovTo] = useState("");
  const [movLoading, setMovLoading] = useState(false);

  // Medicine modal
  const [medModalOpen, setMedModalOpen] = useState(false);
  const [editingMed, setEditingMed] = useState<MedicineStockSummary | null>(
    null
  );
  const [medCatId, setMedCatId] = useState("");
  const [medName, setMedName] = useState("");
  const [medBaseUnit, setMedBaseUnit] = useState("Viên");
  const [medPrice, setMedPrice] = useState("5000");
  const [medImageUrl, setMedImageUrl] = useState("");
  const [medImageBusy, setMedImageBusy] = useState(false);
  const [medBusy, setMedBusy] = useState(false);

  // Category modal
  const [catModalOpen, setCatModalOpen] = useState(false);
  const [editingCat, setEditingCat] = useState<MedicineCategory | null>(null);
  const [catName, setCatName] = useState("");
  const [catSlug, setCatSlug] = useState("");
  const [catBusy, setCatBusy] = useState(false);
  const [deletingCat, setDeletingCat] = useState<MedicineCategory | null>(null);

  // Batches modal + adjust modal
  const [batchMed, setBatchMed] = useState<MedicineStockSummary | null>(null);
  const [batches, setBatches] = useState<BatchDetail[]>([]);
  const [onlyInStock, setOnlyInStock] = useState(false);
  const [batchesLoading, setBatchesLoading] = useState(false);
  const [adjustBatch, setAdjustBatch] = useState<BatchDetail | null>(null);
  const [adjType, setAdjType] = useState<"ADJUST" | "RECALL">("ADJUST");
  const [adjQty, setAdjQty] = useState("0");
  const [adjReason, setAdjReason] = useState("");

  // Unit conversion modal
  const [unitMed, setUnitMed] = useState<MedicineStockSummary | null>(null);
  const [units, setUnits] = useState<MedicineUnit[]>([]);
  const [unitEditingId, setUnitEditingId] = useState<number | null>(null);
  const [unitName, setUnitName] = useState("");
  const [unitFactor, setUnitFactor] = useState("10");
  const [convQty, setConvQty] = useState("1");
  const [convResult, setConvResult] = useState("");

  useEffect(() => {
    const t = window.setTimeout(() => setDebouncedSearch(search.trim()), 300);
    return () => window.clearTimeout(t);
  }, [search]);

  const loadMedicines = useCallback(async () => {
    setLoading(true);
    try {
      const [cats, stocks, catalog] = await Promise.all([
        coreApi.getCategories(),
        coreApi.getStocks({
          keyword: debouncedSearch || undefined,
          categoryId: catFilter ? Number(catFilter) : undefined,
        }),
        coreApi
          .getMedicines({
            category_id: catFilter ? Number(catFilter) : undefined,
            status: statusFilter || undefined,
            name: debouncedSearch || undefined,
          })
          .catch(() => []),
      ]);
      setCategories(cats);
      const stockMap = new Map(stocks.map((s) => [s.medicineId, s]));
      const catMap = new Map(cats.map((c) => [c.id, c.name]));
      const merged: MedicineStockSummary[] = [];
      const seen = new Set<number>();

      for (const m of catalog) {
        const s = stockMap.get(m.id);
        seen.add(m.id);
        merged.push({
          medicineId: m.id,
          categoryId: m.categoryId,
          categoryName: s?.categoryName ?? catMap.get(m.categoryId) ?? null,
          medicineName: m.name,
          baseUnit: m.baseUnit,
          status: m.status,
          imageUrl: m.imageUrl ?? s?.imageUrl ?? null,
          totalQuantity: s?.totalQuantity ?? 0,
          availableQuantity: s?.availableQuantity ?? 0,
          expiredQuantity: s?.expiredQuantity ?? 0,
          salePrice: m.salePrice,
        });
      }
      if (!statusFilter) {
        for (const s of stocks) {
          if (!seen.has(s.medicineId)) merged.push(s);
        }
      }
      setRows(merged);
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không tải được danh mục thuốc"),
        tone: "danger",
      });
    } finally {
      setLoading(false);
    }
  }, [debouncedSearch, catFilter, statusFilter, pushToast]);

  const loadMovements = useCallback(async () => {
    setMovLoading(true);
    try {
      const list = await coreApi.getStockMovements({
        medicineId: movMedId ? Number(movMedId) : undefined,
        movementType: movType || undefined,
        fromDate: movFrom || undefined,
        toDate: movTo || undefined,
      });
      setMovements(list);
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không tải được thẻ kho"),
        tone: "danger",
      });
    } finally {
      setMovLoading(false);
    }
  }, [movMedId, movType, movFrom, movTo, pushToast]);

  useEffect(() => {
    const id = window.setTimeout(() => void loadMedicines(), 0);
    return () => window.clearTimeout(id);
  }, [loadMedicines]);

  useEffect(() => {
    if (tab !== "movements") return;
    const id = window.setTimeout(() => void loadMovements(), 0);
    return () => window.clearTimeout(id);
  }, [tab, loadMovements]);

  const openBatches = useCallback(
    async (med: MedicineStockSummary, inStockFlag = onlyInStock) => {
      setBatchMed(med);
      setBatchesLoading(true);
      try {
        const list = await coreApi.getMedicineBatches(
          med.medicineId,
          inStockFlag
        );
        setBatches(list);
      } catch (err) {
        pushToast({ title: getErrorMessage(err), tone: "danger" });
      } finally {
        setBatchesLoading(false);
      }
    },
    [onlyInStock, pushToast]
  );

  const openUnits = async (med: MedicineStockSummary) => {
    setUnitMed(med);
    setUnitEditingId(null);
    setUnitName("");
    setUnitFactor("10");
    setConvResult("");
    try {
      setUnits(await coreApi.getUnitConversions(med.medicineId));
    } catch (err) {
      pushToast({ title: getErrorMessage(err), tone: "danger" });
    }
  };

  const handleSaveMedicine = async () => {
    if (!medName.trim() || !medCatId || !medBaseUnit.trim()) {
      pushToast({
        title: "Vui lòng nhập đầy đủ thông tin thuốc",
        tone: "danger",
      });
      return;
    }
    setMedBusy(true);
    try {
      const payload = {
        categoryId: Number(medCatId),
        name: medName.trim(),
        baseUnit: medBaseUnit.trim(),
        salePrice: Number(medPrice) || 0,
        imageUrl: medImageUrl.trim() || null,
      };
      if (editingMed) {
        await coreApi.updateMedicine(editingMed.medicineId, payload);
        pushToast({ title: "Đã cập nhật thuốc", tone: "success" });
      } else {
        await coreApi.createMedicine(payload);
        pushToast({ title: "Đã thêm thuốc mới", tone: "success" });
      }
      setMedModalOpen(false);
      loadMedicines();
    } catch (err) {
      pushToast({ title: getErrorMessage(err), tone: "danger" });
    } finally {
      setMedBusy(false);
    }
  };

  const handleSaveCategory = async () => {
    if (!catName.trim() || !catSlug.trim()) {
      pushToast({
        title: "Vui lòng nhập tên và slug danh mục",
        tone: "danger",
      });
      return;
    }
    setCatBusy(true);
    try {
      if (editingCat) {
        await coreApi.updateCategory(editingCat.id, {
          name: catName.trim(),
          slug: catSlug.trim(),
        });
        pushToast({ title: "Đã cập nhật danh mục", tone: "success" });
      } else {
        await coreApi.createCategory({
          name: catName.trim(),
          slug: catSlug.trim(),
        });
        pushToast({ title: "Đã tạo danh mục mới", tone: "success" });
      }
      setCatModalOpen(false);
      loadMedicines();
    } catch (err) {
      pushToast({ title: getErrorMessage(err), tone: "danger" });
    } finally {
      setCatBusy(false);
    }
  };

  return (
    <div className="space-y-5">
      <PageHeader
        title="Kho & Thuốc"
        description="Quản lý danh mục thuốc, lô hàng FEFO, quy đổi đơn vị và thẻ kho"
        actions={
          <>
            <SegmentedControl
              aria-label="Chọn mục quản lý kho thuốc"
              size="sm"
              value={tab}
              onChange={setTab}
              options={[
                { value: "medicines", label: `Thuốc (${rows.length})` },
                {
                  value: "categories",
                  label: `Danh mục (${categories.length})`,
                },
                { value: "movements", label: "Thẻ kho" },
              ]}
            />
            <Button
              variant="outlined"
              size="sm"
              icon="refresh"
              onClick={() =>
                tab === "movements" ? loadMovements() : loadMedicines()
              }
            >
              Làm mới
            </Button>
            {isManager && tab === "medicines" && (
              <Button
                variant="filled"
                size="sm"
                icon="add"
                onClick={() => {
                  setEditingMed(null);
                  setMedCatId(categories[0] ? String(categories[0].id) : "");
                  setMedName("");
                  setMedBaseUnit("Viên");
                  setMedPrice("5000");
                  setMedImageUrl("");
                  setMedModalOpen(true);
                }}
              >
                Thêm thuốc
              </Button>
            )}
            {isManager && tab === "categories" && (
              <Button
                variant="filled"
                size="sm"
                icon="add"
                onClick={() => {
                  setEditingCat(null);
                  setCatName("");
                  setCatSlug("");
                  setCatModalOpen(true);
                }}
              >
                Thêm danh mục
              </Button>
            )}
          </>
        }
      />

      {tab === "medicines" && (
        <div className="space-y-4">
          {/* Flat Toolbar matching OrgEquipmentsTab */}
          <div className="space-y-2.5">
            <div className="flex flex-col justify-between gap-2.5 lg:flex-row lg:items-center">
              <div className="flex flex-1 flex-wrap items-center gap-2">
                <div className="min-w-[200px] max-w-xs flex-1">
                  <SearchField
                    value={search}
                    onChange={setSearch}
                    placeholder="Tìm tên thuốc…"
                  />
                </div>
                <Select
                  size="sm"
                  inlineLabel="Danh mục:"
                  aria-label="Lọc theo danh mục thuốc"
                  value={catFilter}
                  onChange={(e) => setCatFilter(e.target.value)}
                  options={[
                    { value: "", label: "Tất cả danh mục" },
                    ...categories.map((c) => ({
                      value: String(c.id),
                      label: c.name,
                    })),
                  ]}
                />
              </div>
              <span className="text-ui-caption tabular-nums text-ink-2">
                {rows.length} mặt hàng
              </span>
            </div>

            <div className="flex flex-wrap items-center gap-1.5">
              {[
                { value: "", label: "Tất cả" },
                { value: "ACTIVE", label: "Đang bán" },
                { value: "INACTIVE", label: "Ngừng bán" },
              ].map((f) => (
                <FilterChip
                  key={f.value || "all"}
                  label={f.label}
                  selected={statusFilter === f.value}
                  onClick={() => setStatusFilter(f.value)}
                />
              ))}
            </div>
          </div>

          <UICard padded={false}>
            {loading ? (
              <div className="flex flex-col items-center justify-center space-y-3 py-16 text-ink-2">
                <Spinner size="lg" className="text-accent-strong" />
                <p className="text-ui-body font-medium">
                  Đang tải danh sách thuốc…
                </p>
              </div>
            ) : rows.length === 0 ? (
              <EmptyState
                icon="science"
                title="Không tìm thấy thuốc nào"
                description="Thử thay đổi bộ lọc danh mục, trạng thái hoặc từ khóa tìm kiếm."
              />
            ) : (
              <>
                {/* Desktop Table */}
                <div className="hidden md:block lg-table__scroll">
                  <table className="lg-table">
                    <caption className="sr-only">
                      Danh mục thuốc và tồn kho
                    </caption>
                    <thead>
                      <tr>
                        <th scope="col">Thuốc</th>
                        <th scope="col" data-align="end">
                          Giá Bán
                        </th>
                        <th scope="col" data-align="end">
                          Khả Dụng
                        </th>
                        <th scope="col" data-align="end">
                          Hết Hạn
                        </th>
                        <th scope="col">Trạng Thái</th>
                        <th scope="col" data-align="end">
                          Thao Tác
                        </th>
                      </tr>
                    </thead>
                    <tbody>
                      {rows.map((m) => (
                        <tr key={m.medicineId}>
                          <td>
                            <div className="flex items-center gap-3">
                              {m.imageUrl ? (
                                <img
                                  src={m.imageUrl}
                                  alt={m.medicineName}
                                  className="h-10 w-10 shrink-0 rounded-ui-control border border-hairline bg-surface object-cover"
                                  loading="lazy"
                                />
                              ) : (
                                <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-ui-control border border-hairline bg-canvas-subtle text-ink-3">
                                  <Icon name="medication" size={20} />
                                </div>
                              )}
                              <div className="min-w-0">
                                <p className="truncate text-ui-headline text-ink">
                                  {m.medicineName}
                                </p>
                                <p className="text-ui-caption text-ink-2">
                                  {m.categoryName || "Chưa phân loại"} · ĐVT:{" "}
                                  {m.baseUnit}
                                </p>
                              </div>
                            </div>
                          </td>
                          <td
                            data-align="end"
                            className="font-medium tabular-nums"
                          >
                            {formatVnd(m.salePrice ?? 0)}
                          </td>
                          <td
                            data-align="end"
                            className={`font-semibold tabular-nums ${
                              m.availableQuantity < 50
                                ? "text-warning-text"
                                : "text-ink"
                            }`}
                          >
                            {m.availableQuantity}
                          </td>
                          <td
                            data-align="end"
                            className={`tabular-nums ${
                              m.expiredQuantity > 0
                                ? "text-danger-text"
                                : "text-ink-3"
                            }`}
                          >
                            {m.expiredQuantity}
                          </td>
                          <td>
                            <Badge
                              tone={m.status === "ACTIVE" ? "success" : "neutral"}
                            >
                              {m.status === "ACTIVE" ? "Đang bán" : "Ngừng bán"}
                            </Badge>
                          </td>
                          <td data-align="end">
                            <div className="inline-flex items-center gap-1">
                              <IconButton
                                icon="layers"
                                size="sm"
                                ariaLabel="Xem lô & điều chỉnh kho"
                                title="Xem lô & điều chỉnh kho"
                                onClick={() => openBatches(m, onlyInStock)}
                              />
                              <IconButton
                                icon="swap_horiz"
                                size="sm"
                                ariaLabel="Quy đổi đơn vị"
                                title="Quy đổi đơn vị"
                                onClick={() => openUnits(m)}
                              />
                              {isManager && (
                                <>
                                  <IconButton
                                    icon="edit"
                                    size="sm"
                                    ariaLabel="Sửa thuốc"
                                    title="Sửa thuốc"
                                    onClick={() => {
                                      setEditingMed(m);
                                      setMedCatId(
                                        String(
                                          m.categoryId ?? categories[0]?.id ?? ""
                                        )
                                      );
                                      setMedName(m.medicineName);
                                      setMedBaseUnit(m.baseUnit);
                                      setMedPrice(String(m.salePrice ?? 0));
                                      setMedImageUrl(m.imageUrl ?? "");
                                      setMedModalOpen(true);
                                    }}
                                  />
                                  <Button
                                    variant="text"
                                    size="sm"
                                    onClick={async () => {
                                      try {
                                        await coreApi.toggleMedicineStatus(
                                          m.medicineId
                                        );
                                        pushToast({
                                          title: "Đã đổi trạng thái thuốc",
                                          tone: "success",
                                        });
                                        loadMedicines();
                                      } catch (err) {
                                        pushToast({
                                          title: getErrorMessage(err),
                                          tone: "danger",
                                        });
                                      }
                                    }}
                                  >
                                    {m.status === "ACTIVE" ? "Ngừng" : "Mở bán"}
                                  </Button>
                                </>
                              )}
                            </div>
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>

                {/* Mobile List */}
                <div className="divide-y divide-hairline md:hidden">
                  {rows.map((m) => (
                    <article key={m.medicineId} className="space-y-2.5 p-card-ui">
                      <div className="flex items-center justify-between gap-2">
                        <div className="flex min-w-0 items-center gap-2.5">
                          {m.imageUrl ? (
                            <img
                              src={m.imageUrl}
                              alt={m.medicineName}
                              className="h-10 w-10 shrink-0 rounded-ui-control border border-hairline bg-surface object-cover"
                              loading="lazy"
                            />
                          ) : (
                            <div className="flex h-10 w-10 shrink-0 items-center justify-center rounded-ui-control border border-hairline bg-canvas-subtle text-ink-3">
                              <Icon name="medication" size={20} />
                            </div>
                          )}
                          <span className="truncate text-ui-headline text-ink">
                            {m.medicineName}
                          </span>
                        </div>
                        <Badge
                          tone={m.status === "ACTIVE" ? "success" : "neutral"}
                        >
                          {m.status === "ACTIVE" ? "Đang bán" : "Ngừng bán"}
                        </Badge>
                      </div>
                      <div className="flex flex-wrap items-center gap-2 text-ui-caption text-ink-2">
                        <span>{m.categoryName || "Chưa phân loại"}</span>
                        <span>·</span>
                        <span className="tabular-nums font-medium text-ink">
                          {formatVnd(m.salePrice ?? 0)}/{m.baseUnit}
                        </span>
                        <span>·</span>
                        <span
                          className={`tabular-nums font-medium ${
                            m.availableQuantity < 50
                              ? "text-warning-text"
                              : "text-ink"
                          }`}
                        >
                          Tồn {m.availableQuantity}
                        </span>
                      </div>
                      <div className="flex flex-wrap items-center gap-1.5 pt-1">
                        <Button
                          variant="outlined"
                          size="sm"
                          icon="layers"
                          onClick={() => openBatches(m, onlyInStock)}
                        >
                          Lô hàng
                        </Button>
                        <IconButton
                          icon="swap_horiz"
                          size="sm"
                          ariaLabel="Quy đổi đơn vị"
                          onClick={() => openUnits(m)}
                        />
                        {isManager && (
                          <IconButton
                            icon="edit"
                            size="sm"
                            ariaLabel="Sửa thuốc"
                            onClick={() => {
                              setEditingMed(m);
                              setMedCatId(
                                String(m.categoryId ?? categories[0]?.id ?? "")
                              );
                              setMedName(m.medicineName);
                              setMedBaseUnit(m.baseUnit);
                              setMedPrice(String(m.salePrice ?? 0));
                              setMedImageUrl(m.imageUrl ?? "");
                              setMedModalOpen(true);
                            }}
                          />
                        )}
                      </div>
                    </article>
                  ))}
                </div>
              </>
            )}
          </UICard>
        </div>
      )}

      {tab === "categories" && (
        <UICard padded={false}>
          {categories.length === 0 ? (
            <EmptyState
              icon="category"
              title="Chưa có danh mục thuốc nào"
              description="Thêm danh mục để phân loại thuốc rõ ràng hơn."
            />
          ) : (
            <>
              <div className="hidden md:block lg-table__scroll">
                <table className="lg-table">
                  <caption className="sr-only">
                    Danh sách danh mục thuốc
                  </caption>
                  <thead>
                    <tr>
                      <th scope="col">ID</th>
                      <th scope="col">Tên Danh Mục</th>
                      <th scope="col">Slug</th>
                      {isManager && (
                        <th scope="col" data-align="end">
                          Thao Tác
                        </th>
                      )}
                    </tr>
                  </thead>
                  <tbody>
                    {categories.map((c) => (
                      <tr key={c.id}>
                        <td className="tabular-nums text-ink-2">#{c.id}</td>
                        <td className="font-semibold text-ink">{c.name}</td>
                        <td>
                          <Badge tone="neutral" mono dot={false}>
                            {c.slug}
                          </Badge>
                        </td>
                        {isManager && (
                          <td data-align="end">
                            <div className="inline-flex items-center gap-1">
                              <IconButton
                                icon="edit"
                                size="sm"
                                ariaLabel="Sửa danh mục"
                                onClick={() => {
                                  setEditingCat(c);
                                  setCatName(c.name);
                                  setCatSlug(c.slug);
                                  setCatModalOpen(true);
                                }}
                              />
                              <IconButton
                                icon="delete"
                                size="sm"
                                ariaLabel="Xóa danh mục"
                                onClick={() => setDeletingCat(c)}
                                className="text-danger-text hover:bg-danger/[0.12]"
                              />
                            </div>
                          </td>
                        )}
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>

              <div className="divide-y divide-hairline md:hidden">
                {categories.map((c) => (
                  <div
                    key={c.id}
                    className="flex items-center justify-between gap-2 p-card-ui"
                  >
                    <div className="min-w-0">
                      <p className="text-ui-headline text-ink">{c.name}</p>
                      <Badge tone="neutral" mono dot={false} className="mt-1">
                        {c.slug}
                      </Badge>
                    </div>
                    {isManager && (
                      <div className="flex shrink-0 items-center gap-1">
                        <IconButton
                          icon="edit"
                          size="sm"
                          ariaLabel="Sửa danh mục"
                          onClick={() => {
                            setEditingCat(c);
                            setCatName(c.name);
                            setCatSlug(c.slug);
                            setCatModalOpen(true);
                          }}
                        />
                        <IconButton
                          icon="delete"
                          size="sm"
                          ariaLabel="Xóa danh mục"
                          onClick={() => setDeletingCat(c)}
                          className="text-danger-text hover:bg-danger/[0.12]"
                        />
                      </div>
                    )}
                  </div>
                ))}
              </div>
            </>
          )}
        </UICard>
      )}

      {tab === "movements" && (
        <div className="space-y-4">
          {/* Flat Toolbar */}
          <div className="flex flex-wrap items-center gap-2">
            <Select
              size="sm"
              inlineLabel="Thuốc:"
              aria-label="Lọc theo thuốc"
              value={movMedId}
              onChange={(e) => setMovMedId(e.target.value)}
              options={[
                { value: "", label: "Tất cả thuốc" },
                ...rows.map((m) => ({
                  value: String(m.medicineId),
                  label: m.medicineName,
                })),
              ]}
            />
            <Select
              size="sm"
              inlineLabel="Loại:"
              aria-label="Lọc theo loại giao dịch"
              value={movType}
              onChange={(e) => setMovType(e.target.value)}
              options={[
                { value: "", label: "Tất cả" },
                { value: "IMPORT", label: "IMPORT" },
                { value: "SALE", label: "SALE" },
                { value: "ADJUST", label: "ADJUST" },
                { value: "RECALL", label: "RECALL" },
              ]}
            />
            <div className="flex items-center gap-2">
              <input
                type="date"
                aria-label="Từ ngày"
                value={movFrom}
                onChange={(e) => setMovFrom(e.target.value)}
                className="h-8 rounded-ui-control border border-hairline-strong bg-surface px-2.5 text-ui-callout text-ink focus:outline-none focus:ring-2 focus:ring-accent-strong"
              />
              <span className="text-ui-caption text-ink-3">—</span>
              <input
                type="date"
                aria-label="Đến ngày"
                value={movTo}
                onChange={(e) => setMovTo(e.target.value)}
                className="h-8 rounded-ui-control border border-hairline-strong bg-surface px-2.5 text-ui-callout text-ink focus:outline-none focus:ring-2 focus:ring-accent-strong"
              />
            </div>
          </div>

          <UICard padded={false}>
            {movLoading ? (
              <div className="flex flex-col items-center justify-center space-y-3 py-16 text-ink-2">
                <Spinner size="lg" className="text-accent-strong" />
                <p className="text-ui-body font-medium">
                  Đang tải biến động thẻ kho…
                </p>
              </div>
            ) : movements.length === 0 ? (
              <EmptyState
                icon="history"
                title="Chưa có biến động thẻ kho"
                description="Các giao dịch nhập, bán, kiểm kê và thu hồi sẽ hiển thị tại đây."
              />
            ) : (
              <>
                <div className="hidden md:block lg-table__scroll">
                  <table className="lg-table">
                    <caption className="sr-only">
                      Lịch sử biến động thẻ kho
                    </caption>
                    <thead>
                      <tr>
                        <th scope="col">Thời Gian</th>
                        <th scope="col">Thuốc / Lô</th>
                        <th scope="col">Loại</th>
                        <th scope="col" data-align="end">
                          Thay Đổi
                        </th>
                        <th scope="col" data-align="end">
                          Tham Chiếu
                        </th>
                      </tr>
                    </thead>
                    <tbody>
                      {movements.map((mv) => (
                        <tr key={mv.id}>
                          <td className="tabular-nums text-ink-2">
                            {formatDateTime(mv.createdAt)}
                          </td>
                          <td>
                            <p className="text-ui-headline text-ink">
                              {mv.medicineName}
                            </p>
                            <p className="text-ui-caption text-ink-2">
                              Lô {mv.batchNumber}
                            </p>
                          </td>
                          <td>
                            <Badge
                              tone={
                                mv.movementType === "IMPORT"
                                  ? "success"
                                  : mv.movementType === "RECALL"
                                  ? "danger"
                                  : mv.movementType === "SALE"
                                  ? "info"
                                  : "warning"
                              }
                            >
                              {mv.movementType}
                            </Badge>
                          </td>
                          <td
                            data-align="end"
                            className={`font-semibold tabular-nums ${
                              mv.quantityChange >= 0
                                ? "text-success-text"
                                : "text-danger-text"
                            }`}
                          >
                            {mv.quantityChange > 0
                              ? `+${mv.quantityChange}`
                              : mv.quantityChange}
                          </td>
                          <td
                            data-align="end"
                            className="tabular-nums text-ink-2"
                          >
                            {mv.referenceId ? `#${mv.referenceId}` : "-"}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>

                <div className="divide-y divide-hairline md:hidden">
                  {movements.map((mv) => (
                    <div key={mv.id} className="space-y-1.5 p-card-ui">
                      <div className="flex items-center justify-between gap-2">
                        <span className="text-ui-headline text-ink">
                          {mv.medicineName}
                        </span>
                        <span
                          className={`text-ui-headline tabular-nums ${
                            mv.quantityChange >= 0
                              ? "text-success-text"
                              : "text-danger-text"
                          }`}
                        >
                          {mv.quantityChange > 0
                            ? `+${mv.quantityChange}`
                            : mv.quantityChange}
                        </span>
                      </div>
                      <div className="flex flex-wrap items-center gap-2 text-ui-caption text-ink-2">
                        <Badge
                          tone={
                            mv.movementType === "IMPORT"
                              ? "success"
                              : mv.movementType === "RECALL"
                              ? "danger"
                              : mv.movementType === "SALE"
                              ? "info"
                              : "warning"
                          }
                        >
                          {mv.movementType}
                        </Badge>
                        <span>Lô {mv.batchNumber}</span>
                        <span className="tabular-nums">
                          {formatDateTime(mv.createdAt)}
                        </span>
                      </div>
                    </div>
                  ))}
                </div>
              </>
            )}
          </UICard>
        </div>
      )}

      {/* Medicine Form Modal */}
      <Modal
        isOpen={medModalOpen}
        onClose={() => setMedModalOpen(false)}
        title={editingMed ? "Cập nhật thuốc" : "Thêm thuốc mới"}
        icon="science"
        maxWidthClass="max-w-md"
        footer={
          <>
            <Button variant="outlined" onClick={() => setMedModalOpen(false)}>
              Hủy
            </Button>
            <Button
              variant="filled"
              loading={medBusy}
              onClick={handleSaveMedicine}
            >
              {editingMed ? "Lưu thay đổi" : "Thêm thuốc"}
            </Button>
          </>
        }
      >
        <div className="space-y-3">
          <Select
            label="Danh mục"
            value={medCatId}
            onChange={(e) => setMedCatId(e.target.value)}
            options={categories.map((c) => ({
              value: String(c.id),
              label: c.name,
            }))}
          />
          <TextField
            label="Tên thuốc"
            required
            placeholder="vd: Paracetamol 500mg"
            value={medName}
            onChange={(e) => setMedName(e.target.value)}
          />
          <div className="grid grid-cols-2 gap-3">
            <TextField
              label="Đơn vị gốc"
              required
              value={medBaseUnit}
              onChange={(e) => setMedBaseUnit(e.target.value)}
            />
            <TextField
              label="Giá bán (VNĐ)"
              required
              type="number"
              min={0}
              value={medPrice}
              onChange={(e) => setMedPrice(e.target.value)}
            />
          </div>
          <div className="space-y-2 rounded-ui-control border border-hairline bg-canvas-subtle p-3">
            <p className="text-ui-caption font-medium text-ink">Ảnh sản phẩm</p>
            <div className="flex items-center gap-3">
              {medImageUrl ? (
                <img
                  src={medImageUrl}
                  alt="Xem trước ảnh thuốc"
                  className="h-16 w-16 shrink-0 rounded-ui-control border border-hairline bg-surface object-cover"
                />
              ) : (
                <div className="flex h-16 w-16 shrink-0 items-center justify-center rounded-ui-control border border-hairline bg-surface text-ink-3">
                  <Icon name="medication" size={28} />
                </div>
              )}
              <div className="flex flex-1 flex-wrap items-center gap-2">
                <label className="inline-flex h-8 cursor-pointer items-center gap-1.5 rounded-ui-control border border-hairline-strong bg-surface px-3 text-ui-callout font-medium text-ink transition-colors hover:bg-ink/[0.04]">
                  <Icon name="upload" size={16} />
                  <span>{medImageBusy ? "Đang xử lý…" : "Chọn ảnh từ máy"}</span>
                  <input
                    type="file"
                    accept="image/*"
                    disabled={medImageBusy}
                    className="sr-only"
                    onChange={async (e) => {
                      const file = e.target.files?.[0];
                      e.target.value = "";
                      if (!file) return;
                      setMedImageBusy(true);
                      try {
                        const dataUrl = await compressImageFileToDataUrl(file);
                        setMedImageUrl(dataUrl);
                      } catch (err) {
                        pushToast({
                          title: getErrorMessage(err, "Không thể tải ảnh lên"),
                          tone: "danger",
                        });
                      } finally {
                        setMedImageBusy(false);
                      }
                    }}
                  />
                </label>
                {medImageUrl && (
                  <Button
                    variant="danger-text"
                    size="sm"
                    onClick={() => setMedImageUrl("")}
                  >
                    Xóa ảnh
                  </Button>
                )}
              </div>
            </div>
            <TextField
              label="Hoặc dán link ảnh (https://...)"
              placeholder="https://example.com/thuoc.jpg"
              value={medImageUrl.startsWith("data:image/") ? "" : medImageUrl}
              onChange={(e) => setMedImageUrl(e.target.value)}
            />
            {medImageUrl.startsWith("data:image/") && (
              <p className="text-ui-caption text-ink-3">
                Đã chọn ảnh tải từ máy tính (đã tự động nén tối ưu).
              </p>
            )}
          </div>
        </div>
      </Modal>

      {/* Category Modal */}
      <Modal
        isOpen={catModalOpen}
        onClose={() => setCatModalOpen(false)}
        title={editingCat ? "Sửa danh mục thuốc" : "Thêm danh mục thuốc"}
        icon="category"
        maxWidthClass="max-w-sm"
        footer={
          <>
            <Button variant="outlined" onClick={() => setCatModalOpen(false)}>
              Hủy
            </Button>
            <Button
              variant="filled"
              loading={catBusy}
              onClick={handleSaveCategory}
            >
              {editingCat ? "Lưu thay đổi" : "Tạo danh mục"}
            </Button>
          </>
        }
      >
        <div className="space-y-3">
          <TextField
            label="Tên danh mục"
            required
            value={catName}
            onChange={(e) => {
              const v = e.target.value;
              setCatName(v);
              if (!editingCat) {
                setCatSlug(
                  v
                    .trim()
                    .toLowerCase()
                    .replace(/[^a-z0-9]+/g, "-")
                );
              }
            }}
          />
          <TextField
            label="Slug"
            required
            value={catSlug}
            onChange={(e) => setCatSlug(e.target.value)}
          />
        </div>
      </Modal>

      <ConfirmDialog
        isOpen={Boolean(deletingCat)}
        onClose={() => setDeletingCat(null)}
        title={`Xóa danh mục "${deletingCat?.name ?? ""}"`}
        description="Hành động này không thể hoàn tác. Bạn chắc chắn muốn xóa?"
        confirmLabel="Xóa"
        onConfirm={async () => {
          if (!deletingCat) return;
          try {
            await coreApi.deleteCategory(deletingCat.id);
            pushToast({ title: "Đã xóa danh mục", tone: "success" });
            setDeletingCat(null);
            loadMedicines();
          } catch (err) {
            pushToast({
              title: getErrorMessage(
                err,
                "Không thể xóa danh mục đang có thuốc"
              ),
              tone: "danger",
            });
          }
        }}
      />

      {/* Batches Modal */}
      <Modal
        isOpen={Boolean(batchMed)}
        onClose={() => setBatchMed(null)}
        title="Danh sách lô hàng"
        subtitle={
          batchMed
            ? `${batchMed.medicineName} · ĐVT: ${batchMed.baseUnit} · Khả dụng: ${batchMed.availableQuantity}`
            : ""
        }
        icon="layers"
        maxWidthClass="max-w-xl"
        footer={
          <Button variant="primary" onClick={() => setBatchMed(null)}>
            Đóng
          </Button>
        }
      >
        <div className="space-y-3">
          <Switch
            checked={onlyInStock}
            label="Chỉ hiển thị lô còn tồn"
            onChange={(v) => {
              setOnlyInStock(v);
              if (batchMed) openBatches(batchMed, v);
            }}
          />
          {batchesLoading ? (
            <div className="flex justify-center py-6">
              <Spinner size="md" className="text-accent-strong" />
            </div>
          ) : batches.length === 0 ? (
            <EmptyState
              icon="inventory_2"
              title="Chưa có lô thuốc nào"
              description="Chưa có lô hàng phù hợp với điều kiện lọc."
            />
          ) : (
            <ul className="divide-y divide-hairline rounded-ui-card border border-hairline">
              {batches.map((b) => (
                <li
                  key={b.batchId}
                  className="flex items-center justify-between gap-3 px-4 py-3"
                >
                  <div>
                    <div className="flex items-center gap-2">
                      <span className="text-ui-headline text-ink">
                        {b.batchNumber}
                      </span>
                      <Badge
                        tone={
                          b.isExpired
                            ? "danger"
                            : b.daysUntilExpiry <= 90
                            ? "warning"
                            : "success"
                        }
                      >
                        {b.isExpired
                          ? "Hết hạn"
                          : `Còn ${b.daysUntilExpiry} ngày`}
                      </Badge>
                    </div>
                    <p className="text-ui-subhead tabular-nums text-ink-2">
                      HSD: {formatDate(b.expiryDate)} · Tồn: {b.quantity}{" "}
                      {batchMed?.baseUnit}
                    </p>
                  </div>
                  {isManager && (
                    <Button
                      variant="outlined"
                      size="sm"
                      onClick={() => {
                        setAdjustBatch(b);
                        setAdjType("ADJUST");
                        setAdjQty("0");
                        setAdjReason("");
                      }}
                    >
                      Điều chỉnh
                    </Button>
                  )}
                </li>
              ))}
            </ul>
          )}
        </div>
      </Modal>

      {/* Adjust / Recall Modal */}
      <Modal
        isOpen={Boolean(adjustBatch)}
        onClose={() => setAdjustBatch(null)}
        title={`Điều chỉnh / Thu hồi lô ${adjustBatch?.batchNumber ?? ""}`}
        subtitle={`Tồn hiện tại: ${adjustBatch?.quantity ?? 0}`}
        icon="tune"
        maxWidthClass="max-w-sm"
        footer={
          <>
            <Button variant="outlined" onClick={() => setAdjustBatch(null)}>
              Hủy
            </Button>
            <Button
              variant="filled"
              onClick={async () => {
                if (!adjustBatch) return;
                const qty = Number(adjQty);
                if (!Number.isInteger(qty) || qty === 0) {
                  pushToast({
                    title: "Nhập số nguyên khác 0",
                    tone: "danger",
                  });
                  return;
                }
                try {
                  await coreApi.adjustStock({
                    batchId: adjustBatch.batchId,
                    movementType: adjType,
                    quantityChange: qty,
                    reason: adjReason.trim() || undefined,
                  });
                  pushToast({
                    title: "Đã cập nhật tồn kho lô",
                    tone: "success",
                  });
                  setAdjustBatch(null);
                  if (batchMed) openBatches(batchMed, onlyInStock);
                  loadMedicines();
                } catch (err) {
                  pushToast({ title: getErrorMessage(err), tone: "danger" });
                }
              }}
            >
              Xác nhận
            </Button>
          </>
        }
      >
        <div className="space-y-3">
          <SegmentedControl
            aria-label="Loại điều chỉnh kho"
            size="sm"
            value={adjType}
            onChange={(v) => {
              setAdjType(v);
              if (v === "RECALL" && adjustBatch) {
                setAdjQty(String(-adjustBatch.quantity));
              }
            }}
            options={[
              { value: "ADJUST", label: "Kiểm kê (ADJUST)" },
              { value: "RECALL", label: "Thu hồi (RECALL)" },
            ]}
          />
          <TextField
            label="Số lượng thay đổi (+ tăng / - giảm)"
            type="number"
            value={adjQty}
            onChange={(e) => setAdjQty(e.target.value)}
          />
          <TextField
            label="Lý do"
            multiline
            rows={2}
            value={adjReason}
            onChange={(e) => setAdjReason(e.target.value)}
          />
        </div>
      </Modal>

      {/* Unit Conversion Modal */}
      <Modal
        isOpen={Boolean(unitMed)}
        onClose={() => setUnitMed(null)}
        title="Quy đổi đơn vị tính"
        subtitle={
          unitMed ? `${unitMed.medicineName} (Gốc: ${unitMed.baseUnit})` : ""
        }
        icon="swap_horiz"
        maxWidthClass="max-w-lg"
        footer={
          <Button variant="primary" onClick={() => setUnitMed(null)}>
            Đóng
          </Button>
        }
      >
        {unitMed && (
          <div className="space-y-4">
            {units.length === 0 ? (
              <p className="text-ui-callout text-ink-2">
                Chưa có đơn vị quy đổi nào ngoài {unitMed.baseUnit}.
              </p>
            ) : (
              <ul className="divide-y divide-hairline rounded-ui-card border border-hairline">
                {units.map((u) => (
                  <li
                    key={u.id}
                    className="flex items-center justify-between px-4 py-2.5"
                  >
                    <div>
                      <p className="text-ui-headline text-ink">{u.unitName}</p>
                      <p className="text-ui-caption text-ink-2">
                        1 {u.unitName} = {u.factor} {unitMed.baseUnit}
                      </p>
                    </div>
                    {isManager && (
                      <div className="inline-flex gap-1">
                        <IconButton
                          icon="edit"
                          size="sm"
                          ariaLabel="Sửa"
                          onClick={() => {
                            setUnitEditingId(u.id);
                            setUnitName(u.unitName);
                            setUnitFactor(String(u.factor));
                          }}
                        />
                        <IconButton
                          icon="delete"
                          size="sm"
                          ariaLabel="Xóa"
                          className="text-danger-text hover:bg-danger/[0.12]"
                          onClick={async () => {
                            try {
                              await coreApi.deleteUnitConversion(u.id);
                              setUnits(
                                await coreApi.getUnitConversions(
                                  unitMed.medicineId
                                )
                              );
                            } catch (err) {
                              pushToast({
                                title: getErrorMessage(err),
                                tone: "danger",
                              });
                            }
                          }}
                        />
                      </div>
                    )}
                  </li>
                ))}
              </ul>
            )}

            {isManager && (
              <div className="flex flex-wrap items-end gap-2">
                <div className="min-w-[140px] flex-1">
                  <TextField
                    label={unitEditingId ? "Sửa tên đơn vị" : "Tên đơn vị mới"}
                    placeholder="Vỉ / Hộp"
                    value={unitName}
                    onChange={(e) => setUnitName(e.target.value)}
                  />
                </div>
                <div className="w-24">
                  <TextField
                    label="Hệ số"
                    type="number"
                    min={1}
                    value={unitFactor}
                    onChange={(e) => setUnitFactor(e.target.value)}
                  />
                </div>
                <Button
                  variant="filled"
                  onClick={async () => {
                    if (!unitName.trim() || Number(unitFactor) <= 0) return;
                    try {
                      if (unitEditingId) {
                        await coreApi.updateUnitConversion(unitEditingId, {
                          medicineId: unitMed.medicineId,
                          unitName: unitName.trim(),
                          factor: Number(unitFactor),
                        });
                      } else {
                        await coreApi.createUnitConversion({
                          medicineId: unitMed.medicineId,
                          unitName: unitName.trim(),
                          factor: Number(unitFactor),
                        });
                      }
                      setUnitEditingId(null);
                      setUnitName("");
                      setUnitFactor("10");
                      setUnits(
                        await coreApi.getUnitConversions(unitMed.medicineId)
                      );
                    } catch (err) {
                      pushToast({ title: getErrorMessage(err), tone: "danger" });
                    }
                  }}
                >
                  {unitEditingId ? "Lưu" : "Thêm"}
                </Button>
              </div>
            )}

            {units.length > 0 && (
              <div className="space-y-2 border-t border-hairline pt-3">
                <p className="text-ui-subhead text-ink">Tính quy đổi nhanh</p>
                <div className="flex items-end gap-2">
                  <div className="flex-1">
                    <TextField
                      label={`Số lượng (${units[0].unitName})`}
                      type="number"
                      min={1}
                      value={convQty}
                      onChange={(e) => setConvQty(e.target.value)}
                    />
                  </div>
                  <Button
                    variant="outlined"
                    onClick={async () => {
                      try {
                        const r = await coreApi.convertUnit({
                          medicineId: unitMed.medicineId,
                          unitName: units[0].unitName,
                          quantity: Number(convQty) || 1,
                        });
                        setConvResult(
                          `${r.quantity} ${r.unitName} = ${r.baseQuantity} ${r.baseUnit}`
                        );
                      } catch (err) {
                        pushToast({
                          title: getErrorMessage(err),
                          tone: "danger",
                        });
                      }
                    }}
                  >
                    Quy đổi
                  </Button>
                </div>
                {convResult && (
                  <Badge tone="info" dot={false}>
                    {convResult}
                  </Badge>
                )}
              </div>
            )}
          </div>
        )}
      </Modal>
    </div>
  );
}
