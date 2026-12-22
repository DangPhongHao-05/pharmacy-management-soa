import { useCallback, useEffect, useState } from "react";
import {
  Pagination,
  SearchField,
  UICard,
  useToast,
} from "@/components/lg";
import {
  Badge,
  Button,
  Drawer,
  EmptyState,
  IconButton,
  Modal,
  PageHeader,
  Spinner,
  TextField,
} from "@/components/ui";
import { useAuth } from "@/features/auth/context/AuthContext";
import { isManagerRole } from "@/features/auth/utils/roles";
import { salesApi } from "../api/salesApi";
import type {
  CustomerLoyalty,
  PointTransaction,
  PointTransactionType,
  ZaloLinkOtp,
} from "../types/pharmacy";
import {
  formatDateTime,
  formatVnd,
  getErrorMessage,
} from "../utils/format";

const PAGE_SIZE = 20;
const TX_PAGE_SIZE = 10;

function getTxMeta(type: PointTransactionType): {
  label: string;
  tone: "success" | "warning" | "info";
} {
  if (type === "EARN") return { label: "Cộng điểm", tone: "success" };
  if (type === "REDEEM") return { label: "Đổi điểm", tone: "warning" };
  return { label: "Điều chỉnh", tone: "info" };
}

export function CustomersView() {
  const pushToast = useToast();
  const { user } = useAuth();
  const isManager = isManagerRole(user?.role);

  // List state
  const [customers, setCustomers] = useState<CustomerLoyalty[]>([]);
  const [total, setTotal] = useState(0);
  const [page, setPage] = useState(0);
  const [search, setSearch] = useState("");
  const [loading, setLoading] = useState(true);

  // Create modal
  const [createOpen, setCreateOpen] = useState(false);
  const [newPhone, setNewPhone] = useState("");
  const [newName, setNewName] = useState("");
  const [createBusy, setCreateBusy] = useState(false);

  // Detail drawer + paginated transactions
  const [detailCustomer, setDetailCustomer] = useState<CustomerLoyalty | null>(
    null
  );
  const [txItems, setTxItems] = useState<PointTransaction[]>([]);
  const [txTotal, setTxTotal] = useState(0);
  const [txPage, setTxPage] = useState(0);
  const [detailLoading, setDetailLoading] = useState(false);

  // Redeem modal
  const [redeemTarget, setRedeemTarget] = useState<CustomerLoyalty | null>(
    null
  );
  const [redeemPoints, setRedeemPoints] = useState("1");
  const [redeemSaleId, setRedeemSaleId] = useState("");
  const [redeemNote, setRedeemNote] = useState("");
  const [redeemBusy, setRedeemBusy] = useState(false);

  // Adjust modal
  const [adjustTarget, setAdjustTarget] = useState<CustomerLoyalty | null>(
    null
  );
  const [adjustDelta, setAdjustDelta] = useState("");
  const [adjustNote, setAdjustNote] = useState("");
  const [adjustBusy, setAdjustBusy] = useState(false);

  // Zalo OTP modal
  const [otpTarget, setOtpTarget] = useState<CustomerLoyalty | null>(null);
  const [otpData, setOtpData] = useState<ZaloLinkOtp | null>(null);
  const [otpLoading, setOtpLoading] = useState(false);
  const [otpIssuing, setOtpIssuing] = useState(false);

  const openOtpModal = async (customer: CustomerLoyalty) => {
    setOtpTarget(customer);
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
        setOtpTarget(null);
        void loadCustomers(page, search);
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
    if (!otpTarget) return;
    setOtpIssuing(true);
    try {
      const res = await salesApi.issueCustomerZaloOtp(otpTarget.id);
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

  const loadCustomers = useCallback(
    async (pageIdx = page, keyword = search) => {
      setLoading(true);
      try {
        const res = await salesApi.listCustomers({
          limit: PAGE_SIZE,
          offset: pageIdx * PAGE_SIZE,
          search: keyword.trim() || undefined,
        });
        setCustomers(res.items);
        setTotal(res.total);
      } catch (err) {
        pushToast({
          title: getErrorMessage(err, "Không tải được danh sách khách hàng"),
          tone: "danger",
        });
      } finally {
        setLoading(false);
      }
    },
    [page, search, pushToast]
  );

  useEffect(() => {
    const id = window.setTimeout(() => void loadCustomers(page, search), 200);
    return () => window.clearTimeout(id);
  }, [loadCustomers, page, search]);

  const loadTransactions = useCallback(
    async (customerId: string, pageIdx = 0) => {
      setDetailLoading(true);
      try {
        const res = await salesApi.listCustomerPoints(customerId, {
          limit: TX_PAGE_SIZE,
          offset: pageIdx * TX_PAGE_SIZE,
        });
        setTxItems(res.items);
        setTxTotal(res.total);
        setDetailCustomer((prev) =>
          prev && prev.id === customerId
            ? { ...prev, totalPoints: res.totalPoints }
            : prev
        );
      } catch (err) {
        pushToast({
          title: getErrorMessage(err, "Không tải được lịch sử điểm"),
          tone: "danger",
        });
      } finally {
        setDetailLoading(false);
      }
    },
    [pushToast]
  );

  const openDetail = (customer: CustomerLoyalty) => {
    setDetailCustomer(customer);
    setTxPage(0);
    setTxItems([]);
    setTxTotal(0);
    void loadTransactions(customer.id, 0);
  };

  const handleCreateCustomer = async () => {
    if (!newPhone.trim()) {
      pushToast({ title: "Vui lòng nhập số điện thoại", tone: "danger" });
      return;
    }
    setCreateBusy(true);
    try {
      const created = await salesApi.createCustomer({
        phone: newPhone.trim(),
        fullName: newName.trim() || undefined,
      });
      pushToast({
        title: `Đã lưu khách hàng ${created.fullName || created.phone}`,
        tone: "success",
      });
      setCreateOpen(false);
      setNewPhone("");
      setNewName("");
      setPage(0);
      void loadCustomers(0, search);
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không thể tạo khách hàng"),
        tone: "danger",
      });
    } finally {
      setCreateBusy(false);
    }
  };

  const handleRedeem = async () => {
    if (!redeemTarget) return;
    const pts = Number.parseInt(redeemPoints, 10);
    if (!Number.isInteger(pts) || pts <= 0) {
      pushToast({
        title: "Số điểm đổi phải là số nguyên dương",
        tone: "danger",
      });
      return;
    }
    setRedeemBusy(true);
    try {
      const res = await salesApi.redeemCustomerPoints(redeemTarget.id, {
        points: pts,
        saleId: redeemSaleId.trim() || undefined,
        note: redeemNote.trim() || undefined,
      });
      pushToast({
        title: `Đã đổi ${pts} điểm (còn ${res.customer.totalPoints} điểm)`,
        tone: "success",
      });
      setRedeemTarget(null);
      setRedeemPoints("1");
      setRedeemSaleId("");
      setRedeemNote("");
      void loadCustomers(page, search);
      if (detailCustomer?.id === res.customer.id) {
        setDetailCustomer(res.customer);
        setTxPage(0);
        void loadTransactions(res.customer.id, 0);
      }
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Đổi điểm thất bại"),
        tone: "danger",
      });
    } finally {
      setRedeemBusy(false);
    }
  };

  const handleAdjust = async () => {
    if (!adjustTarget) return;
    const delta = Number.parseInt(adjustDelta, 10);
    if (!Number.isInteger(delta) || delta === 0) {
      pushToast({
        title: "Số điểm điều chỉnh phải là số nguyên khác 0",
        tone: "danger",
      });
      return;
    }
    if (!adjustNote.trim()) {
      pushToast({
        title: "Vui lòng nhập lý do điều chỉnh điểm",
        tone: "danger",
      });
      return;
    }
    setAdjustBusy(true);
    try {
      const res = await salesApi.adjustCustomerPoints(adjustTarget.id, {
        pointsChange: delta,
        note: adjustNote.trim(),
      });
      const sign = delta > 0 ? `+${delta}` : `${delta}`;
      pushToast({
        title: `Đã điều chỉnh ${sign} điểm (tổng ${res.customer.totalPoints} điểm)`,
        tone: "success",
      });
      setAdjustTarget(null);
      setAdjustDelta("");
      setAdjustNote("");
      void loadCustomers(page, search);
      if (detailCustomer?.id === res.customer.id) {
        setDetailCustomer(res.customer);
        setTxPage(0);
        void loadTransactions(res.customer.id, 0);
      }
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Điều chỉnh điểm thất bại"),
        tone: "danger",
      });
    } finally {
      setAdjustBusy(false);
    }
  };

  const totalPages = Math.max(1, Math.ceil(total / PAGE_SIZE));
  const totalTxPages = Math.max(1, Math.ceil(txTotal / TX_PAGE_SIZE));

  return (
    <div className="space-y-5">
      <PageHeader
        title="Khách hàng & Tích điểm"
        description="Quản lý hội viên, trạng thái liên kết Zalo Bot, lịch sử cộng/trừ và đổi điểm thưởng"
        actions={
          <>
            <Button
              variant="outlined"
              size="sm"
              icon="refresh"
              onClick={() => void loadCustomers(page, search)}
            >
              Làm mới
            </Button>
            <Button
              variant="filled"
              size="sm"
              icon="add"
              onClick={() => setCreateOpen(true)}
            >
              Thêm khách hàng
            </Button>
          </>
        }
      />

      <SearchField
        value={search}
        onChange={(value) => {
          setSearch(value);
          setPage(0);
        }}
        placeholder="Tìm theo số điện thoại hoặc họ tên…"
      />

      <UICard padded={false}>
        {loading ? (
          <div className="flex flex-col items-center justify-center space-y-3 py-16 text-ink-2">
            <Spinner size="lg" className="text-accent-strong" />
            <p className="text-ui-body font-medium">
              Đang tải danh sách khách hàng…
            </p>
          </div>
        ) : customers.length === 0 ? (
          <EmptyState
            icon="badge"
            title="Chưa có khách hàng phù hợp"
            description="Thêm khách hàng mới hoặc nhập SĐT khi lập đơn tại quầy POS."
          />
        ) : (
          <>
            {/* Desktop Table */}
            <div className="hidden md:block lg-table__scroll">
              <table className="lg-table">
                <caption className="sr-only">
                  Danh sách khách hàng tích điểm
                </caption>
                <thead>
                  <tr>
                    <th scope="col">Khách hàng</th>
                    <th scope="col">Số điện thoại</th>
                    <th scope="col">Zalo Bot</th>
                    <th scope="col" data-align="end">
                      Tổng điểm
                    </th>
                    <th scope="col">Cập nhật</th>
                    <th scope="col" data-align="end">
                      Thao tác
                    </th>
                  </tr>
                </thead>
                <tbody>
                  {customers.map((c) => (
                    <tr key={c.id}>
                      <td className="font-medium text-ink">
                        {c.fullName || (
                          <span className="text-ink-3">Chưa cập nhật tên</span>
                        )}
                      </td>
                      <td className="font-mono tabular-nums text-ink">
                        {c.phone}
                      </td>
                      <td>
                        <Badge tone={c.zaloLinked ? "success" : "neutral"}>
                          {c.zaloLinked ? "Đã liên kết" : "Chưa liên kết"}
                        </Badge>
                      </td>
                      <td
                        data-align="end"
                        className="font-semibold tabular-nums text-accent-strong"
                      >
                        {c.totalPoints}
                      </td>
                      <td className="tabular-nums text-ink-2">
                        {formatDateTime(c.updatedAt)}
                      </td>
                      <td data-align="end">
                        <div className="inline-flex items-center gap-1">
                          <IconButton
                            icon="visibility"
                            size="sm"
                            ariaLabel="Xem lịch sử điểm"
                            title="Chi tiết & lịch sử điểm"
                            onClick={() => openDetail(c)}
                          />
                          {!c.zaloLinked && (
                            <Button
                              variant="outlined"
                              size="sm"
                              onClick={() => void openOtpModal(c)}
                            >
                              OTP Zalo
                            </Button>
                          )}
                          <Button
                            variant="outlined"
                            size="sm"
                            disabled={c.totalPoints <= 0}
                            onClick={() => {
                              setRedeemTarget(c);
                              setRedeemPoints("1");
                              setRedeemSaleId("");
                              setRedeemNote("");
                            }}
                          >
                            Đổi điểm
                          </Button>
                          {isManager && (
                            <IconButton
                              icon="edit"
                              size="sm"
                              ariaLabel="Điều chỉnh điểm"
                              title="Điều chỉnh điểm thủ công"
                              onClick={() => {
                                setAdjustTarget(c);
                                setAdjustDelta("");
                                setAdjustNote("");
                              }}
                            />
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
              {customers.map((c) => (
                <article key={c.id} className="space-y-2.5 p-card-ui">
                  <div className="flex items-start justify-between gap-2">
                    <div className="min-w-0">
                      <p className="truncate text-ui-headline text-ink">
                        {c.fullName || c.phone}
                      </p>
                      <p className="font-mono text-ui-caption tabular-nums text-ink-2">
                        {c.phone}
                      </p>
                    </div>
                    <span className="shrink-0 text-ui-title-3 tabular-nums text-accent-strong">
                      {c.totalPoints} điểm
                    </span>
                  </div>
                  <div className="flex flex-wrap items-center gap-1.5">
                    <Badge tone={c.zaloLinked ? "success" : "neutral"}>
                      {c.zaloLinked ? "Đã liên kết Zalo" : "Chưa liên kết Zalo"}
                    </Badge>
                    <span className="text-ui-caption tabular-nums text-ink-3">
                      {formatDateTime(c.updatedAt)}
                    </span>
                  </div>
                  <div className="flex flex-wrap items-center justify-end gap-1.5 pt-1">
                    <Button
                      variant="outlined"
                      size="sm"
                      onClick={() => openDetail(c)}
                    >
                      Chi tiết
                    </Button>
                    {!c.zaloLinked && (
                      <Button
                        variant="outlined"
                        size="sm"
                        onClick={() => void openOtpModal(c)}
                      >
                        OTP Zalo
                      </Button>
                    )}
                    <Button
                      variant="filled"
                      size="sm"
                      disabled={c.totalPoints <= 0}
                      onClick={() => {
                        setRedeemTarget(c);
                        setRedeemPoints("1");
                        setRedeemSaleId("");
                        setRedeemNote("");
                      }}
                    >
                      Đổi điểm
                    </Button>
                    {isManager && (
                      <IconButton
                        icon="edit"
                        size="sm"
                        ariaLabel="Điều chỉnh điểm"
                        onClick={() => {
                          setAdjustTarget(c);
                          setAdjustDelta("");
                          setAdjustNote("");
                        }}
                      />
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
                total={total}
                onChange={(p) => setPage(p)}
              />
            </div>
          </>
        )}
      </UICard>

      {/* Create Customer Modal */}
      <Modal
        isOpen={createOpen}
        onClose={() => setCreateOpen(false)}
        title="Thêm khách hàng tích điểm"
        subtitle="Nhập số điện thoại để tạo hoặc cập nhật hồ sơ hội viên."
        icon="badge"
        maxWidthClass="max-w-md"
        footer={
          <>
            <Button variant="outlined" onClick={() => setCreateOpen(false)}>
              Hủy
            </Button>
            <Button
              variant="filled"
              loading={createBusy}
              onClick={handleCreateCustomer}
            >
              Lưu khách hàng
            </Button>
          </>
        }
      >
        <div className="space-y-3">
          <TextField
            label="Số điện thoại"
            required
            type="tel"
            placeholder="vd: 0901234567"
            value={newPhone}
            onChange={(e) => setNewPhone(e.target.value)}
          />
          <TextField
            label="Họ và tên (tuỳ chọn)"
            placeholder="vd: Nguyễn Văn A"
            value={newName}
            onChange={(e) => setNewName(e.target.value)}
          />
        </div>
      </Modal>

      {/* Detail Drawer */}
      <Drawer
        isOpen={Boolean(detailCustomer)}
        onClose={() => setDetailCustomer(null)}
        title={detailCustomer?.fullName || detailCustomer?.phone || "Khách hàng"}
        subtitle={detailCustomer ? `SĐT: ${detailCustomer.phone}` : ""}
        icon="badge"
        maxWidthClass="max-w-lg"
        footer={
          detailCustomer && (
            <div className="flex w-full flex-wrap items-center justify-end gap-2">
              {!detailCustomer.zaloLinked && (
                <Button
                  variant="outlined"
                  size="sm"
                  onClick={() => void openOtpModal(detailCustomer)}
                >
                  OTP Zalo
                </Button>
              )}
              {isManager && (
                <Button
                  variant="outlined"
                  size="sm"
                  icon="edit"
                  onClick={() => {
                    setAdjustTarget(detailCustomer);
                    setAdjustDelta("");
                    setAdjustNote("");
                  }}
                >
                  Điều chỉnh
                </Button>
              )}
              <Button
                variant="filled"
                size="sm"
                disabled={detailCustomer.totalPoints <= 0}
                onClick={() => {
                  setRedeemTarget(detailCustomer);
                  setRedeemPoints("1");
                  setRedeemSaleId("");
                  setRedeemNote("");
                }}
              >
                Đổi điểm
              </Button>
              <Button
                variant="primary"
                size="sm"
                onClick={() => setDetailCustomer(null)}
              >
                Đóng
              </Button>
            </div>
          )
        }
      >
        {detailCustomer && (
          <div className="space-y-4">
            <div className="flex items-center justify-between rounded-ui-card border border-hairline bg-surface-2 px-4 py-3">
              <div className="space-y-1">
                <p className="text-ui-caption text-ink-2">Tổng điểm hiện tại</p>
                <p className="text-ui-title-1 tabular-nums text-accent-strong">
                  {detailCustomer.totalPoints} điểm
                </p>
              </div>
              <Badge
                tone={detailCustomer.zaloLinked ? "success" : "neutral"}
              >
                {detailCustomer.zaloLinked
                  ? "Đã liên kết Zalo"
                  : "Chưa liên kết Zalo"}
              </Badge>
            </div>

            <div className="space-y-2">
              <h4 className="text-ui-headline text-ink">
                Lịch sử giao dịch điểm ({txTotal})
              </h4>

              {detailLoading ? (
                <div className="flex justify-center py-8">
                  <Spinner size="md" className="text-accent-strong" />
                </div>
              ) : txItems.length === 0 ? (
                <p className="rounded-ui-control border border-hairline bg-canvas-subtle px-3.5 py-6 text-center text-ui-callout text-ink-2">
                  Chưa có giao dịch điểm nào.
                </p>
              ) : (
                <>
                  <ul className="divide-y divide-hairline rounded-ui-control border border-hairline bg-canvas-subtle">
                    {txItems.map((tx) => {
                      const meta = getTxMeta(tx.type);
                      const isPositive = tx.pointsChange > 0;
                      return (
                        <li
                          key={tx.id}
                          className="flex items-start justify-between gap-3 px-3.5 py-3"
                        >
                          <div className="min-w-0 space-y-1">
                            <div className="flex flex-wrap items-center gap-1.5">
                              <Badge tone={meta.tone}>{meta.label}</Badge>
                              {tx.saleId && (
                                <Badge tone="neutral" mono>
                                  Đơn #{tx.saleId}
                                </Badge>
                              )}
                            </div>
                            {tx.note && (
                              <p className="text-ui-callout text-ink">
                                {tx.note}
                              </p>
                            )}
                            <p className="text-ui-caption tabular-nums text-ink-2">
                              {formatDateTime(tx.createdAt)}
                              {tx.orderAmount > 0
                                ? ` · Giá trị: ${formatVnd(tx.orderAmount)}`
                                : ""}
                            </p>
                          </div>
                          <span
                            className={
                              isPositive
                                ? "shrink-0 text-ui-headline tabular-nums text-success-text"
                                : "shrink-0 text-ui-headline tabular-nums text-danger-text"
                            }
                          >
                            {isPositive ? `+${tx.pointsChange}` : tx.pointsChange}{" "}
                            điểm
                          </span>
                        </li>
                      );
                    })}
                  </ul>
                  {totalTxPages > 1 && (
                    <Pagination
                      page={txPage}
                      pages={totalTxPages}
                      pageSize={TX_PAGE_SIZE}
                      total={txTotal}
                      onChange={(p) => {
                        setTxPage(p);
                        void loadTransactions(detailCustomer.id, p);
                      }}
                    />
                  )}
                </>
              )}
            </div>
          </div>
        )}
      </Drawer>

      {/* Redeem Points Modal */}
      <Modal
        isOpen={Boolean(redeemTarget)}
        onClose={() => setRedeemTarget(null)}
        title="Đổi điểm thưởng"
        subtitle={
          redeemTarget
            ? `${redeemTarget.fullName || redeemTarget.phone} · Hiện có ${redeemTarget.totalPoints} điểm`
            : ""
        }
        icon="chat"
        maxWidthClass="max-w-md"
        footer={
          <>
            <Button variant="outlined" onClick={() => setRedeemTarget(null)}>
              Hủy
            </Button>
            <Button
              variant="filled"
              loading={redeemBusy}
              onClick={handleRedeem}
            >
              Xác nhận đổi điểm
            </Button>
          </>
        }
      >
        <div className="space-y-3">
          <TextField
            label="Số điểm cần đổi"
            required
            type="number"
            min={1}
            max={redeemTarget?.totalPoints ?? 1}
            value={redeemPoints}
            onChange={(e) => setRedeemPoints(e.target.value)}
          />
          <TextField
            label="Mã đơn áp dụng (tuỳ chọn)"
            placeholder="vd: 101"
            value={redeemSaleId}
            onChange={(e) => setRedeemSaleId(e.target.value)}
          />
          <TextField
            label="Ghi chú (tuỳ chọn)"
            placeholder="vd: Đổi voucher giảm giá"
            value={redeemNote}
            onChange={(e) => setRedeemNote(e.target.value)}
          />
        </div>
      </Modal>

      {/* Adjust Points Modal */}
      <Modal
        isOpen={Boolean(adjustTarget)}
        onClose={() => setAdjustTarget(null)}
        title="Điều chỉnh điểm thủ công"
        subtitle={
          adjustTarget
            ? `${adjustTarget.fullName || adjustTarget.phone} · Hiện có ${adjustTarget.totalPoints} điểm`
            : ""
        }
        icon="edit"
        maxWidthClass="max-w-md"
        footer={
          <>
            <Button variant="outlined" onClick={() => setAdjustTarget(null)}>
              Hủy
            </Button>
            <Button
              variant="filled"
              loading={adjustBusy}
              onClick={handleAdjust}
            >
              Lưu điều chỉnh
            </Button>
          </>
        }
      >
        <div className="space-y-3">
          <TextField
            label="Số điểm điều chỉnh (+ cộng / - trừ)"
            required
            type="number"
            placeholder="vd: 10 hoặc -5"
            value={adjustDelta}
            onChange={(e) => setAdjustDelta(e.target.value)}
            supportingText="Nhập số nguyên dương để cộng thêm, số nguyên âm để trừ bớt."
          />
          <TextField
            label="Lý do điều chỉnh"
            required
            multiline
            rows={2}
            placeholder="vd: Cộng bù điểm đơn hàng thiếu SĐT"
            value={adjustNote}
            onChange={(e) => setAdjustNote(e.target.value)}
          />
        </div>
      </Modal>

      {/* Zalo OTP Modal */}
      <Modal
        isOpen={Boolean(otpTarget)}
        onClose={() => setOtpTarget(null)}
        title="Mã OTP liên kết Zalo"
        subtitle={
          otpTarget
            ? `${otpTarget.fullName || otpTarget.phone} · SĐT: ${otpTarget.phone}`
            : ""
        }
        icon="chat"
        maxWidthClass="max-w-md"
        footer={
          <>
            <Button variant="outlined" onClick={() => setOtpTarget(null)}>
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
