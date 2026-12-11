import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/loading_widget.dart';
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
    String selectedRole = 'Pharmacist';
    bool obscure = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Tạo tài khoản nhân viên / dược sĩ'),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 400,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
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
                    DropdownButtonFormField<String>(
                      initialValue: selectedRole,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Vai trò'),
                      items: const [
                        DropdownMenuItem(
                          value: 'Pharmacist',
                          child: Text('Dược sĩ (Pharmacist)'),
                        ),
                        DropdownMenuItem(
                          value: 'Staff',
                          child: Text('Nhân viên bán hàng (Staff)'),
                        ),
                        DropdownMenuItem(
                          value: 'Admin',
                          child: Text('Quản lý (Admin)'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setLocal(() => selectedRole = v);
                      },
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
                      'Đã tạo tài khoản ${usernameCtrl.text.trim()} ($selectedRole)',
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

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<EmployeesViewModel>();
    final isAdmin = context.watch<AuthViewModel>().isAdmin;

    return Scaffold(
      appBar: AppBar(title: const Text('Nhân viên & Phân quyền')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: vm.isLoading
              ? const LoadingWidget(message: 'Đang tải danh sách nhân viên...')
              : vm.errorMessage != null
                  ? EmptyStateWidget(
                      icon: Icons.cloud_off_rounded,
                      title: 'Không tải được danh sách nhân viên',
                      subtitle: vm.errorMessage,
                      action: ElevatedButton.icon(
                        onPressed: vm.loadEmployees,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Thử lại'),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                      itemCount: vm.employees.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final emp = vm.employees[index];
                        final empIsAdmin = emp.role.toLowerCase() == 'admin';
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: (empIsAdmin
                                      ? AppColors.primary
                                      : AppColors.secondary)
                                  .withValues(alpha: 0.14),
                              child: Icon(
                                Icons.badge_outlined,
                                color: empIsAdmin
                                    ? AppColors.primary
                                    : AppColors.secondary,
                              ),
                            ),
                            title: Text(
                              emp.fullName,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '@${emp.username} • SĐT: ${emp.phone}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: StatusBadge(
                              label: emp.role,
                              color:
                                  empIsAdmin ? AppColors.primary : AppColors.info,
                            ),
                          ),
                        );
                      },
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
