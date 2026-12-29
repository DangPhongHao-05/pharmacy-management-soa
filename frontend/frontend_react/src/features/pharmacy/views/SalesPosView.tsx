import { useCallback, useEffect, useMemo, useRef, useState } from "react";
import {
  Pagination,
  SearchField,
  SegmentedControl,
  UICard,
  useToast,
} from "@/components/lg";
import {
  Badge,
  Button,
  ConfirmDialog,
  Drawer,
  EmptyState,
  Icon,
  IconButton,
  Modal,
  PageHeader,
  Select,
  Spinner,
  TextField,
} from "@/components/ui";
import { AuthApi } from "@/features/auth/api/AuthApi";
import { useAuth } from "@/features/auth/context/AuthContext";
import { isManagerRole } from "@/features/auth/utils/roles";
import { coreApi } from "../api/coreApi";
import { salesApi } from "../api/salesApi";
import type {
  BatchDetail,
  CustomerLoyalty,
  InvoicePayload,
  MedicineStockSummary,
  MedicineUnit,
  PaymentMethod,
  PaymentRecord,
  PayosIntent,
  SaleOrder,
  ZaloLinkOtp,
} from "../types/pharmacy";
import {
  formatDate,
  formatDateTime,
  formatVnd,
  getErrorMessage,
} from "../utils/format";

interface CartItem {
  medicine: MedicineStockSummary;
  batch: BatchDetail;
  unitName: string;
  medicineUnitId?: number;
  conversionFactor: number;
  quantity: number;
  unitPrice: number;
}

const PAGE_SIZE = 20;

const PAYMENT_METHODS: Array<{ value: PaymentMethod; label: string }> = [
  { value: "CASH", label: "Tiền mặt" },
  { value: "BANK_TRANSFER", label: "Chuyển khoản" },
  { value: "CARD", label: "Thẻ" },
  { value: "E_WALLET", label: "Ví điện tử" },
  { value: "PAYOS", label: "VietQR payOS" },
];

