import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/app_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../viewmodels/profile_viewmodel.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<ProfileViewModel>().loadProfile();
    });
  }

  void _showEditPharmacyDialog(BuildContext context) {
    final vm = context.read<ProfileViewModel>();
    final current = vm.pharmacy;
    if (current == null) return;

    final nameCtrl = TextEditingController(text: current.pharmacyName);
    final licenseCtrl = TextEditingController(text: current.licenseNumber);
    final phoneCtrl = TextEditingController(text: current.phone);
    final addressCtrl = TextEditingController(text: current.address);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cập nhật thông tin nhà thuốc'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CustomTextField(controller: nameCtrl, label: 'Tên nhà thuốc'),
                const SizedBox(height: 12),
                CustomTextField(controller: licenseCtrl, label: 'Số giấy phép GPP'),
                const SizedBox(height: 12),
                CustomTextField(controller: phoneCtrl, label: 'Số điện thoại'),
                const SizedBox(height: 12),
                CustomTextField(
                    controller: addressCtrl, label: 'Địa chỉ', maxLines: 2),
              ],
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
              await vm.updatePharmacy(
                current.copyWith(
                  pharmacyName: nameCtrl.text.trim(),
                  licenseNumber: licenseCtrl.text.trim(),
                  phone: phoneCtrl.text.trim(),
                  address: addressCtrl.text.trim(),
                ),
              );
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                context.showSnack('Đã cập nhật thông tin nhà thuốc');
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authVm = context.watch<AuthViewModel>();
    final profileVm = context.watch<ProfileViewModel>();
    final themeCtrl = context.watch<ThemeController>();
    final user = authVm.currentUser;
    final pharmacy = profileVm.pharmacy;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                      child: const Icon(
                        Icons.person_rounded,
                        size: 32,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user?.fullName ?? 'Dược sĩ',
                            style: context.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '@${user?.username ?? 'user'}',
                            style: context.textTheme.bodySmall?.copyWith(
                              color: context.colors.onSurface
                                  .withValues(alpha: 0.65),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          StatusBadge(
                            label: user?.role ?? 'Pharmacist',
                            color: authVm.isAdmin
                                ? AppColors.primary
                                : AppColors.secondary,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.store_mall_directory_outlined,
                            color: AppColors.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Thông tin nhà thuốc',
                            style: context.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton.icon(
                          onPressed: () => _showEditPharmacyDialog(context),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Sửa'),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    if (pharmacy != null) ...[
                      _InfoRow(
                          label: 'Tên cơ sở', value: pharmacy.pharmacyName),
                      _InfoRow(label: 'Số GPP', value: pharmacy.licenseNumber),
                      _InfoRow(label: 'Điện thoại', value: pharmacy.phone),
                      _InfoRow(label: 'Địa chỉ', value: pharmacy.address),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Giao diện hiển thị',
                      style: context.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ChoiceChip(
                          avatar: const Icon(Icons.light_mode_outlined, size: 18),
                          label: const Text('Sáng'),
                          selected: themeCtrl.themeMode == ThemeMode.light,
                          onSelected: (_) =>
                              themeCtrl.setThemeMode(ThemeMode.light),
                        ),
                        ChoiceChip(
                          avatar: const Icon(Icons.dark_mode_outlined, size: 18),
                          label: const Text('Tối'),
                          selected: themeCtrl.themeMode == ThemeMode.dark,
                          onSelected: (_) =>
                              themeCtrl.setThemeMode(ThemeMode.dark),
                        ),
                        ChoiceChip(
                          avatar: const Icon(Icons.brightness_auto_outlined,
                              size: 18),
                          label: const Text('Hệ thống'),
                          selected: themeCtrl.themeMode == ThemeMode.system,
                          onSelected: (_) =>
                              themeCtrl.setThemeMode(ThemeMode.system),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.groups_outlined),
                    title: const Text('Nhân viên & Phân quyền'),
                    subtitle:
                        const Text('Quản lý dược sĩ, vai trò (SRS §2.1, §2.5)'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () =>
                        Navigator.pushNamed(context, AppRouter.employees),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.local_shipping_outlined),
                    title: const Text('Nhà cung cấp'),
                    subtitle: const Text('Danh sách công ty dược phẩm đối tác'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () =>
                        Navigator.pushNamed(context, AppRouter.suppliers),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.bar_chart_rounded),
                    title: const Text('Thống kê & Báo cáo'),
                    subtitle: const Text('Doanh thu, nhập hàng & thuốc bán chạy'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.pushNamed(context, AppRouter.reports),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            CustomButton(
              label: 'Đăng xuất',
              icon: Icons.logout_rounded,
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              onPressed: () async {
                await authVm.signOut();
                if (!context.mounted) return;
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  AppRouter.login,
                  (route) => false,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;

  const _InfoRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              label,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colors.onSurface.withValues(alpha: 0.65),
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: context.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
