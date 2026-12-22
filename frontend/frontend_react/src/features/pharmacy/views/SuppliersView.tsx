import { useCallback, useEffect, useMemo, useState } from "react";
import { SearchField, UICard, useToast } from "@/components/lg";
import {
  Button,
  ConfirmDialog,
  EmptyState,
  IconButton,
  Modal,
  PageHeader,
  Spinner,
  TextField,
} from "@/components/ui";
import { useAuth } from "@/features/auth/context/AuthContext";
import { isManagerRole } from "@/features/auth/utils/roles";
import { coreApi } from "../api/coreApi";
import type { Supplier } from "../types/pharmacy";
import { getErrorMessage } from "../utils/format";

export function SuppliersView() {
  const pushToast = useToast();
  const { user } = useAuth();
  const isManager = isManagerRole(user?.role);
  const [suppliers, setSuppliers] = useState<Supplier[]>([]);
  const [search, setSearch] = useState("");
  const [loading, setLoading] = useState(true);

  const [modalOpen, setModalOpen] = useState(false);
  const [editing, setEditing] = useState<Supplier | null>(null);
  const [name, setName] = useState("");
  const [phone, setPhone] = useState("");
  const [address, setAddress] = useState("");
  const [busy, setBusy] = useState(false);
  const [deleting, setDeleting] = useState<Supplier | null>(null);

  const load = useCallback(async () => {
    setLoading(true);
    try {
      setSuppliers(await coreApi.getSuppliers());
    } catch (err) {
      pushToast({
        title: getErrorMessage(err, "Không tải được nhà cung cấp"),
        tone: "danger",
      });
    } finally {
      setLoading(false);
    }
  }, [pushToast]);

  useEffect(() => {
    const id = window.setTimeout(() => void load(), 0);
    return () => window.clearTimeout(id);
  }, [load]);

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q) return suppliers;
    return suppliers.filter(
      (s) =>
        s.name.toLowerCase().includes(q) ||
        (s.phone || "").toLowerCase().includes(q) ||
        (s.address || "").toLowerCase().includes(q)
    );
  }, [suppliers, search]);

  const handleSave = async () => {
    if (!name.trim()) {
      pushToast({
        title: "Tên nhà cung cấp không được để trống",
        tone: "danger",
      });
      return;
    }
    setBusy(true);
    try {
      const payload = {
        name: name.trim(),
        phone: phone.trim() || undefined,
        address: address.trim() || undefined,
      };
      if (editing) {
        await coreApi.updateSupplier(editing.id, payload);
        pushToast({ title: "Đã cập nhật nhà cung cấp", tone: "success" });
      } else {
        await coreApi.createSupplier(payload);
        pushToast({ title: "Đã thêm nhà cung cấp", tone: "success" });
      }
      setModalOpen(false);
      load();
    } catch (err) {
      pushToast({ title: getErrorMessage(err), tone: "danger" });
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="space-y-5">
      <PageHeader
        title="Nhà cung cấp"
        description="Quản lý danh bạ đối tác phân phối và thông tin liên hệ nhập hàng"
        actions={
          <>
            <Button variant="outlined" size="sm" icon="refresh" onClick={load}>
              Làm mới
            </Button>
            {isManager && (
              <Button
                variant="filled"
                size="sm"
                icon="add"
                onClick={() => {
                  setEditing(null);
                  setName("");
                  setPhone("");
                  setAddress("");
                  setModalOpen(true);
                }}
              >
                Thêm nhà cung cấp
              </Button>
            )}
          </>
        }
      />

      {/* Flat Toolbar */}
      <div className="flex flex-col justify-between gap-3 sm:flex-row sm:items-center">
        <div className="w-full max-w-md flex-1">
          <SearchField
            value={search}
            onChange={setSearch}
            placeholder="Tìm tên, SĐT, địa chỉ…"
          />
        </div>
        <span className="text-ui-caption tabular-nums text-ink-2">
          {filtered.length} nhà cung cấp
        </span>
      </div>

      <UICard padded={false}>
        {loading ? (
          <div className="flex flex-col items-center justify-center space-y-3 py-16 text-ink-2">
            <Spinner size="lg" className="text-accent-strong" />
            <p className="text-ui-body font-medium">
              Đang tải danh sách nhà cung cấp…
            </p>
          </div>
        ) : filtered.length === 0 ? (
          <EmptyState
            icon="domain"
            title={
              suppliers.length === 0
                ? "Chưa có nhà cung cấp nào"
                : "Không tìm thấy nhà cung cấp phù hợp"
            }
            description={
              suppliers.length === 0
                ? "Thêm đối tác cung cấp đầu tiên để bắt đầu lập phiếu nhập kho."
                : "Thử thay đổi từ khóa tìm kiếm."
            }
          />
        ) : (
          <>
            {/* Desktop Table */}
            <div className="hidden md:block lg-table__scroll">
              <table className="lg-table">
                <caption className="sr-only">Danh sách nhà cung cấp</caption>
                <thead>
                  <tr>
                    <th scope="col">ID</th>
                    <th scope="col">Tên Nhà Cung Cấp</th>
                    <th scope="col">Số Điện Thoại</th>
                    <th scope="col">Địa Chỉ</th>
                    {isManager && (
                      <th scope="col" data-align="end">
                        Thao Tác
                      </th>
                    )}
                  </tr>
                </thead>
                <tbody>
                  {filtered.map((s) => (
                    <tr key={s.id}>
                      <td className="tabular-nums text-ink-2">#{s.id}</td>
                      <td className="font-semibold text-ink">{s.name}</td>
                      <td className="tabular-nums text-ink-2">
                        {s.phone || "-"}
                      </td>
                      <td className="max-w-xs truncate text-ink-2">
                        {s.address || "-"}
                      </td>
                      {isManager && (
                        <td data-align="end">
                          <div className="inline-flex items-center gap-1">
                            <IconButton
                              icon="edit"
                              size="sm"
                              ariaLabel="Sửa nhà cung cấp"
                              onClick={() => {
                                setEditing(s);
                                setName(s.name);
                                setPhone(s.phone || "");
                                setAddress(s.address || "");
                                setModalOpen(true);
                              }}
                            />
                            <IconButton
                              icon="delete"
                              size="sm"
                              ariaLabel="Xóa nhà cung cấp"
                              onClick={() => setDeleting(s)}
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

            {/* Mobile List */}
            <div className="divide-y divide-hairline md:hidden">
              {filtered.map((s) => (
                <article key={s.id} className="space-y-2 p-card-ui">
                  <div className="flex items-start justify-between gap-2">
                    <div className="min-w-0">
                      <p className="text-ui-headline text-ink">{s.name}</p>
                      <p className="text-ui-caption tabular-nums text-ink-2">
                        #{s.id}
                        {s.phone ? ` · ${s.phone}` : ""}
                      </p>
                    </div>
                    {isManager && (
                      <div className="flex shrink-0 items-center gap-1">
                        <IconButton
                          icon="edit"
                          size="sm"
                          ariaLabel="Sửa nhà cung cấp"
                          onClick={() => {
                            setEditing(s);
                            setName(s.name);
                            setPhone(s.phone || "");
                            setAddress(s.address || "");
                            setModalOpen(true);
                          }}
                        />
                        <IconButton
                          icon="delete"
                          size="sm"
                          ariaLabel="Xóa nhà cung cấp"
                          onClick={() => setDeleting(s)}
                          className="text-danger-text hover:bg-danger/[0.12]"
                        />
                      </div>
                    )}
                  </div>
                  {s.address && (
                    <p className="text-ui-callout text-ink-2">{s.address}</p>
                  )}
                </article>
              ))}
            </div>
          </>
        )}
      </UICard>

      <Modal
        isOpen={modalOpen}
        onClose={() => setModalOpen(false)}
        title={editing ? "Cập nhật nhà cung cấp" : "Thêm nhà cung cấp"}
        icon="domain"
        maxWidthClass="max-w-md"
        footer={
          <>
            <Button variant="outlined" onClick={() => setModalOpen(false)}>
              Hủy
            </Button>
            <Button variant="filled" loading={busy} onClick={handleSave}>
              {editing ? "Lưu thay đổi" : "Thêm NCC"}
            </Button>
          </>
        }
      >
        <div className="space-y-3">
          <TextField
            label="Tên nhà cung cấp"
            required
            value={name}
            onChange={(e) => setName(e.target.value)}
          />
          <TextField
            label="Số điện thoại"
            value={phone}
            onChange={(e) => setPhone(e.target.value)}
          />
          <TextField
            label="Địa chỉ"
            multiline
            rows={2}
            value={address}
            onChange={(e) => setAddress(e.target.value)}
          />
        </div>
      </Modal>

      <ConfirmDialog
        isOpen={Boolean(deleting)}
        onClose={() => setDeleting(null)}
        title={`Xóa nhà cung cấp "${deleting?.name ?? ""}"`}
        description="Bạn có chắc chắn muốn xóa nhà cung cấp này?"
        confirmLabel="Xóa"
        onConfirm={async () => {
          if (!deleting) return;
          try {
            await coreApi.deleteSupplier(deleting.id);
            pushToast({ title: "Đã xóa nhà cung cấp", tone: "success" });
            setDeleting(null);
            load();
          } catch (err) {
            pushToast({ title: getErrorMessage(err), tone: "danger" });
          }
        }}
      />
    </div>
  );
}