export function SalesPosView() {
  const pushToast = useToast();
  const { user } = useAuth();
  const isManager = isManagerRole(user?.role);
  const [tab, setTab] = useState<"pos" | "history">("pos");

  // Catalog & cart
  const [medicines, setMedicines] = useState<MedicineStockSummary[]>([]);
  const [priceMap, setPriceMap] = useState<Map<number, number>>(new Map());
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState("");
  const [cart, setCart] = useState<CartItem[]>([]);
  const [discountInput, setDiscountInput] = useState("0");
  const [customerPhone, setCustomerPhone] = useState("");
  const [customerName, setCustomerName] = useState("");
  const [matchedCustomer, setMatchedCustomer] = useState<CustomerLoyalty | null>(null);
  const [customerLookupStatus, setCustomerLookupStatus] = useState<
    "idle" | "loading" | "found" | "not_found"
  >("idle");
  const [otpModalCustomer, setOtpModalCustomer] =
    useState<CustomerLoyalty | null>(null);
  const [otpData, setOtpData] = useState<ZaloLinkOtp | null>(null);
  const [otpLoading, setOtpLoading] = useState(false);
  const [otpIssuing, setOtpIssuing] = useState(false);
  const [submitting, setSubmitting] = useState(false);

  // Batch picker modal
  const [pickingMed, setPickingMed] = useState<MedicineStockSummary | null>(
    null
  );
  const [pickerBatches, setPickerBatches] = useState<BatchDetail[]>([]);
  const [pickerUnits, setPickerUnits] = useState<MedicineUnit[]>([]);
  const [pickerLoading, setPickerLoading] = useState(false);
  const [selBatchId, setSelBatchId] = useState("");
  const [selUnitName, setSelUnitName] = useState("");
  const [selQty, setSelQty] = useState("1");
  const [selPrice, setSelPrice] = useState("0");
  const [redeemPointsInput, setRedeemPointsInput] = useState("0");
  const [refundTarget, setRefundTarget] = useState<SaleOrder | null>(null);
  const [refundBusy, setRefundBusy] = useState(false);

  // History & filters
  const [history, setHistory] = useState<SaleOrder[]>([]);
  const [staffMap, setStaffMap] = useState<Map<number, string>>(new Map());
  const [totalSales, setTotalSales] = useState(0);
  const [page, setPage] = useState(0);
  const [statusFilter, setStatusFilter] = useState("");
  const [payFilter, setPayFilter] = useState("");
  const [fromDate, setFromDate] = useState("");
  const [toDate, setToDate] = useState("");
  const [historyLoading, setHistoryLoading] = useState(false);

  // Payment modal
  const [payingSale, setPayingSale] = useState<SaleOrder | null>(null);
  const [payMethod, setPayMethod] = useState<PaymentMethod>("CASH");
  const [cashReceived, setCashReceived] = useState("");
  const [txRef, setTxRef] = useState("");
  const [payingBusy, setPayingBusy] = useState(false);

  // payOS QR modal
  const [payosIntent, setPayosIntent] = useState<PayosIntent | null>(null);
  const [payosSale, setPayosSale] = useState<SaleOrder | null>(null);
  const pollRef = useRef<number | null>(null);

  // Detail drawer & invoice modal
  const [detailOrder, setDetailOrder] = useState<SaleOrder | null>(null);
  const [detailPayments, setDetailPayments] = useState<PaymentRecord[]>([]);
  const [detailLoading, setDetailLoading] = useState(false);
  const [invoiceData, setInvoiceData] = useState<InvoicePayload | null>(null);
  const [cancelTarget, setCancelTarget] = useState<SaleOrder | null>(null);
  const [cancelBusy, setCancelBusy] = useState(false);

  const stopPolling = useCallback(() => {
    if (pollRef.current !== null) {
      window.clearInterval(pollRef.current);
      pollRef.current = null;
    }
  }, []);

  useEffect(() => () => stopPolling(), [stopPolling]);

  const loadCatalog = useCallback(async () => {
    setLoading(true);
    try {
      const [stocks, catalog] = await Promise.all([
        coreApi.getStocks(),
        coreApi.getMedicines().catch(() => []),
      ]);
      const pMap = new Map<number, number>();
      for (const m of catalog) {
        pMap.set(m.id, m.salePrice);
      }
      setPriceMap(pMap);
      setMedicines(
        stocks.map((s) => ({
          ...s,
          salePrice: pMap.get(s.medicineId) ?? s.salePrice ?? 0,
        }))
      );
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không tải được danh mục thuốc"),
        tone: "danger",
      });
    } finally {
      setLoading(false);
    }
  }, [pushToast]);

  const loadHistory = useCallback(
    async (pageIdx = page) => {
      setHistoryLoading(true);
      try {
        const res = await salesApi.listSales({
          limit: PAGE_SIZE,
          offset: pageIdx * PAGE_SIZE,
          status: statusFilter || undefined,
          paymentStatus: payFilter || undefined,
          fromDate: fromDate || undefined,
          toDate: toDate || undefined,
        });
        setHistory(res.items);
        setTotalSales(res.total);
      } catch (err) {
        pushToast({
          title: getErrorMessage(err, "Không tải được lịch sử đơn"),
          tone: "danger",
        });
      } finally {
        setHistoryLoading(false);
      }
    },
    [page, statusFilter, payFilter, fromDate, toDate, pushToast]
  );

  useEffect(() => {
    const id = window.setTimeout(() => void loadCatalog(), 0);
    return () => window.clearTimeout(id);
  }, [loadCatalog]);

  useEffect(() => {
    const id = window.setTimeout(() => void loadHistory(page), 0);
    return () => window.clearTimeout(id);
  }, [loadHistory, page]);

  const filteredMeds = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q) return medicines;
    return medicines.filter((m) => m.medicineName.toLowerCase().includes(q));
  }, [medicines, search]);

  const subtotal = useMemo(
    () => cart.reduce((sum, it) => sum + it.quantity * it.unitPrice, 0),
    [cart]
  );
  const discountAmount = Math.max(0, Number(discountInput) || 0);
  const REDEEM_VND_PER_POINT = 1000;
  const maxRedeemPoints = matchedCustomer
    ? Math.min(
        matchedCustomer.totalPoints,
        Math.floor(Math.max(0, subtotal - discountAmount) / REDEEM_VND_PER_POINT)
      )
    : 0;
  const redeemPoints = Math.min(
    maxRedeemPoints,
    Math.max(0, Math.floor(Number(redeemPointsInput) || 0))
  );
  const pointDiscountAmount = redeemPoints * REDEEM_VND_PER_POINT;
  const total = Math.max(0, subtotal - discountAmount - pointDiscountAmount);

  const openPicker = async (med: MedicineStockSummary) => {
    setPickingMed(med);
    setPickerLoading(true);
    setSelQty("1");
    const basePrice = priceMap.get(med.medicineId) ?? med.salePrice ?? 0;
    setSelPrice(String(basePrice > 0 ? basePrice : 0));
    try {
      const [batches, units] = await Promise.all([
        coreApi.getMedicineBatches(med.medicineId, true),
        coreApi.getUnitConversions(med.medicineId).catch(() => []),
      ]);
      const valid = batches.filter((b) => !b.isExpired && b.quantity > 0);
      setPickerBatches(valid);
      setPickerUnits(units);
      setSelBatchId(valid[0] ? String(valid[0].batchId) : "");
      setSelUnitName(med.baseUnit);
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không tải được danh sách lô"),
        tone: "danger",
      });
    } finally {
      setPickerLoading(false);
    }
  };

  const handleAddToCart = () => {
    if (!pickingMed) return;
    const batch = pickerBatches.find((b) => String(b.batchId) === selBatchId);
    if (!batch) {
      pushToast({ title: "Vui lòng chọn lô thuốc khả dụng", tone: "danger" });
      return;
    }
    const unitObj = pickerUnits.find((u) => u.unitName === selUnitName);
    const factor = unitObj?.factor ?? 1;
    const qty = Number(selQty);
    const basePrice = priceMap.get(pickingMed.medicineId) ?? pickingMed.salePrice ?? 0;
    const price = isManager
      ? Number(selPrice)
      : basePrice > 0
      ? basePrice * factor
      : 0;
    if (!Number.isInteger(qty) || qty <= 0) {
      pushToast({
        title: "Số lượng phải là số nguyên dương",
        tone: "danger",
      });
      return;
    }
    if (!Number.isFinite(price) || price <= 0) {
      pushToast({
        title: isManager
          ? "Đơn giá phải lớn hơn 0"
          : "Thuốc chưa có giá bán niêm yết hợp lệ. Vui lòng báo Quản lý.",
        tone: "danger",
      });
      return;
    }
    if (qty * factor > batch.quantity) {
      pushToast({
        title: `Số lượng quy đổi (${qty * factor}) vượt tồn lô (${batch.quantity} ${pickingMed.baseUnit})`,
        tone: "danger",
      });
      return;
    }
    setCart((prev) => [
      ...prev,
      {
        medicine: pickingMed,
        batch,
        unitName: selUnitName || pickingMed.baseUnit,
        medicineUnitId: unitObj?.id,
        conversionFactor: factor,
        quantity: qty,
        unitPrice: price,
      },
    ]);
    setPickingMed(null);
  };

  const updateCartQty = (idx: number, next: number) => {
    if (next <= 0) {
      setCart((prev) => prev.filter((_, i) => i !== idx));
      return;
    }
    const item = cart[idx];
    if (next * item.conversionFactor > item.batch.quantity) {
      pushToast({
        title: `Vượt tồn lô (${item.batch.quantity} ${item.medicine.baseUnit})`,
        tone: "danger",
      });
      return;
    }
    setCart((prev) =>
      prev.map((it, i) => (i === idx ? { ...it, quantity: next } : it))
    );
  };

  const openPayment = (sale: SaleOrder) => {
    setPayingSale(sale);
    setPayMethod("CASH");
    setCashReceived(String(Math.round(sale.totalPrice)));
    setTxRef("");
  };

  const resetCustomer = useCallback(() => {
    setCustomerPhone("");
    setCustomerName("");
    setMatchedCustomer(null);
    setCustomerLookupStatus("idle");
    setRedeemPointsInput("0");
  }, []);

  const openOtpModal = async (customer: CustomerLoyalty) => {
    setOtpModalCustomer(customer);
    setOtpData(null);
    setOtpLoading(true);
    try {
      const res = await salesApi.getCustomerZaloOtp(customer.id);
      setOtpData(res.otp);
      if (res.zaloLinked) {
        pushToast({
          title: `SĐT ${customer.phone} đã liên kết Zalo`,
          tone: "info",
        });
        setMatchedCustomer((prev) =>
          prev && prev.id === customer.id ? { ...prev, zaloLinked: true } : prev
        );
        setOtpModalCustomer(null);
      }
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không tải được mã OTP Zalo"),
        tone: "danger",
      });
    } finally {
      setOtpLoading(false);
    }
  };

  const handleIssueOtp = async () => {
    if (!otpModalCustomer) return;
    setOtpIssuing(true);
    try {
      const res = await salesApi.issueCustomerZaloOtp(otpModalCustomer.id);
      setOtpData(res.otp);
      pushToast({
        title: "Đã tạo mã OTP 6 số mới",
        tone: "success",
      });
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không thể cấp mã OTP"),
        tone: "danger",
      });
    } finally {
      setOtpIssuing(false);
    }
  };

  const lookupCustomerByPhone = useCallback(
    async (rawPhone: string) => {
      const trimmed = rawPhone.trim();
      if (!trimmed) {
        setMatchedCustomer(null);
        setCustomerLookupStatus("idle");
        return;
      }
      setCustomerLookupStatus("loading");
      try {
        const res = await salesApi.listCustomers({ phone: trimmed, limit: 1 });
        if (res.items[0]) {
          setMatchedCustomer(res.items[0]);
          setCustomerName(res.items[0].fullName ?? "");
          setCustomerLookupStatus("found");
        } else {
          setMatchedCustomer(null);
          setCustomerLookupStatus("not_found");
        }
      } catch (err) {
        setMatchedCustomer(null);
        setCustomerLookupStatus("idle");
        pushToast({
          title: getErrorMessage(err, "Số điện thoại không hợp lệ"),
          tone: "danger",
        });
      }
    },
    [pushToast]
  );

  const handleCheckout = async () => {
    if (cart.length === 0) return;
    setSubmitting(true);
    try {
      const trimmedPhone = customerPhone.trim();
      const trimmedName = customerName.trim();
      const created = await salesApi.createSale({
        items: cart.map((c) => ({
          medicineId: c.medicine.medicineId,
          batchId: c.batch.batchId,
          medicineName: c.medicine.medicineName,
          medicineUnitId: c.medicineUnitId,
          unitName: c.unitName,
          conversionFactor: c.conversionFactor,
          quantity: c.quantity,
          unitPrice: c.unitPrice,
        })),
        discountAmount,
        redeemPoints: redeemPoints > 0 ? redeemPoints : undefined,
        customerPhone: trimmedPhone || undefined,
        customerName:
          trimmedPhone && !matchedCustomer && trimmedName
            ? trimmedName
            : undefined,
      });
      setCart([]);
      setDiscountInput("0");
      resetCustomer();
      pushToast({ title: `Đã tạo đơn #${created.id}`, tone: "success" });
      loadHistory(0);
      setPage(0);
      openPayment(created);
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Tạo đơn thất bại"),
        tone: "danger",
      });
    } finally {
      setSubmitting(false);
    }
  };

  const openInvoice = async (saleId: number) => {
    try {
      const data = await salesApi.getInvoice(saleId);
      setInvoiceData(data);
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không tải được hóa đơn"),
        tone: "danger",
      });
    }
  };

  const startPayosFlow = async (sale: SaleOrder) => {
    try {
      const intent = await salesApi.createPayosPayment(sale.id);
      setPayosSale(sale);
      setPayosIntent(intent);
      stopPolling();
      pollRef.current = window.setInterval(async () => {
        try {
          const updated = await salesApi.getPayosStatus(sale.id, intent.id);
          setPayosIntent(updated);
          if (
            updated.status === "PAID" ||
            updated.payment?.paymentStatus === "PAID"
          ) {
            stopPolling();
            pushToast({
              title: `Đã nhận thanh toán VietQR đơn #${sale.id}`,
              tone: "success",
            });
            setPayosIntent(null);
            setPayosSale(null);
            loadHistory(page);
            openInvoice(sale.id);
          }
        } catch {
          // ignore transient poll error
        }
      }, 3000);
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không tạo được giao dịch payOS"),
        tone: "danger",
      });
    }
  };

  const handleConfirmPayment = async () => {
    if (!payingSale) return;
    if (payMethod === "PAYOS") {
      const s = payingSale;
      setPayingSale(null);
      await startPayosFlow(s);
      return;
    }

    const needsRef =
      payMethod === "BANK_TRANSFER" ||
      payMethod === "CARD" ||
      payMethod === "E_WALLET";
    if (payMethod === "CASH") {
      const received = Number(cashReceived) || 0;
      if (received < payingSale.totalPrice) {
        pushToast({
          title: "Tiền khách đưa chưa đủ tổng thanh toán",
          tone: "danger",
        });
        return;
      }
    } else if (needsRef && !txRef.trim()) {
      pushToast({
        title: "Vui lòng nhập mã tham chiếu giao dịch",
        tone: "danger",
      });
      return;
    }

    setPayingBusy(true);
    try {
      const res = await salesApi.createPayment(payingSale.id, {
        method: payMethod,
        amount: payingSale.totalPrice,
        cashReceived: payMethod === "CASH" ? Number(cashReceived) : undefined,
        transactionReference: needsRef ? txRef.trim() : undefined,
      });
      const saleId = payingSale.id;
      setPayingSale(null);
      if (res.loyalty && res.loyalty.pointsEarned > 0) {
        pushToast({
          title: `Thanh toán thành công đơn #${saleId} (+${res.loyalty.pointsEarned} điểm · Tổng ${res.loyalty.totalPoints} điểm)`,
          tone: "success",
        });
      } else {
        pushToast({
          title: `Thanh toán thành công đơn #${saleId}`,
          tone: "success",
        });
      }
      loadHistory(page);
      loadCatalog();
      openInvoice(saleId);
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Thanh toán thất bại"),
        tone: "danger",
      });
    } finally {
      setPayingBusy(false);
    }
  };

  const openDetail = async (saleId: number) => {
    setDetailLoading(true);
    setDetailOrder(null);
    setDetailPayments([]);
    try {
      const [sale, payments] = await Promise.all([
        salesApi.getSale(saleId),
        salesApi
          .getSalePayments(saleId)
          .catch(() => ({ saleId, total: 0, items: [] })),
      ]);
      setDetailOrder(sale);
      setDetailPayments(payments.items);
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không tải được chi tiết đơn"),
        tone: "danger",
      });
    } finally {
      setDetailLoading(false);
    }
  };

  const handleCancelSale = async () => {
    if (!cancelTarget) return;
    setCancelBusy(true);
    try {
      await salesApi.cancelSale(cancelTarget.id);
      pushToast({
        title: `Đã hủy đơn #${cancelTarget.id}`,
        tone: "success",
      });
      setCancelTarget(null);
      loadHistory(page);
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không thể hủy đơn"),
        tone: "danger",
      });
    } finally {
      setCancelBusy(false);
    }
  };

  const handleRefundSale = async () => {
    if (!refundTarget) return;
    setRefundBusy(true);
    try {
      await salesApi.refundSale(
        refundTarget.id,
        "Hoàn tiền / trả hàng từ màn POS"
      );
      pushToast({
        title: `Đã hoàn tiền và hoàn kho đơn #${refundTarget.id}`,
        tone: "success",
      });
      setRefundTarget(null);
      setDetailOrder(null);
      loadHistory(page);
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không thể hoàn tiền đơn"),
        tone: "danger",
      });
    } finally {
      setRefundBusy(false);
    }
  };

  const getSellerLabel = useCallback(
    (creatorUserId?: number, creatorUsername?: string | null): string => {
      if (creatorUserId && staffMap.has(creatorUserId)) {
        return staffMap.get(creatorUserId)!;
      }
      if (creatorUsername && creatorUsername.trim()) {
        return creatorUsername.trim();
      }
      if (user && creatorUserId && user.id === creatorUserId) {
        return user.display_name || user.username;
      }
      return creatorUserId ? `NV #${creatorUserId}` : "—";
    },
    [staffMap, user]
  );

  useEffect(() => {
    if (!isManager) return;
    let active = true;
    AuthApi.getUsers()
      .then((res) => {
        if (!active) return;
        const map = new Map<number, string>();
        for (const u of res.data ?? []) {
          if (u.id) {
            map.set(u.id, u.display_name?.trim() || u.username);
          }
        }
        setStaffMap(map);
      })
      .catch(() => {
        // Bỏ qua nếu không tải được danh sách nhân viên
      });
    return () => {
      active = false;
    };
  }, [isManager]);

  const totalPages = Math.max(1, Math.ceil(totalSales / PAGE_SIZE));

  return (
    <div className="space-y-5">
      <PageHeader
        title="Bán hàng (POS)"
        description="Lập đơn bán lẻ theo lô FEFO, thu tiền đa phương thức và tra cứu lịch sử hóa đơn"
        actions={
          <>
            <SegmentedControl
              aria-label="Chế độ bán hàng"
              size="sm"
              value={tab}
              onChange={setTab}
              options={[
                { value: "pos", label: "Bán hàng (POS)" },
                { value: "history", label: `Lịch sử (${totalSales})` },
              ]}
            />
            <Button
              variant="outlined"
              size="sm"
              icon="refresh"
              onClick={() => (tab === "pos" ? loadCatalog() : loadHistory(page))}
            >
              Làm mới
            </Button>
          </>
        }
      />

      {tab === "pos" ? (
        <div className="grid grid-cols-1 gap-app-gap lg:grid-cols-3">
          {/* Catalog */}
          <div className="space-y-3 lg:col-span-2">
            <SearchField
              value={search}
              onChange={setSearch}
              placeholder="Tìm tên thuốc cần bán…"
            />
            <UICard padded={false}>
              {loading ? (
                <div className="flex flex-col items-center justify-center space-y-3 py-16 text-ink-2">
                  <Spinner size="lg" className="text-accent-strong" />
                  <p className="text-ui-body font-medium">
                    Đang tải danh mục thuốc…
                  </p>
                </div>
              ) : filteredMeds.length === 0 ? (
                <EmptyState
                  icon="search_off"
                  title="Không tìm thấy thuốc phù hợp"
                  description="Thử thay đổi từ khóa tìm kiếm."
                />
              ) : (
                <div className="max-h-[60dvh] divide-y divide-hairline overflow-y-auto">
                  {filteredMeds.map((m) => {
                    const available = m.availableQuantity > 0;
                    const price =
                      priceMap.get(m.medicineId) ?? m.salePrice ?? 5000;
                    return (
                      <button
                        key={m.medicineId}
                        type="button"
                        disabled={!available}
                        onClick={() => openPicker(m)}
                        className="flex w-full cursor-pointer items-center justify-between gap-3 px-card-ui py-3 text-left transition-colors hover:bg-ink/[0.03] disabled:cursor-not-allowed disabled:opacity-50"
                      >
                        <div className="flex min-w-0 items-center gap-3">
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
                            <p className="text-ui-subhead text-ink-2">
                              ĐVT: {m.baseUnit} · Khả dụng:{" "}
                              <span className="font-medium tabular-nums">
                                {m.availableQuantity}
                              </span>
                            </p>
                          </div>
                        </div>
                        <div className="flex shrink-0 flex-col items-end gap-1">
                          <span className="text-ui-headline tabular-nums text-ink">
                            {formatVnd(price)}
                          </span>
                          <Badge tone={available ? "success" : "danger"}>
                            {available ? "Còn hàng" : "Hết hàng"}
                          </Badge>
                        </div>
                      </button>
                    );
                  })}
                </div>
              )}
            </UICard>
          </div>

          {/* Cart */}
          <UICard padded={false} className="flex flex-col">
            <div className="flex items-center justify-between border-b border-hairline px-card-ui py-3.5">
              <h2 className="text-ui-title-3 text-ink">
                Giỏ hàng ({cart.length})
              </h2>
              {cart.length > 0 && (
                <Button
                  variant="danger-text"
                  size="sm"
                  onClick={() => {
                    setCart([]);
                    setDiscountInput("0");
                    resetCustomer();
                  }}
                >
                  Xóa hết
                </Button>
              )}
            </div>

            <div className="max-h-[42dvh] flex-1 divide-y divide-hairline overflow-y-auto">
              {cart.length === 0 ? (
                <p className="px-card-ui py-10 text-center text-ui-callout text-ink-2">
                  Chọn thuốc bên trái để thêm vào giỏ hàng.
                </p>
              ) : (
                cart.map((item, idx) => (
                  <div
                    key={`${item.batch.batchId}-${idx}`}
                    className="space-y-2 px-card-ui py-3"
                  >
                    <div className="flex items-start justify-between gap-2">
                      <div className="min-w-0">
                        <p className="truncate text-ui-headline text-ink">
                          {item.medicine.medicineName}
                        </p>
                        <p className="text-ui-caption text-ink-2">
                          Lô {item.batch.batchNumber} ·{" "}
                          {formatVnd(item.unitPrice)}/{item.unitName}
                        </p>
                      </div>
                      <IconButton
                        icon="close"
                        size="sm"
                        ariaLabel="Xóa dòng"
                        onClick={() =>
                          setCart((p) => p.filter((_, i) => i !== idx))
                        }
                      />
                    </div>
                    <div className="flex items-center justify-between">
                      <div className="inline-flex items-center rounded-ui-control border border-hairline-strong bg-surface-2">
                        <button
                          type="button"
                          className="cursor-pointer px-2 py-1 text-ui-callout text-ink-2 hover:text-ink"
                          onClick={() => updateCartQty(idx, item.quantity - 1)}
                          aria-label="Giảm số lượng"
                        >
                          -
                        </button>
                        <span className="min-w-[2rem] text-center text-ui-callout font-semibold tabular-nums">
                          {item.quantity}
                        </span>
                        <button
                          type="button"
                          className="cursor-pointer px-2 py-1 text-ui-callout text-ink-2 hover:text-ink"
                          onClick={() => updateCartQty(idx, item.quantity + 1)}
                          aria-label="Tăng số lượng"
                        >
                          +
                        </button>
                      </div>
                      <span className="text-ui-headline tabular-nums">
                        {formatVnd(item.quantity * item.unitPrice)}
                      </span>
                    </div>
                  </div>
                ))
              )}
            </div>

            <div className="space-y-3 border-t border-hairline p-card-ui">
              <div className="space-y-2">
                <form
                  className="flex items-end gap-2"
                  onSubmit={(e) => {
                    e.preventDefault();
                    void lookupCustomerByPhone(customerPhone);
                  }}
                >
                  <div className="min-w-0 flex-1">
                    <TextField
                      label="Khách hàng tích điểm (tuỳ chọn)"
                      type="tel"
                      placeholder="SĐT khách hàng (vd: 0901234567)"
                      value={customerPhone}
                      onChange={(e) => {
                        setCustomerPhone(e.target.value);
                        if (customerLookupStatus !== "idle") {
                          setMatchedCustomer(null);
                          setCustomerLookupStatus("idle");
                        }
                      }}
                    />
                  </div>
                  <Button
                    type="submit"
                    variant="outlined"
                    size="sm"
                    loading={customerLookupStatus === "loading"}
                    disabled={!customerPhone.trim()}
                  >
                    Tra
                  </Button>
                </form>

                {customerLookupStatus === "found" && matchedCustomer && (
                  <div className="flex items-center justify-between gap-2 rounded-ui-control border border-hairline bg-surface-2 px-3 py-2 text-ui-caption">
                    <div className="min-w-0 space-y-0.5">
                      <p className="truncate font-semibold text-ink">
                        {matchedCustomer.fullName || matchedCustomer.phone} ·{" "}
                        <span className="tabular-nums text-accent-strong">
                          {matchedCustomer.totalPoints} điểm
                        </span>
                      </p>
                      <div className="flex flex-wrap items-center gap-1.5">
                        <Badge
                          tone={matchedCustomer.zaloLinked ? "success" : "neutral"}
                        >
                          {matchedCustomer.zaloLinked
                            ? "Đã liên kết Zalo"
                            : "Chưa liên kết Zalo"}
                        </Badge>
                        {!matchedCustomer.zaloLinked && (
                          <Button
                            variant="outlined"
                            size="sm"
                            onClick={() => void openOtpModal(matchedCustomer)}
                          >
                            OTP Zalo
                          </Button>
                        )}
                      </div>
                    </div>
                    <IconButton
                      icon="close"
                      size="sm"
                      ariaLabel="Bỏ chọn khách hàng"
                      onClick={resetCustomer}
                    />
                  </div>
                )}

                {customerLookupStatus === "not_found" && (
                  <div className="space-y-1.5">
                    <TextField
                      label="Tên khách hàng (khách mới)"
                      placeholder="Nhập họ tên nếu có"
                      value={customerName}
                      onChange={(e) => setCustomerName(e.target.value)}
                      supportingText="Khách mới — tự tạo tài khoản tích điểm khi lập đơn."
                    />
                  </div>
                )}
              </div>

              {matchedCustomer && matchedCustomer.totalPoints > 0 && (
                <TextField
                  label={`Đổi điểm tích lũy (tối đa ${maxRedeemPoints} điểm)`}
                  type="number"
                  min={0}
                  max={maxRedeemPoints}
                  value={redeemPointsInput}
                  onChange={(e) => setRedeemPointsInput(e.target.value)}
                  supportingText={
                    redeemPoints > 0
                      ? `Giảm ${formatVnd(pointDiscountAmount)} từ ${redeemPoints} điểm (1 điểm = 1.000đ).`
                      : `Hiện có ${matchedCustomer.totalPoints} điểm (1 điểm = 1.000đ).`
                  }
                />
              )}
              <TextField
                label="Giảm giá (VNĐ)"
                type="number"
                min={0}
                value={discountInput}
                onChange={(e) => setDiscountInput(e.target.value)}
              />
              <div className="space-y-1 text-ui-callout">
                <div className="flex justify-between text-ink-2">
                  <span>Tạm tính</span>
                  <span className="tabular-nums">{formatVnd(subtotal)}</span>
                </div>
                <div className="flex justify-between text-ink-2">
                  <span>Giảm giá</span>
                  <span className="tabular-nums">
                    -{formatVnd(discountAmount)}
                  </span>
                </div>
                {pointDiscountAmount > 0 && (
                  <div className="flex justify-between text-ink-2">
                    <span>Đổi điểm ({redeemPoints} điểm)</span>
                    <span className="tabular-nums text-accent-strong">
                      -{formatVnd(pointDiscountAmount)}
                    </span>
                  </div>
                )}
                <div className="flex justify-between border-t border-hairline pt-2 text-ui-title-3 text-ink">
                  <span>Tổng thanh toán</span>
                  <span className="tabular-nums">{formatVnd(total)}</span>
                </div>
              </div>
              <Button
                variant="filled"
                className="w-full justify-center"
                disabled={cart.length === 0}
                loading={submitting}
                onClick={handleCheckout}
              >
                Tạo đơn & Thanh toán
              </Button>
            </div>
          </UICard>
        </div>
      ) : (
        <div className="space-y-4">
          {/* Flat Inline Filter Toolbar */}
          <div className="flex flex-wrap items-center gap-2">
            <Select
              size="sm"
              inlineLabel="Trạng thái:"
              aria-label="Lọc trạng thái đơn bán"
              value={statusFilter}
              onChange={(e) => {
                setStatusFilter(e.target.value);
                setPage(0);
              }}
              options={[
                { value: "", label: "Tất cả" },
                { value: "PENDING", label: "Chờ xử lý" },
                { value: "COMPLETED", label: "Hoàn tất" },
                { value: "CANCELLED", label: "Đã hủy" },
              ]}
            />
            <Select
              size="sm"
              inlineLabel="Thanh toán:"
              aria-label="Lọc trạng thái thanh toán"
              value={payFilter}
              onChange={(e) => {
                setPayFilter(e.target.value);
                setPage(0);
              }}
              options={[
                { value: "", label: "Tất cả" },
                { value: "PENDING", label: "Chờ thu" },
                { value: "PARTIAL", label: "Một phần" },
                { value: "PAID", label: "Đã trả" },
                { value: "REFUNDED", label: "Hoàn tiền" },
              ]}
            />
            <div className="flex items-center gap-2">
              <input
                type="date"
                aria-label="Từ ngày"
                value={fromDate}
                onChange={(e) => {
                  setFromDate(e.target.value);
                  setPage(0);
                }}
                className="h-8 rounded-ui-control border border-hairline-strong bg-surface px-2.5 text-ui-callout text-ink focus:outline-none focus:ring-2 focus:ring-accent-strong"
              />
              <span className="text-ui-caption text-ink-3">—</span>
              <input
                type="date"
                aria-label="Đến ngày"
                value={toDate}
                onChange={(e) => {
                  setToDate(e.target.value);
                  setPage(0);
                }}
                className="h-8 rounded-ui-control border border-hairline-strong bg-surface px-2.5 text-ui-callout text-ink focus:outline-none focus:ring-2 focus:ring-accent-strong"
              />
            </div>
            {(statusFilter || payFilter || fromDate || toDate) && (
              <Button
                variant="text"
                size="sm"
                onClick={() => {
                  setStatusFilter("");
                  setPayFilter("");
                  setFromDate("");
                  setToDate("");
                  setPage(0);
                }}
              >
                Xóa lọc
              </Button>
            )}
          </div>

          <UICard padded={false}>
            {historyLoading ? (
              <div className="flex flex-col items-center justify-center space-y-3 py-16 text-ink-2">
                <Spinner size="lg" className="text-accent-strong" />
                <p className="text-ui-body font-medium">
                  Đang tải lịch sử đơn bán…
                </p>
              </div>
            ) : history.length === 0 ? (
              <EmptyState
                icon="receipt_long"
                title="Chưa có đơn bán phù hợp"
                description="Thử điều chỉnh bộ lọc trạng thái, thanh toán hoặc khoảng ngày."
              />
            ) : (
              <>
                {/* Desktop Table */}
                <div className="hidden md:block lg-table__scroll">
                  <table className="lg-table">
                    <caption className="sr-only">
                      Lịch sử đơn bán hàng
                    </caption>
                    <thead>
                      <tr>
                        <th scope="col">Mã Đơn</th>
                        <th scope="col">Ngày Tạo</th>
                        <th scope="col">Người Lập Đơn</th>
                        <th scope="col">Trạng Thái</th>
                        <th scope="col">Thanh Toán</th>
                        <th scope="col" data-align="end">
                          Tổng Tiền
                        </th>
                        <th scope="col" data-align="end">
                          Thao Tác
                        </th>
                      </tr>
                    </thead>
                    <tbody>
                      {history.map((s) => (
                        <tr key={s.id}>
                          <td className="font-semibold tabular-nums">
                            <div>#{s.id}</div>
                            {s.customerPhone && (
                              <div className="text-ui-caption font-normal text-ink-2">
                                KH: {s.customerPhone}
                              </div>
                            )}
                          </td>
                          <td className="tabular-nums text-ink-2">
                            {formatDateTime(s.createdAt)}
                          </td>
                          <td className="text-ink-2">
                            {getSellerLabel(s.creatorUserId, s.creatorUsername)}
                          </td>
                          <td>
                            <Badge
                              tone={
                                s.status === "COMPLETED"
                                  ? "success"
                                  : s.status === "CANCELLED"
                                  ? "danger"
                                  : "warning"
                              }
                            >
                              {s.status === "COMPLETED"
                                ? "Hoàn tất"
                                : s.status === "CANCELLED"
                                ? "Đã hủy"
                                : "Chờ xử lý"}
                            </Badge>
                          </td>
                          <td>
                            <Badge
                              tone={
                                s.paymentStatus === "PAID"
                                  ? "success"
                                  : "neutral"
                              }
                            >
                              {s.paymentStatus === "PAID"
                                ? "Đã trả"
                                : s.paymentStatus}
                            </Badge>
                          </td>
                          <td
                            data-align="end"
                            className="font-semibold tabular-nums"
                          >
                            {formatVnd(s.totalPrice)}
                          </td>
                          <td data-align="end">
                            <div className="inline-flex items-center gap-1">
                              <IconButton
                                icon="visibility"
                                size="sm"
                                ariaLabel="Chi tiết đơn"
                                title="Xem chi tiết (Drawer)"
                                onClick={() => openDetail(s.id)}
                              />
                              <IconButton
                                icon="description"
                                size="sm"
                                ariaLabel="Xem hóa đơn"
                                title="Xem hóa đơn"
                                onClick={() => openInvoice(s.id)}
                              />
                              {s.status === "PENDING" &&
                                s.paymentStatus !== "PAID" && (
                                  <>
                                    <Button
                                      variant="filled"
                                      size="sm"
                                      onClick={() => openPayment(s)}
                                    >
                                      Thu tiền
                                    </Button>
                                    <IconButton
                                      icon="cancel"
                                      size="sm"
                                      ariaLabel="Hủy đơn"
                                      title="Hủy đơn"
                                      onClick={() => setCancelTarget(s)}
                                      className="text-danger-text hover:bg-danger/[0.12]"
                                    />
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
                  {history.map((s) => (
                    <article key={s.id} className="space-y-2.5 p-card-ui">
                      <div className="flex items-center justify-between gap-2">
                        <span className="text-ui-headline tabular-nums text-ink">
                          Đơn #{s.id}
                        </span>
                        <span className="text-ui-headline tabular-nums text-ink">
                          {formatVnd(s.totalPrice)}
                        </span>
                      </div>
                      <div className="flex flex-wrap items-center gap-1.5">
                        <Badge
                          tone={
                            s.status === "COMPLETED"
                              ? "success"
                              : s.status === "CANCELLED"
                              ? "danger"
                              : "warning"
                          }
                        >
                          {s.status === "COMPLETED"
                            ? "Hoàn tất"
                            : s.status === "CANCELLED"
                            ? "Đã hủy"
                            : "Chờ xử lý"}
                        </Badge>
                        <Badge
                          tone={
                            s.paymentStatus === "PAID" ? "success" : "neutral"
                          }
                        >
                          {s.paymentStatus === "PAID"
                            ? "Đã trả"
                            : s.paymentStatus}
                        </Badge>
                        {s.customerPhone && (
                          <Badge tone="info">KH: {s.customerPhone}</Badge>
                        )}
                        <Badge tone="neutral">
                          Lập đơn: {getSellerLabel(s.creatorUserId, s.creatorUsername)}
                        </Badge>
                        <span className="text-ui-caption tabular-nums text-ink-3">
                          {formatDateTime(s.createdAt)}
                        </span>
                      </div>
                      <div className="flex flex-wrap items-center justify-end gap-1.5 pt-1">
                        <Button
                          variant="outlined"
                          size="sm"
                          onClick={() => openDetail(s.id)}
                        >
                          Chi tiết
                        </Button>
                        <IconButton
                          icon="description"
                          size="sm"
                          ariaLabel="Xem hóa đơn"
                          onClick={() => openInvoice(s.id)}
                        />
                        {s.status === "PENDING" &&
                          s.paymentStatus !== "PAID" && (
                            <>
                              <Button
                                variant="filled"
                                size="sm"
                                onClick={() => openPayment(s)}
                              >
                                Thu tiền
                              </Button>
                              <IconButton
                                icon="cancel"
                                size="sm"
                                ariaLabel="Hủy đơn"
                                onClick={() => setCancelTarget(s)}
                                className="text-danger-text hover:bg-danger/[0.12]"
                              />
                            </>
                          )}
                      </div>
                    </article>
                  ))}
                </div>

                <div className="border-t border-hairline px-card-ui py-2.5">
                  <Pagination
                    page={page}
                    pages={totalPages}
                    pageSize={PAGE_SIZE}
                    total={totalSales}
                    onChange={(p) => setPage(p)}
                  />
                </div>
              </>
            )}
          </UICard>
        </div>
      )}

      {/* Batch Picker Modal */}
      <Modal
        isOpen={Boolean(pickingMed)}
        onClose={() => setPickingMed(null)}
        title="Thêm vào giỏ hàng"
        subtitle={pickingMed?.medicineName}
        icon="add_shopping_cart"
        maxWidthClass="max-w-md"
        footer={
          <>
            <Button variant="outlined" onClick={() => setPickingMed(null)}>
              Hủy
            </Button>
            <Button
              variant="filled"
              disabled={pickerLoading || pickerBatches.length === 0}
              onClick={handleAddToCart}
            >
              Thêm vào giỏ
            </Button>
          </>
        }
      >
        {pickerLoading ? (
          <div className="flex justify-center py-8">
            <Spinner size="md" className="text-accent-strong" />
          </div>
        ) : pickerBatches.length === 0 ? (
          <p className="text-ui-callout text-ink-2">
            Không có lô còn hạn khả dụng cho thuốc này.
          </p>
        ) : (
          <div className="space-y-3">
            <Select
              label="Chọn lô xuất (FEFO)"
              value={selBatchId}
              onChange={(e) => setSelBatchId(e.target.value)}
              options={pickerBatches.map((b) => ({
                value: String(b.batchId),
                label: `${b.batchNumber} · HSD ${formatDate(b.expiryDate)} (Tồn: ${b.quantity})`,
              }))}
            />
            <Select
              label="Đơn vị bán"
              value={selUnitName}
              onChange={(e) => {
                const next = e.target.value;
                setSelUnitName(next);
                const u = pickerUnits.find((x) => x.unitName === next);
                const basePrice =
                  (pickingMed ? priceMap.get(pickingMed.medicineId) : 0) ||
                  5000;
                setSelPrice(String(basePrice * (u?.factor ?? 1)));
              }}
              options={[
                {
                  value: pickingMed?.baseUnit || "",
                  label: `${pickingMed?.baseUnit || ""} (Đơn vị gốc)`,
                },
                ...pickerUnits
                  .filter(
                    (u) =>
                      u.unitName.toLowerCase() !==
                      (pickingMed?.baseUnit || "").toLowerCase()
                  )
                  .map((u) => ({
                    value: u.unitName,
                    label: `${u.unitName} (x${u.factor} ${pickingMed?.baseUnit || ""})`,
                  })),
              ]}
            />
            <div className="grid grid-cols-2 gap-3">
              <TextField
                label="Số lượng"
                type="number"
                min={1}
                value={selQty}
                onChange={(e) => setSelQty(e.target.value)}
              />
              <TextField
                label="Đơn giá (VNĐ)"
                type="number"
                min={1}
                disabled={!isManager}
                supportingText={
                  !isManager
                    ? "Giá niêm yết theo hệ thống (chỉ Quản lý được sửa)."
                    : undefined
                }
                value={selPrice}
                onChange={(e) => setSelPrice(e.target.value)}
              />
            </div>
          </div>
        )}
      </Modal>

      {/* Payment Modal */}
      <Modal
        isOpen={Boolean(payingSale)}
        onClose={() => setPayingSale(null)}
        title={`Thanh toán đơn #${payingSale?.id ?? ""}`}
        subtitle={`Cần thu: ${formatVnd(payingSale?.totalPrice ?? 0)}`}
        icon="payments"
        maxWidthClass="max-w-lg"
        footer={
          <>
            <Button variant="outlined" onClick={() => setPayingSale(null)}>
              Để sau
            </Button>
            <Button
              variant="filled"
              loading={payingBusy}
              onClick={handleConfirmPayment}
            >
              {payMethod === "PAYOS" ? "Tạo mã VietQR" : "Xác nhận thu tiền"}
            </Button>
          </>
        }
      >
        {payingSale && (
          <div className="space-y-4">
            <div className="flex items-center justify-between rounded-ui-card border border-hairline bg-surface-2 px-4 py-3">
              <span className="text-ui-callout text-ink-2">
                Tổng thanh toán
              </span>
              <span className="text-ui-title-1 tabular-nums text-ink">
                {formatVnd(payingSale.totalPrice)}
              </span>
            </div>

            <div className="space-y-1.5">
              <p className="text-ui-subhead text-ink">Phương thức thanh toán</p>
              <div className="flex flex-wrap gap-2">
                {PAYMENT_METHODS.map((m) => (
                  <Button
                    key={m.value}
                    variant={payMethod === m.value ? "filled" : "outlined"}
                    size="sm"
                    onClick={() => setPayMethod(m.value)}
                  >
                    {m.label}
                  </Button>
                ))}
              </div>
            </div>

            {payMethod === "CASH" && (
              <div className="space-y-2.5">
                <TextField
                  label="Tiền khách đưa (VNĐ)"
                  type="number"
                  min={0}
                  value={cashReceived}
                  onChange={(e) => setCashReceived(e.target.value)}
                />
                <div className="flex flex-wrap gap-1.5">
                  {Array.from(
                    new Set(
                      [
                        payingSale.totalPrice,
                        50000,
                        100000,
                        200000,
                        500000,
                      ].filter((v) => v >= payingSale.totalPrice)
                    )
                  ).map((v) => (
                    <Button
                      key={v}
                      variant="outlined"
                      size="sm"
                      onClick={() => setCashReceived(String(Math.round(v)))}
                    >
                      {formatVnd(v)}
                    </Button>
                  ))}
                </div>
                <div className="flex justify-between text-ui-callout">
                  <span className="text-ink-2">Tiền thừa trả khách</span>
                  <span className="font-semibold tabular-nums text-success-text">
                    {formatVnd(
                      Math.max(
                        0,
                        (Number(cashReceived) || 0) - payingSale.totalPrice
                      )
                    )}
                  </span>
                </div>
              </div>
            )}

            {(payMethod === "BANK_TRANSFER" ||
              payMethod === "CARD" ||
              payMethod === "E_WALLET") && (
              <TextField
                label="Mã tham chiếu giao dịch"
                required
                placeholder="vd: FT2635190123 / mã chuẩn chi thẻ / mã ví"
                value={txRef}
                onChange={(e) => setTxRef(e.target.value)}
                supportingText={`Bắt buộc nhập mã tham chiếu cho phương thức ${payMethod}.`}
              />
            )}

            {payMethod === "PAYOS" && (
              <div className="rounded-ui-control border border-accent/25 bg-accent/[0.08] p-3 text-ui-callout text-accent-strong">
                Hệ thống sẽ tạo link & mã VietQR payOS và tự động kiểm tra trạng
                thái thanh toán mỗi 3 giây.
              </div>
            )}
          </div>
        )}
      </Modal>

      {/* payOS Modal */}
      <Modal
        isOpen={Boolean(payosIntent)}
        onClose={() => {
          stopPolling();
          setPayosIntent(null);
          setPayosSale(null);
        }}
        title="Thanh toán VietQR payOS"
        subtitle={`Đơn #${payosSale?.id ?? ""} · Mã GD: ${
          payosIntent?.orderCode ?? ""
        }`}
        icon="qr_code_2"
        maxWidthClass="max-w-md"
        footer={
          <>
            <Button
              variant="danger-text"
              onClick={async () => {
                if (!payosIntent || !payosSale) return;
                stopPolling();
                try {
                  await salesApi.cancelPayosPayment(
                    payosSale.id,
                    payosIntent.id,
                    "Nhân viên hủy từ POS"
                  );
                } catch {
                  // ignore
                }
                setPayosIntent(null);
                setPayosSale(null);
              }}
            >
              Hủy QR
            </Button>
            <Button
              variant="outlined"
              onClick={async () => {
                if (!payosIntent || !payosSale) return;
                try {
                  const res = await salesApi.getPayosStatus(
                    payosSale.id,
                    payosIntent.id
                  );
                  setPayosIntent(res);
                  if (
                    res.status === "PAID" ||
                    res.payment?.paymentStatus === "PAID"
                  ) {
                    stopPolling();
                    pushToast({
                      title: "Đã nhận thanh toán!",
                      tone: "success",
                    });
                    const sid = payosSale.id;
                    setPayosIntent(null);
                    setPayosSale(null);
                    loadHistory(page);
                    openInvoice(sid);
                  } else {
                    pushToast({
                      title: "Giao dịch chưa hoàn tất",
                      tone: "info",
                    });
                  }
                } catch (err) {
                  pushToast({ title: getErrorMessage(err), tone: "danger" });
                }
              }}
            >
              Kiểm tra ngay
            </Button>
          </>
        }
      >
        {payosIntent && (
          <div className="space-y-4 text-center">
            <p className="text-ui-metric tabular-nums text-ink">
              {formatVnd(payosIntent.amount)}
            </p>
            <Badge tone={payosIntent.status === "PAID" ? "success" : "warning"}>
              {payosIntent.status}
            </Badge>
            {payosIntent.checkoutUrl && (
              <div>
                <Button
                  variant="filled"
                  size="sm"
                  icon="open_in_new"
                  onClick={() =>
                    window.open(
                      payosIntent.checkoutUrl,
                      "_blank",
                      "noopener,noreferrer"
                    )
                  }
                >
                  Mở trang thanh toán VietQR payOS
                </Button>
              </div>
            )}
            {payosIntent.qrCode && (
              <div className="rounded-ui-control border border-hairline bg-surface-2 p-3 text-left">
                <p className="mb-1 text-ui-caption text-ink-2">
                  Chuỗi dữ liệu VietQR:
                </p>
                <p className="break-all font-mono text-ui-caption text-ink">
                  {payosIntent.qrCode}
                </p>
              </div>
            )}
            <p className="text-ui-caption text-ink-3">
              Tự động kiểm tra trạng thái mỗi 3 giây.
            </p>
          </div>
        )}
      </Modal>

      {/* Sale Detail Drawer (matching EquipmentDetailModal pattern) */}
      <Drawer
        isOpen={detailLoading || Boolean(detailOrder)}
        onClose={() => {
          setDetailOrder(null);
          setDetailLoading(false);
        }}
        title={`Chi tiết đơn bán #${detailOrder?.id ?? ""}`}
        subtitle={detailOrder ? formatDateTime(detailOrder.createdAt) : ""}
        icon="receipt_long"
        maxWidthClass="max-w-lg"
        footer={
          detailOrder && (
            <div className="flex w-full flex-wrap items-center justify-end gap-2">
              <Button
                variant="outlined"
                size="sm"
                icon="description"
                onClick={() => {
                  const sid = detailOrder.id;
                  setDetailOrder(null);
                  openInvoice(sid);
                }}
              >
                Xem hóa đơn
              </Button>
              <Button
                variant="primary"
                size="sm"
                onClick={() => setDetailOrder(null)}
              >
                Đóng
              </Button>
            </div>
          )
        }
      >
        {detailLoading ? (
          <div className="flex justify-center py-8">
            <Spinner size="md" className="text-accent-strong" />
          </div>
        ) : (
          detailOrder && (
            <div className="space-y-4">
              <div className="flex flex-wrap gap-2">
                <Badge
                  tone={
                    detailOrder.status === "COMPLETED"
                      ? "success"
                      : detailOrder.status === "CANCELLED"
                      ? "danger"
                      : "warning"
                  }
                >
                  {detailOrder.status}
                </Badge>
                <Badge
                  tone={
                    detailOrder.paymentStatus === "PAID" ? "success" : "neutral"
                  }
                >
                  Thanh toán: {detailOrder.paymentStatus}
                </Badge>
                {detailOrder.invoice && (
                  <Badge tone="info" mono>
                    {detailOrder.invoice.invoiceNumber}
                  </Badge>
                )}
                {detailOrder.customerPhone && (
                  <Badge tone="info">KH: {detailOrder.customerPhone}</Badge>
                )}
                <Badge tone="neutral">
                  Người lập đơn: {getSellerLabel(detailOrder.creatorUserId, detailOrder.creatorUsername)}
                </Badge>
              </div>

              <div className="divide-y divide-hairline rounded-ui-control border border-hairline bg-canvas-subtle">
                {(detailOrder.details ?? []).map((d, i) => (
                  <div
                    key={d.id ?? i}
                    className="flex items-start justify-between gap-3 px-3.5 py-2.5"
                  >
                    <div className="min-w-0 flex-1">
                      <p className="truncate text-ui-headline text-ink">
                        {d.medicineName || `Thuốc #${d.medicineId}`}
                      </p>
                      <p className="text-ui-caption tabular-nums text-ink-2">
                        Lô #{d.batchId} · {d.quantity} {d.unitName || ""} ×{" "}
                        {formatVnd(d.unitPrice)}
                      </p>
                    </div>
                    <span className="shrink-0 text-ui-headline tabular-nums text-ink">
                      {formatVnd(d.lineTotal)}
                    </span>
                  </div>
                ))}
              </div>

              <div className="space-y-1 rounded-ui-control bg-canvas-subtle px-4 py-3 text-ui-callout">
                <div className="flex justify-between text-ink-2">
                  <span>Tạm tính</span>
                  <span className="tabular-nums">
                    {formatVnd(detailOrder.subtotal)}
                  </span>
                </div>
                <div className="flex justify-between text-ink-2">
                  <span>Giảm giá</span>
                  <span className="tabular-nums">
                    -{formatVnd(detailOrder.discountAmount)}
                  </span>
                </div>
                <div className="flex justify-between border-t border-hairline pt-2 text-ui-title-3 text-ink">
                  <span>Tổng cộng</span>
                  <span className="tabular-nums">
                    {formatVnd(detailOrder.totalPrice)}
                  </span>
                </div>
              </div>

              <div className="space-y-2">
                <h4 className="text-ui-headline text-ink">
                  Lịch sử thanh toán ({detailPayments.length})
                </h4>
                {detailPayments.length === 0 ? (
                  <p className="text-ui-callout text-ink-2">
                    Chưa có giao dịch thanh toán.
                  </p>
                ) : (
                  <ul className="space-y-2">
                    {detailPayments.map((p) => (
                      <li
                        key={p.id}
                        className="flex items-center justify-between rounded-ui-control border border-hairline bg-canvas-subtle px-3 py-2"
                      >
                        <div>
                          <p className="text-ui-headline text-ink">
                            {p.method}
                          </p>
                          <p className="text-ui-caption tabular-nums text-ink-2">
                            {p.transactionReference
                              ? `Ref: ${p.transactionReference} · `
                              : ""}
                            {formatDateTime(p.paidAt)}
                          </p>
                          <p className="text-ui-caption text-ink-2">
                            Người thu:{" "}
                            {p.createdBy
                              ? getSellerLabel(p.createdBy)
                              : p.method === "PAYOS"
                              ? "Hệ thống (PayOS)"
                              : "—"}
                          </p>
                        </div>
                        <div className="text-right">
                          <p className="text-ui-headline tabular-nums text-ink">
                            {formatVnd(p.amount)}
                          </p>
                          <Badge
                            tone={
                              p.paymentStatus === "PAID" ? "success" : "warning"
                            }
                          >
                            {p.paymentStatus}
                          </Badge>
                        </div>
                      </li>
                    ))}
                  </ul>
                )}
              </div>

              {isManager &&
                detailOrder.status === "COMPLETED" &&
                detailOrder.paymentStatus === "PAID" && (
                  <div className="border-t border-hairline pt-3">
                    <Button
                      variant="outlined"
                      icon="undo"
                      onClick={() => setRefundTarget(detailOrder)}
                      className="w-full justify-center"
                    >
                      Hoàn tiền / Trả hàng
                    </Button>
                  </div>
                )}
            </div>
          )
        )}
      </Drawer>

      <ConfirmDialog
        isOpen={Boolean(refundTarget)}
        onClose={() => setRefundTarget(null)}
        onConfirm={handleRefundSale}
        loading={refundBusy}
        title={
          refundTarget
            ? `Hoàn tiền đơn #${refundTarget.id}?`
            : "Hoàn tiền đơn?"
        }
        description="Hệ thống sẽ hoàn lại số lượng thuốc về đúng lô đã xuất, đánh dấu đơn là REFUNDED và thu hồi điểm thưởng đã cộng (nếu có)."
        confirmLabel="Xác nhận hoàn tiền"
        tone="danger"
      />

      {/* Invoice Modal */}
      <Modal
        isOpen={Boolean(invoiceData)}
        onClose={() => setInvoiceData(null)}
        title="Hóa đơn bán lẻ"
        subtitle={invoiceData ? `Số: ${invoiceData.invoiceNumber}` : ""}
        icon="description"
        maxWidthClass="max-w-md"
        footer={
          <Button variant="primary" onClick={() => setInvoiceData(null)}>
            Đóng
          </Button>
        }
      >
        {invoiceData && (
          <div className="space-y-3">
            <div className="text-center">
              <p className="text-ui-title-2 text-ink">PharmacySOA</p>
              <p className="text-ui-caption tabular-nums text-ink-2">
                Mã đơn #{invoiceData.saleId} ·{" "}
                {formatDateTime(invoiceData.issuedAt)}
              </p>
              <p className="text-ui-caption text-ink-2">
                Người lập đơn:{" "}
                {getSellerLabel(
                  invoiceData.cashier?.userId,
                  invoiceData.cashier?.username
                )}
              </p>
              {(() => {
                const paidPayments = (invoiceData.payments ?? []).filter(
                  (p) => p.paymentStatus === "PAID"
                );
                const latestPaid = paidPayments[paidPayments.length - 1];
                if (!latestPaid) return null;
                const collector = latestPaid.createdBy
                  ? getSellerLabel(latestPaid.createdBy)
                  : latestPaid.method === "PAYOS"
                  ? "Hệ thống (PayOS)"
                  : "—";
                return (
                  <p className="text-ui-caption text-ink-2">
                    Người thu: {collector}
                  </p>
                );
              })()}
            </div>
            <div className="divide-y divide-hairline border-y border-hairline">
              {invoiceData.lines.map((l, idx) => (
                <div
                  key={idx}
                  className="flex justify-between gap-2 py-2 text-ui-callout"
                >
                  <span className="text-ink">
                    {l.medicineName || `Thuốc #${l.medicineId}`} ({l.quantity}{" "}
                    {l.unitName || ""})
                  </span>
                  <span className="tabular-nums text-ink">
                    {formatVnd(l.lineTotal)}
                  </span>
                </div>
              ))}
            </div>
            <div className="space-y-1 text-ui-callout">
              <div className="flex justify-between text-ink-2">
                <span>Tạm tính</span>
                <span className="tabular-nums">
                  {formatVnd(invoiceData.subtotal)}
                </span>
              </div>
              <div className="flex justify-between text-ink-2">
                <span>Giảm giá</span>
                <span className="tabular-nums">
                  -{formatVnd(invoiceData.discountAmount)}
                </span>
              </div>
              <div className="flex justify-between pt-1 text-ui-title-3 text-ink">
                <span>Tổng cộng</span>
                <span className="tabular-nums">
                  {formatVnd(invoiceData.totalAmount)}
                </span>
              </div>
            </div>
          </div>
        )}
      </Modal>

      <ConfirmDialog
        isOpen={Boolean(cancelTarget)}
        onClose={() => setCancelTarget(null)}
        onConfirm={handleCancelSale}
        loading={cancelBusy}
        title={`Hủy đơn bán #${cancelTarget?.id ?? ""}`}
        description="Bạn có chắc chắn muốn hủy đơn chưa thanh toán này?"
        confirmLabel="Hủy đơn"
      />

      {/* Zalo OTP Modal */}
      <Modal
        isOpen={Boolean(otpModalCustomer)}
        onClose={() => setOtpModalCustomer(null)}
        title="Mã OTP liên kết Zalo"
        subtitle={
          otpModalCustomer
            ? `${otpModalCustomer.fullName || otpModalCustomer.phone} · SĐT: ${otpModalCustomer.phone}`
            : ""
        }
        icon="chat"
        maxWidthClass="max-w-md"
        footer={
          <>
            <Button
              variant="outlined"
              onClick={() => setOtpModalCustomer(null)}
            >
              Đóng
            </Button>
            <Button
              variant="filled"
              loading={otpIssuing}
              onClick={() => void handleIssueOtp()}
            >
              {otpData ? "Tạo mã mới" : "Cấp mã OTP 6 số"}
            </Button>
          </>
        }
      >
        {otpLoading ? (
          <div className="flex justify-center py-8">
            <Spinner size="md" className="text-accent-strong" />
          </div>
        ) : otpData ? (
          <div className="space-y-4 text-center">
            <div className="rounded-ui-card border border-hairline bg-surface-2 px-4 py-5">
              <p className="text-ui-caption text-ink-2">
                Cung cấp mã này cho khách nhập trên Zalo Bot
              </p>
              <p className="mt-2 font-mono text-4xl font-bold tracking-[0.25em] text-accent-strong tabular-nums">
                {otpData.otpCode}
              </p>
            </div>
            <div className="flex flex-wrap items-center justify-center gap-2">
              {otpData.hasPendingZaloRequest && (
                <Badge tone="success">Khách đã gửi yêu cầu từ Zalo</Badge>
              )}
              <Badge tone="warning">
                Hết hạn: {formatDateTime(otpData.expiresAt)}
              </Badge>
            </div>
            <p className="text-ui-caption text-ink-2">
              Nhập sai còn {Math.max(0, otpData.maxAttempts - otpData.attempts)}/
              {otpData.maxAttempts} lần thử.
            </p>
          </div>
        ) : (
          <div className="space-y-2 py-4 text-center text-ui-callout text-ink-2">
            <p>Chưa có mã OTP nào đang hiệu lực cho số điện thoại này.</p>
            <p>
              Nhấn <strong>Cấp mã OTP 6 số</strong> để tạo mã cho khách xác
              thực trên Zalo Bot.
            </p>
          </div>
        )}
      </Modal>
    </div>
  );
}
