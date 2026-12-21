import { useCallback, useEffect, useMemo, useState } from "react";
import { SearchField, UICard, useToast } from "@/components/lg";
import {
  Avatar,
  Badge,
  Button,
  ConfirmDialog,
  EmptyState,
  Icon,
  Modal,
  PageHeader,
  Select,
  Spinner,
  TextField,
} from "@/components/ui";
import { AuthApi } from "@/features/auth/api/AuthApi";
import { useAuth } from "@/features/auth/context/AuthContext";
import type { UserProfile } from "@/features/auth/types/AuthType";
import { getErrorMessage } from "../utils/format";

export function EmployeesView() {
  const { user: me } = useAuth();
  const pushToast = useToast();
  const isManager =
    (me?.role || "").toUpperCase() === "MANAGER" ||
    (me?.role || "").toUpperCase() === "ADMIN";

  const [users, setUsers] = useState<UserProfile[]>([]);
  const [search, setSearch] = useState("");
  const [roleFilter, setRoleFilter] = useState("");
  const [statusFilter, setStatusFilter] = useState("");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");

  // Create account modal
  const [createOpen, setCreateOpen] = useState(false);
  const [username, setUsername] = useState("");
  const [displayName, setDisplayName] = useState("");
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [createBusy, setCreateBusy] = useState(false);

  // Lock/unlock confirmation
  const [toggleTarget, setToggleTarget] = useState<UserProfile | null>(null);
  const [toggleBusy, setToggleBusy] = useState(false);

  const load = useCallback(async () => {
    setLoading(true);
    setError("");
    try {
      const res = await AuthApi.getUsers({
        role: roleFilter || undefined,
        status: statusFilter || undefined,
      });
      setUsers(res.data ?? []);
    } catch (err) {
      setError(
        getErrorMessage(
          err,
          "Chỉ tài khoản Quản lý (MANAGER) mới có quyền xem danh sách nhân viên."
        )
      );
    } finally {
      setLoading(false);
    }
  }, [roleFilter, statusFilter]);

  useEffect(() => {
    const id = window.setTimeout(() => void load(), 0);
    return () => window.clearTimeout(id);
  }, [load]);

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    if (!q) return users;
    return users.filter(
      (u) =>
        u.username.toLowerCase().includes(q) ||
        (u.display_name || "").toLowerCase().includes(q) ||
        (u.email || "").toLowerCase().includes(q)
    );
  }, [users, search]);

  const handleCreate = async () => {
    if (!username.trim() || password.length < 6) {
      pushToast({
        title: "Nhập tên đăng nhập và mật khẩu tối thiểu 6 ký tự",
        tone: "danger",
      });
      return;
    }
    setCreateBusy(true);
    try {
      await AuthApi.signUp({
        username: username.trim(),
        password,
        display_name: displayName.trim() || undefined,
        email: email.trim() || undefined,
      });
      pushToast({
        title: `Đã tạo tài khoản ${username.trim()} (STAFF)`,
        tone: "success",
      });
      setCreateOpen(false);
      setUsername("");
      setDisplayName("");
      setEmail("");
      setPassword("");
      load();
    } catch (err) {
      pushToast({ title: getErrorMessage(err), tone: "danger" });
    } finally {
      setCreateBusy(false);
    }
  };

  return (
    <div className="space-y-5">
      <PageHeader
        title="Nhân viên"
        description="Quản lý danh sách tài khoản, phân quyền vai trò và trạng thái hoạt động"
        actions={
          <>
            <Button variant="outlined" size="sm" icon="refresh" onClick={load}>
              Làm mới
            </Button>
            {isManager && (
              <Button
                variant="filled"
                size="sm"
                icon="person_add"
                onClick={() => setCreateOpen(true)}
              >
                Tạo tài khoản
              </Button>
            )}
          </>
        }
      />

      {error && users.length === 0 ? (
        <UICard>
          <EmptyState
            icon="shield_person"
            tone="danger"
            title="Không tải được danh sách nhân viên"
            description={error}
            actions={
              <Button variant="outlined" size="sm" onClick={load}>
                Thử lại
              </Button>
            }
          />
        </UICard>
      ) : (
        <>
          {/* Flat Filter Toolbar matching OrgMembersTab */}
          <div className="flex flex-col justify-between gap-3 sm:flex-row sm:items-center">
            <div className="w-full max-w-md flex-1">
              <SearchField
                value={search}
                onChange={setSearch}
                placeholder="Tìm theo tên, username hoặc email…"
              />
            </div>

            <div className="flex flex-wrap items-center gap-2">
              <span className="hidden text-ui-caption tabular-nums text-ink-2 md:inline">
                {filtered.length} nhân viên
              </span>
              <Select
                size="sm"
                inlineLabel="Vai trò:"
                aria-label="Lọc theo vai trò nhân viên"
                value={roleFilter}
                onChange={(e) => setRoleFilter(e.target.value)}
                options={[
                  { value: "", label: "Tất cả" },
                  { value: "MANAGER", label: "MANAGER" },
                  { value: "STAFF", label: "STAFF" },
                ]}
              />
              <Select
                size="sm"
                inlineLabel="Trạng thái:"
                aria-label="Lọc theo trạng thái tài khoản"
                value={statusFilter}
                onChange={(e) => setStatusFilter(e.target.value)}
                options={[
                  { value: "", label: "Tất cả" },
                  { value: "ACTIVE", label: "Hoạt động" },
                  { value: "INACTIVE", label: "Đã khóa" },
                ]}
              />
            </div>
          </div>

          <UICard padded={false} className="overflow-hidden">
            {loading ? (
              <div className="flex flex-col items-center justify-center space-y-3 py-16 text-ink-2">
                <Spinner size="lg" className="text-accent-strong" />
                <p className="text-ui-body font-medium">
                  Đang tải danh sách nhân viên…
                </p>
              </div>
            ) : filtered.length === 0 ? (
              <EmptyState
                icon="group_off"
                title="Không tìm thấy nhân viên nào"
                description="Thử thay đổi bộ lọc vai trò, trạng thái hoặc từ khóa tìm kiếm."
              />
            ) : (
              <>
                {/* Desktop Table */}
                <div className="hidden md:block lg-table__scroll">
                  <table className="lg-table">
                    <caption className="sr-only">
                      Danh sách nhân viên trong hệ thống
                    </caption>
                    <thead>
                      <tr>
                        <th scope="col">Nhân Viên</th>
                        <th scope="col">Email</th>
                        <th scope="col">Vai Trò</th>
                        <th scope="col">Trạng Thái</th>
                        <th scope="col" data-align="end">
                          Thao Tác
                        </th>
                      </tr>
                    </thead>
                    <tbody>
                      {filtered.map((u) => {
                        const isActive =
                          (u.status || "ACTIVE").toUpperCase() === "ACTIVE";
                        const isSelf = me?.id === u.id;
                        const name = u.display_name || u.username;

                        return (
                          <tr key={u.id}>
                            <td className="max-w-xs !py-3">
                              <div className="flex min-w-0 items-center gap-3">
                                <Avatar
                                  src={u.avatar_url}
                                  name={name}
                                  size="md"
                                />
                                <div className="min-w-0 flex-1">
                                  <div className="flex min-w-0 items-center gap-1.5">
                                    <span className="truncate font-medium text-ink">
                                      {name}
                                    </span>
                                    {isSelf && <Badge tone="info">Bạn</Badge>}
                                  </div>
                                  <div className="truncate text-ui-subhead text-ink-2">
                                    @{u.username}
                                  </div>
                                </div>
                              </div>
                            </td>
                            <td className="text-ink-2">
                              <span className="inline-flex items-center gap-1">
                                {u.email || "-"}
                                {u.email && u.email_verified && (
                                  <Icon
                                    name="verified_user"
                                    size={14}
                                    className="text-success-text"
                                  />
                                )}
                              </span>
                            </td>
                            <td>
                              <Badge
                                tone={u.role === "MANAGER" ? "brand" : "neutral"}
                              >
                                {u.role || "STAFF"}
                              </Badge>
                            </td>
                            <td>
                              <Badge tone={isActive ? "success" : "danger"}>
                                {isActive ? "Hoạt động" : "Đã khóa"}
                              </Badge>
                            </td>
                            <td data-align="end">
                              {!isManager || isSelf ? (
                                <span className="text-ui-subhead text-ink-2">
                                  {isSelf ? "Bạn" : "Chỉ xem"}
                                </span>
                              ) : (
                                <Button
                                  variant={isActive ? "danger-text" : "outlined"}
                                  size="sm"
                                  onClick={() => setToggleTarget(u)}
                                >
                                  {isActive ? "Khóa" : "Mở khóa"}
                                </Button>
                              )}
                            </td>
                          </tr>
                        );
                      })}
                    </tbody>
                  </table>
                </div>

                {/* Mobile List */}
                <div className="divide-y divide-hairline md:hidden">
                  {filtered.map((u) => {
                    const isActive =
                      (u.status || "ACTIVE").toUpperCase() === "ACTIVE";
                    const isSelf = me?.id === u.id;
                    const name = u.display_name || u.username;

                    return (
                      <article key={u.id} className="space-y-2.5 p-card-ui">
                        <div className="flex items-center gap-3">
                          <Avatar src={u.avatar_url} name={name} size="md" />
                          <div className="min-w-0 flex-1">
                            <div className="flex flex-wrap items-center gap-1.5">
                              <span className="truncate text-ui-headline text-ink">
                                {name}
                              </span>
                              {isSelf && <Badge tone="info">Bạn</Badge>}
                            </div>
                            <p className="truncate text-ui-caption text-ink-2">
                              @{u.username}
                              {u.email ? ` · ${u.email}` : ""}
                            </p>
                          </div>
                        </div>
                        <div className="flex flex-wrap items-center justify-between gap-2">
                          <div className="flex flex-wrap items-center gap-1.5">
                            <Badge
                              tone={u.role === "MANAGER" ? "brand" : "neutral"}
                            >
                              {u.role || "STAFF"}
                            </Badge>
                            <Badge tone={isActive ? "success" : "danger"}>
                              {isActive ? "Hoạt động" : "Đã khóa"}
                            </Badge>
                          </div>
                          {isManager && !isSelf && (
                            <Button
                              variant={isActive ? "danger-text" : "outlined"}
                              size="sm"
                              onClick={() => setToggleTarget(u)}
                            >
                              {isActive ? "Khóa" : "Mở khóa"}
                            </Button>
                          )}
                        </div>
                      </article>
                    );
                  })}
                </div>
              </>
            )}
          </UICard>
        </>
      )}

      <Modal
        isOpen={createOpen}
        onClose={() => setCreateOpen(false)}
        title="Tạo tài khoản nhân viên"
        subtitle="Mặc định vai trò STAFF và trạng thái ACTIVE."
        icon="person_add"
        maxWidthClass="max-w-md"
        footer={
          <>
            <Button variant="outlined" onClick={() => setCreateOpen(false)}>
              Hủy
            </Button>
            <Button
              variant="filled"
              loading={createBusy}
              onClick={handleCreate}
            >
              Tạo tài khoản
            </Button>
          </>
        }
      >
        <div className="space-y-3">
          <TextField
            label="Tên đăng nhập"
            required
            value={username}
            onChange={(e) => setUsername(e.target.value)}
          />
          <TextField
            label="Họ và tên hiển thị"
            value={displayName}
            onChange={(e) => setDisplayName(e.target.value)}
          />
          <TextField
            label="Email"
            type="email"
            value={email}
            onChange={(e) => setEmail(e.target.value)}
          />
          <TextField
            label="Mật khẩu"
            required
            type="password"
            value={password}
            onChange={(e) => setPassword(e.target.value)}
          />
        </div>
      </Modal>

      <ConfirmDialog
        isOpen={Boolean(toggleTarget)}
        onClose={() => setToggleTarget(null)}
        tone={
          (toggleTarget?.status || "ACTIVE").toUpperCase() === "ACTIVE"
            ? "danger"
            : "warning"
        }
        loading={toggleBusy}
        title={
          (toggleTarget?.status || "ACTIVE").toUpperCase() === "ACTIVE"
            ? `Khóa tài khoản "${toggleTarget?.username ?? ""}"`
            : `Mở khóa tài khoản "${toggleTarget?.username ?? ""}"`
        }
        description={
          (toggleTarget?.status || "ACTIVE").toUpperCase() === "ACTIVE"
            ? "Tài khoản này sẽ không thể đăng nhập cho tới khi được mở khóa."
            : "Tài khoản này sẽ được phép đăng nhập trở lại."
        }
        confirmLabel={
          (toggleTarget?.status || "ACTIVE").toUpperCase() === "ACTIVE"
            ? "Khóa tài khoản"
            : "Mở khóa"
        }
        onConfirm={async () => {
          if (!toggleTarget) return;
          setToggleBusy(true);
          try {
            const isActive =
              (toggleTarget.status || "ACTIVE").toUpperCase() === "ACTIVE";
            if (isActive) {
              await AuthApi.lockUser(toggleTarget.id);
            } else {
              await AuthApi.unlockUser(toggleTarget.id);
            }
            pushToast({
              title: isActive ? "Đã khóa tài khoản" : "Đã mở khóa tài khoản",
              tone: "success",
            });
            setToggleTarget(null);
            load();
          } catch (err) {
            pushToast({ title: getErrorMessage(err), tone: "danger" });
          } finally {
            setToggleBusy(false);
          }
        }}
      />
    </div>
  );
}
