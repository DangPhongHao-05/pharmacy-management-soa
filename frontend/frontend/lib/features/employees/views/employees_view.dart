import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/lg_tokens.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../models/report_model.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/lg/lg_widgets.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../viewmodels/employees_viewmodel.dart';

class EmployeesView extends StatefulWidget {
  final bool standalone;

  const EmployeesView({super.key, this.standalone = false});

  @override
  State<EmployeesView> createState() => _EmployeesViewState();
}

class _EmployeesViewState extends State<EmployeesView> {
  final _searchCtrl = TextEditingController();
  String _searchText = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<EmployeesViewModel>().loadEmployees();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showCreateAccountModal(BuildContext context) async {
    final formKey = GlobalKey<FormState>();
    final usernameCtrl = TextEditingController();
    final displayNameCtrl = TextEditingController();
    final emailCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    bool obscure = true;

    await showLgModal(
      context: context,
      title: 'Tạo tài khoản nhân viên',
      subtitle: 'Mặc định vai trò STAFF và trạng thái ACTIVE.',
      icon: Icons.person_add_alt_1_outlined,
      maxWidth: 440,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomTextField(
                controller: usernameCtrl,
                label: 'Tên đăng nhập *',
                prefixIcon: Icons.person_outline_rounded,
                validator: Validators.username,
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: displayNameCtrl,
                label: 'Họ và tên hiển thị',
                hint: 'Tùy chọn',
                prefixIcon: Icons.badge_outlined,
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: emailCtrl,
                label: 'Email',
                hint: 'Tùy chọn',
                prefixIcon: Icons.mail_outline_rounded,
                keyboardType: TextInputType.emailAddress,
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: passwordCtrl,
                label: 'Mật khẩu *',
                prefixIcon: Icons.lock_outline_rounded,
                obscureText: obscure,
                validator: Validators.password,
                suffixIcon: IconButton(
                  icon: Icon(
                    obscure
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    size: 18,
                  ),
                  onPressed: () => setLocal(() => obscure = !obscure),
                ),
              ),
            ],
          ),
        ),
      ),
      footerBuilder: (ctx) => [
        LgButton(
          label: 'Hủy',
          variant: LgButtonVariant.secondary,
          onPressed: () => Navigator.pop(ctx),
        ),
        LgButton(
          label: 'Tạo tài khoản',
          variant: LgButtonVariant.accent,
          onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            final authVm = context.read<AuthViewModel>();
            final ok = await authVm.signUp(
              usernameCtrl.text,
              passwordCtrl.text,
              displayName: displayNameCtrl.text,
              email: emailCtrl.text,
            );
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) {
              if (ok) {
                context.showSnack(
                  'Đã tạo tài khoản ${usernameCtrl.text.trim()} (STAFF)',
                );
                context.read<EmployeesViewModel>().loadEmployees();
              } else {
                context.showSnack(
                  authVm.errorMessage ?? 'Tạo tài khoản thất bại',
                  isError: true,
                );
              }
            }
          },
        ),
      ],
    );
  }

  Future<void> _confirmToggleLock(
    BuildContext context,
    EmployeeModel emp,
  ) async {
    final vm = context.read<EmployeesViewModel>();
    final locking = emp.isActive;
    final ok = await showLgConfirmDialog(
      context: context,
      title: locking ? 'Khóa tài khoản' : 'Mở khóa tài khoản',
      message: locking
          ? 'Tài khoản "${emp.username}" sẽ không thể đăng nhập cho tới khi được mở khóa.'
          : 'Tài khoản "${emp.username}" sẽ được phép đăng nhập trở lại.',
      confirmLabel: locking ? 'Khóa tài khoản' : 'Mở khóa',
      destructive: locking,
    );
    if (!ok || !context.mounted) return;
    final err = await vm.toggleLockUser(emp);
    if (context.mounted) {
      context.showSnack(
        err ??
            (locking
                ? 'Đã khóa tài khoản ${emp.username}'
                : 'Đã mở khóa tài khoản ${emp.username}'),
        isError: err != null,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final vm = context.watch<EmployeesViewModel>();
    final authVm = context.watch<AuthViewModel>();
    final pad = LgSpacing.pagePad(context);

    final q = _searchText.trim().toLowerCase();
    final filtered = q.isEmpty
        ? vm.employees
        : vm.employees.where((e) {
            return e.username.toLowerCase().contains(q) ||
                e.fullName.toLowerCase().contains(q) ||
                e.email.toLowerCase().contains(q);
          }).toList();

    final content = vm.isLoading && vm.employees.isEmpty
        ? const LoadingWidget(message: 'Đang tải danh sách nhân viên...')
        : vm.errorMessage != null && vm.employees.isEmpty
            ? EmptyStateWidget(
                icon: Icons.admin_panel_settings_outlined,
                title: 'Không tải được danh sách nhân viên',
                subtitle: vm.errorMessage,
                action: LgButton(
                  label: 'Thử lại',
                  icon: Icons.refresh_rounded,
                  onPressed: vm.loadEmployees,
                ),
              )
            : Padding(
                padding: EdgeInsets.all(pad),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 8,
                      children: [
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            SizedBox(
                              width: 240,
                              child: CustomTextField(
                                controller: _searchCtrl,
                                label: 'Tìm nhân viên',
                                hint: 'Tên, username, email...',
                                prefixIcon: Icons.search_rounded,
                                onChanged: (v) =>
                                    setState(() => _searchText = v),
                              ),
                            ),
                            SizedBox(
                              width: 155,
                              child: DropdownButtonFormField<String>(
                                initialValue: vm.selectedRole ?? '',
                                isExpanded: true,
                                decoration:
                                    const InputDecoration(labelText: 'Vai trò'),
                                items: const [
                                  DropdownMenuItem(value: '', child: Text('Tất cả')),
                                  DropdownMenuItem(
                                      value: 'MANAGER', child: Text('MANAGER')),
                                  DropdownMenuItem(
                                      value: 'STAFF', child: Text('STAFF')),
                                ],
                                onChanged: (v) => vm.loadEmployees(
                                  role: v,
                                  clearRole: v == null || v.isEmpty,
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 160,
                              child: DropdownButtonFormField<String>(
                                initialValue: vm.selectedStatus ?? '',
                                isExpanded: true,
                                decoration: const InputDecoration(
                                    labelText: 'Trạng thái'),
                                items: const [
                                  DropdownMenuItem(value: '', child: Text('Tất cả')),
                                  DropdownMenuItem(
                                      value: 'ACTIVE', child: Text('Hoạt động')),
                                  DropdownMenuItem(
                                      value: 'INACTIVE', child: Text('Đã khóa')),
                                ],
                                onChanged: (v) => vm.loadEmployees(
                                  status: v,
                                  clearStatus: v == null || v.isEmpty,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            LgButton(
                              label: 'Làm mới',
                              icon: Icons.refresh_rounded,
                              variant: LgButtonVariant.secondary,
                              onPressed: vm.loadEmployees,
                            ),
                            if (authVm.isAdmin) ...[
                              const SizedBox(width: 8),
                              LgButton(
                                label: 'Tạo tài khoản',
                                icon: Icons.person_add_alt_1_outlined,
                                variant: LgButtonVariant.accent,
                                onPressed: () =>
                                    _showCreateAccountModal(context),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: LgCard(
                        padded: false,
                        child: SingleChildScrollView(
                          child: LgDataTable<EmployeeModel>(
                            minWidth: 740,
                            rows: filtered,
                            emptyWidget: const Padding(
                              padding: EdgeInsets.all(32),
                              child: EmptyStateWidget(
                                icon: Icons.group_outlined,
                                title: 'Không tìm thấy nhân viên nào',
                              ),
                            ),
                            columns: [
                              LgTableColumn(
                                header: 'Nhân Viên',
                                flex: 2,
                                cell: (_, e) => Row(
                                  children: [
                                    Container(
                                      width: 30,
                                      height: 30,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: lg.surface3,
                                        borderRadius: LgRadius.pillAll,
                                        border: Border.all(color: lg.hairline),
                                      ),
                                      child: Text(
                                        e.initials,
                                        style: LgText.caption(
                                          lg,
                                          color: lg.ink,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Row(
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  e.fullName,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: LgText.headline(lg),
                                                ),
                                              ),
                                              if (authVm.currentUser?.id ==
                                                  e.id) ...[
                                                const SizedBox(width: 6),
                                                const LgBadge(
                                                  label: 'Bạn',
                                                  tone: LgTone.info,
                                                  dot: false,
                                                ),
                                              ],
                                            ],
                                          ),
                                          Text('@${e.username}',
                                              style: LgText.caption(lg)),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              LgTableColumn(
                                header: 'Email',
                                flex: 2,
                                cell: (_, e) => Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        e.email.isNotEmpty ? e.email : '-',
                                        overflow: TextOverflow.ellipsis,
                                        style: LgText.callout(lg),
                                      ),
                                    ),
                                    if (e.email.isNotEmpty && e.emailVerified)
                                      Padding(
                                        padding: const EdgeInsets.only(left: 4),
                                        child: Icon(
                                          Icons.verified_outlined,
                                          size: 14,
                                          color: lg.successText,
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                              LgTableColumn(
                                header: 'Vai Trò',
                                width: 120,
                                cell: (_, e) => LgBadge(
                                  label: e.role,
                                  tone: e.isManager
                                      ? LgTone.info
                                      : LgTone.neutral,
                                ),
                              ),
                              LgTableColumn(
                                header: 'Trạng Thái',
                                width: 125,
                                cell: (_, e) => LgBadge(
                                  label: e.isActive ? 'Hoạt động' : 'Đã khóa',
                                  tone: e.isActive
                                      ? LgTone.success
                                      : LgTone.danger,
                                ),
                              ),
                              LgTableColumn(
                                header: 'Thao Tác',
                                width: 130,
                                align: TextAlign.end,
                                cell: (_, e) {
                                  final isSelf =
                                      authVm.currentUser?.id == e.id;
                                  if (!authVm.isAdmin || isSelf) {
                                    return Text(
                                      isSelf ? 'Bạn' : 'Chỉ xem',
                                      style: LgText.caption(lg),
                                    );
                                  }
                                  return LgButton(
                                    label: e.isActive ? 'Khóa' : 'Mở khóa',
                                    size: LgButtonSize.xs,
                                    variant: e.isActive
                                        ? LgButtonVariant.dangerGhost
                                        : LgButtonVariant.secondary,
                                    loading: vm.busyUserId == e.id,
                                    onPressed: () =>
                                        _confirmToggleLock(context, e),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );

    if (!widget.standalone) return content;
    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý nhân viên')),
      body: content,
    );
  }
}
