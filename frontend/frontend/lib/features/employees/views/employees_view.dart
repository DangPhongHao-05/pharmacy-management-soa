import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../models/report_model.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../viewmodels/employees_viewmodel.dart';

class EmployeesView extends StatefulWidget {
  const EmployeesView({super.key});

  @override
  State<EmployeesView> createState() => _EmployeesViewState();
}

class _EmployeesViewState extends State<EmployeesView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<EmployeesViewModel>().loadEmployees();
    });
  }

  void _showCreateAccountDialog(BuildContext context) {
    final formKey = GlobalKey<FormState>();
    final usernameCtrl = TextEditingController();
    final passwordCtrl = TextEditingController();
    bool obscure = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Tạo tài khoản nhân viên'),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 400,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CustomTextField(
                      controller: usernameCtrl,
                      label: 'Tên đăng nhập',
                      prefixIcon: Icons.person_outline,
                      validator: Validators.username,
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: passwordCtrl,
                      label: 'Mật khẩu',
                      prefixIcon: Icons.lock_outline,
                      obscureText: obscure,
                      validator: Validators.password,
                      suffixIcon: IconButton(
                        icon: Icon(
                          obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                        onPressed: () => setLocal(() => obscure = !obscure),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Tài khoản mới mặc định có vai trò Nhân viên (STAFF) và trạng thái Hoạt động (ACTIVE).',
                      style: context.textTheme.bodySmall?.copyWith(
                        color: context.colors.onSurface.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Hủy'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final authVm = context.read<AuthViewModel>();
                final ok = await authVm.signUp(
                  usernameCtrl.text,
                  passwordCtrl.text,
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
              child: const Text('Tạo tài khoản'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmToggleLock(
    BuildContext context,
    EmployeeModel emp,
  ) async {
    final locking = emp.isActive;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(locking ? 'Khóa tài khoản?' : 'Mở khóa tài khoản?'),
        content: Text(
          locking
              ? 'Bạn có chắc muốn khóa tài khoản @${emp.username} (${emp.fullName})? Người dùng sẽ không thể đăng nhập.'
              : 'Bạn có chắc muốn mở khóa tài khoản @${emp.username} (${emp.fullName})?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            style: locking
                ? ElevatedButton.styleFrom(
                    backgroundColor: AppColors.error,
                    foregroundColor: Colors.white,
                  )
                : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(locking ? 'Khóa tài khoản' : 'Mở khóa'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;
    final err = await context.read<EmployeesViewModel>().toggleLockUser(emp);
    if (!context.mounted) return;
    context.showSnack(
      err ??
          (locking
              ? 'Đã khóa tài khoản @${emp.username}'
              : 'Đã mở khóa tài khoản @${emp.username}'),
      isError: err != null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EmployeesViewModel>();
    final authVm = context.watch<AuthViewModel>();
    final isAdmin = authVm.isAdmin;
    final currentUserId = authVm.currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nhân viên & Phân quyền'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => vm.loadEmployees(),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: Column(
            children: [
              SizedBox(
                height: 52,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  children: [
                    FilterChip(
                      label: const Text('Tất cả vai trò'),
                      selected: vm.selectedRole == null,
                      onSelected: (_) => vm.loadEmployees(clearRole: true),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('Quản lý (MANAGER)'),
                      selected: vm.selectedRole == 'MANAGER',
                      onSelected: (_) => vm.loadEmployees(role: 'MANAGER'),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('Nhân viên (STAFF)'),
                      selected: vm.selectedRole == 'STAFF',
                      onSelected: (_) => vm.loadEmployees(role: 'STAFF'),
                    ),
                    const SizedBox(width: 16),
                    FilterChip(
                      label: const Text('Mọi trạng thái'),
                      selected: vm.selectedStatus == null,
                      onSelected: (_) => vm.loadEmployees(clearStatus: true),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('Hoạt động'),
                      selected: vm.selectedStatus == 'ACTIVE',
                      onSelected: (_) => vm.loadEmployees(status: 'ACTIVE'),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('Đã khóa'),
                      selected: vm.selectedStatus == 'INACTIVE',
                      onSelected: (_) => vm.loadEmployees(status: 'INACTIVE'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: vm.isLoading
                    ? const LoadingWidget(
                        message: 'Đang tải danh sách nhân viên...',
                      )
                    : vm.errorMessage != null
                        ? EmptyStateWidget(
                            icon: Icons.cloud_off_rounded,
                            title: 'Không tải được danh sách nhân viên',
                            subtitle: vm.errorMessage,
                            action: ElevatedButton.icon(
                              onPressed: () => vm.loadEmployees(),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Thử lại'),
                            ),
                          )
                        : vm.employees.isEmpty
                            ? const EmptyStateWidget(
                                icon: Icons.people_outline_rounded,
                                title: 'Không có nhân viên phù hợp bộ lọc',
                              )
                            : RefreshIndicator(
                                onRefresh: () => vm.loadEmployees(),
                                child: ListView.separated(
                                  padding:
                                      const EdgeInsets.fromLTRB(16, 8, 16, 88),
                                  itemCount: vm.employees.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 10),
                                  itemBuilder: (context, index) {
                                    final emp = vm.employees[index];
                                    final empIsManager = emp.isManager;
                                    final isBusy = vm.busyUserId == emp.id;
                                    final canToggleLock =
                                        isAdmin && emp.id != currentUserId;
                                    final subtitleText = emp.phone.isNotEmpty
                                        ? '@${emp.username} • SĐT: ${emp.phone}'
                                        : '@${emp.username}';

                                    return Card(
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Row(
                                          children: [
                                            CircleAvatar(
                                              backgroundColor: (empIsManager
                                                      ? AppColors.primary
                                                      : AppColors.secondary)
                                                  .withValues(alpha: 0.14),
                                              child: Icon(
                                                Icons.badge_outlined,
                                                color: empIsManager
                                                    ? AppColors.primary
                                                    : AppColors.secondary,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    emp.fullName,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    subtitleText,
                                                    style: context
                                                        .textTheme.bodySmall,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Wrap(
                                                    spacing: 6,
                                                    runSpacing: 4,
                                                    children: [
                                                      StatusBadge(
                                                        label: empIsManager
                                                            ? 'Quản lý'
                                                            : 'Nhân viên',
                                                        color: empIsManager
                                                            ? AppColors.primary
                                                            : AppColors.info,
                                                      ),
                                                      StatusBadge(
                                                        label: emp.isActive
                                                            ? 'Hoạt động'
                                                            : 'Đã khóa',
                                                        color: emp.isActive
                                                            ? AppColors.success
                                                            : AppColors.error,
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (canToggleLock)
                                              isBusy
                                                  ? const Padding(
                                                      padding:
                                                          EdgeInsets.all(12),
                                                      child: SizedBox(
                                                        width: 20,
                                                        height: 20,
                                                        child:
                                                            CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                        ),
                                                      ),
                                                    )
                                                  : IconButton(
                                                      tooltip: emp.isActive
                                                          ? 'Khóa tài khoản'
                                                          : 'Mở khóa tài khoản',
                                                      icon: Icon(
                                                        emp.isActive
                                                            ? Icons
                                                                .lock_outline_rounded
                                                            : Icons
                                                                .lock_open_rounded,
                                                        color: emp.isActive
                                                            ? AppColors.error
                                                            : AppColors.success,
                                                      ),
                                                      onPressed: () =>
                                                          _confirmToggleLock(
                                                        context,
                                                        emp,
                                                      ),
                                                    ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: isAdmin
          ? FloatingActionButton.extended(
              onPressed: () => _showCreateAccountDialog(context),
              icon: const Icon(Icons.person_add_alt_1_rounded),
              label: const Text('Tạo tài khoản'),
            )
          : null,
    );
  }
}
