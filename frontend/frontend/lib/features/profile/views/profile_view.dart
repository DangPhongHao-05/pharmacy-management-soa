import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/app_router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/lg_tokens.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/widgets/lg/lg_widgets.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../reports/viewmodels/reports_viewmodel.dart';
import '../viewmodels/profile_viewmodel.dart';

class ProfileView extends StatefulWidget {
  const ProfileView({super.key});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  Map<String, dynamic>? _authInstance;
  bool? _reportingHealthy;
  bool _checkingHealth = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      context.read<ProfileViewModel>().loadProfile();
      context.read<AuthViewModel>().fetchCurrentUser();
      _checkSystemStatus();
    });
  }

  Future<void> _checkSystemStatus() async {
    setState(() => _checkingHealth = true);
    final authVm = context.read<AuthViewModel>();
    final reportsVm = context.read<ReportsViewModel>();
    final results = await Future.wait([
      authVm.getInstanceInfo(),
      reportsVm.checkHealth(),
    ]);
    if (!mounted) return;
    setState(() {
      _authInstance = results[0] as Map<String, dynamic>?;
      _reportingHealthy = results[1] as bool?;
      _checkingHealth = false;
    });
  }

  Future<void> _showEditUserProfileModal(BuildContext context) async {
    final authVm = context.read<AuthViewModel>();
    final user = authVm.currentUser;
    if (user == null) return;

    final displayCtrl = TextEditingController(text: user.displayName ?? '');
    final emailCtrl = TextEditingController(text: user.email ?? '');

    await showLgModal(
      context: context,
      title: 'Chỉnh sửa hồ sơ cá nhân',
      icon: Icons.person_outline_rounded,
      maxWidth: 440,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomTextField(
            controller: displayCtrl,
            label: 'Họ và tên hiển thị',
            hint: 'vd: Dược sĩ Nguyễn An',
          ),
          const SizedBox(height: 12),
          CustomTextField(
            controller: emailCtrl,
            label: 'Email',
            hint: 'vd: an@nhathuoc.vn',
            keyboardType: TextInputType.emailAddress,
          ),
        ],
      ),
      footerBuilder: (ctx) => [
        LgButton(
          label: 'Hủy',
          variant: LgButtonVariant.secondary,
          onPressed: () => Navigator.pop(ctx),
        ),
        LgButton(
          label: 'Lưu thay đổi',
          variant: LgButtonVariant.accent,
          onPressed: () async {
            final err = await authVm.updateProfile(
              displayName: displayCtrl.text.trim(),
              email: emailCtrl.text.trim(),
            );
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) {
              context.showSnack(
                err ?? 'Đã cập nhật hồ sơ cá nhân',
                isError: err != null,
              );
            }
          },
        ),
      ],
    );
  }

  Future<void> _showChangePasswordModal(BuildContext context) async {
    final authVm = context.read<AuthViewModel>();
    final oldCtrl = TextEditingController();
    final newCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showLgModal(
      context: context,
      title: 'Đổi mật khẩu',
      icon: Icons.lock_outline_rounded,
      maxWidth: 420,
      builder: (ctx) => Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomTextField(
              controller: oldCtrl,
              label: 'Mật khẩu hiện tại *',
              obscureText: true,
              validator: (v) =>
                  (v == null || v.isEmpty) ? 'Vui lòng nhập mật khẩu cũ' : null,
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: newCtrl,
              label: 'Mật khẩu mới *',
              obscureText: true,
              validator: (v) => (v == null || v.length < 6)
                  ? 'Mật khẩu tối thiểu 6 ký tự'
                  : null,
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: confirmCtrl,
              label: 'Xác nhận mật khẩu mới *',
              obscureText: true,
              validator: (v) =>
                  v != newCtrl.text ? 'Mật khẩu xác nhận không khớp' : null,
            ),
          ],
        ),
      ),
      footerBuilder: (ctx) => [
        LgButton(
          label: 'Hủy',
          variant: LgButtonVariant.secondary,
          onPressed: () => Navigator.pop(ctx),
        ),
        LgButton(
          label: 'Cập nhật mật khẩu',
          variant: LgButtonVariant.accent,
          onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            final err = await authVm.changePassword(
              oldPassword: oldCtrl.text,
              newPassword: newCtrl.text,
            );
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) {
              context.showSnack(
                err ?? 'Đã đổi mật khẩu thành công',
                isError: err != null,
              );
            }
          },
        ),
      ],
    );
  }

  Future<void> _showVerifyEmailModal(BuildContext context) async {
    final authVm = context.read<AuthViewModel>();
    final email = authVm.currentUser?.email;
    final sendErr = await authVm.sendEmailVerification(email: email);
    if (!context.mounted) return;
    if (sendErr != null) {
      context.showSnack(sendErr, isError: true);
      return;
    }
    context.showSnack('Đã gửi mã xác thực tới $email');

    final codeCtrl = TextEditingController();
    await showLgModal(
      context: context,
      title: 'Xác thực email',
      subtitle: 'Nhập mã xác thực được gửi tới ${email ?? 'email của bạn'}.',
      icon: Icons.mark_email_read_outlined,
      maxWidth: 400,
      builder: (ctx) => CustomTextField(
        controller: codeCtrl,
        label: 'Mã xác thực (OTP) *',
        hint: 'Nhập mã...',
      ),
      footerBuilder: (ctx) => [
        LgButton(
          label: 'Hủy',
          variant: LgButtonVariant.secondary,
          onPressed: () => Navigator.pop(ctx),
        ),
        LgButton(
          label: 'Xác thực',
          variant: LgButtonVariant.accent,
          onPressed: () async {
            final err = await authVm.verifyEmail(codeCtrl.text.trim());
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) {
              context.showSnack(
                err ?? 'Email đã được xác thực thành công',
                isError: err != null,
              );
            }
          },
        ),
      ],
    );
  }

  Future<void> _showEditPharmacyModal(BuildContext context) async {
    final vm = context.read<ProfileViewModel>();
    final current = vm.pharmacy;
    if (current == null) return;

    final nameCtrl = TextEditingController(text: current.pharmacyName);
    final licenseCtrl = TextEditingController(text: current.licenseNumber);
    final phoneCtrl = TextEditingController(text: current.phone);
    final addressCtrl = TextEditingController(text: current.address);

    await showLgModal(
      context: context,
      title: 'Cập nhật thông tin nhà thuốc',
      subtitle: 'Dữ liệu được lưu trữ cục bộ trên thiết bị này.',
      icon: Icons.storefront_outlined,
      maxWidth: 460,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomTextField(controller: nameCtrl, label: 'Tên nhà thuốc'),
          const SizedBox(height: 12),
          CustomTextField(controller: licenseCtrl, label: 'Số giấy phép GPP'),
          const SizedBox(height: 12),
          CustomTextField(controller: phoneCtrl, label: 'Số điện thoại'),
          const SizedBox(height: 12),
          CustomTextField(
            controller: addressCtrl,
            label: 'Địa chỉ',
            maxLines: 2,
          ),
        ],
      ),
      footerBuilder: (ctx) => [
        LgButton(
          label: 'Hủy',
          variant: LgButtonVariant.secondary,
          onPressed: () => Navigator.pop(ctx),
        ),
        LgButton(
          label: 'Lưu thay đổi',
          variant: LgButtonVariant.accent,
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
              context.showSnack('Đã lưu thông tin nhà thuốc');
            }
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final authVm = context.watch<AuthViewModel>();
    final profileVm = context.watch<ProfileViewModel>();
    final themeCtrl = context.watch<ThemeController>();
    final user = authVm.currentUser;
    final pharmacy = profileVm.pharmacy;
    final pad = LgSpacing.pagePad(context);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxWidth: LgSpacing.maxSettingsWidth + pad * 2),
        child: ListView(
          padding: EdgeInsets.all(pad),
          children: [
            // 1. Account card
            LgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: lg.surface3,
                          borderRadius: LgRadius.pillAll,
                          border: Border.all(color: lg.hairline),
                        ),
                        child: Text(
                          user?.initials ?? 'U',
                          style: LgText.title2(lg),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user?.effectiveName ?? 'Nhân viên',
                              style: LgText.title2(lg),
                            ),
                            Text(
                              '@${user?.username ?? '-'}${user?.email != null && user!.email!.isNotEmpty ? ' • ${user.email}' : ''}',
                              style: LgText.callout(lg),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              children: [
                                LgBadge(
                                  label: user?.role ?? 'STAFF',
                                  tone: authVm.isAdmin
                                      ? LgTone.info
                                      : LgTone.neutral,
                                ),
                                LgBadge(
                                  label: (user?.isActive ?? true)
                                      ? 'Hoạt động'
                                      : 'Đã khóa',
                                  tone: (user?.isActive ?? true)
                                      ? LgTone.success
                                      : LgTone.danger,
                                ),
                                if (user?.email != null &&
                                    user!.email!.isNotEmpty)
                                  LgBadge(
                                    label: user.emailVerified
                                        ? 'Email đã xác thực'
                                        : 'Chưa xác thực email',
                                    tone: user.emailVerified
                                        ? LgTone.success
                                        : LgTone.warning,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      LgButton(
                        label: 'Chỉnh sửa hồ sơ',
                        icon: Icons.edit_outlined,
                        variant: LgButtonVariant.secondary,
                        onPressed: () => _showEditUserProfileModal(context),
                      ),
                      if (user?.email != null &&
                          user!.email!.isNotEmpty &&
                          !user.emailVerified)
                        LgButton(
                          label: 'Xác thực email',
                          icon: Icons.mark_email_read_outlined,
                          variant: LgButtonVariant.secondary,
                          onPressed: () => _showVerifyEmailModal(context),
                        ),
                      LgButton(
                        label: 'Đổi mật khẩu',
                        icon: Icons.lock_outline_rounded,
                        variant: LgButtonVariant.secondary,
                        onPressed: () => _showChangePasswordModal(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 2. Pharmacy info card
            if (pharmacy != null)
              LgCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LgCardHeader(
                      title: 'Thông tin nhà thuốc',
                      caption: 'Lưu trữ cục bộ trên thiết bị',
                      action: LgButton(
                        label: 'Chỉnh sửa',
                        variant: LgButtonVariant.secondary,
                        size: LgButtonSize.xs,
                        onPressed: () => _showEditPharmacyModal(context),
                      ),
                    ),
                    _InfoRow('Tên nhà thuốc', pharmacy.pharmacyName, lg),
                    _InfoRow('Số giấy phép GPP', pharmacy.licenseNumber, lg),
                    _InfoRow('Số điện thoại', pharmacy.phone, lg),
                    _InfoRow('Địa chỉ', pharmacy.address, lg, last: true),
                  ],
                ),
              ),
            const SizedBox(height: 16),

            // 3. Appearance
            LgCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Giao diện hiển thị', style: LgText.title3(lg)),
                        const SizedBox(height: 2),
                        Text(
                          'Chuyển đổi giữa chế độ sáng, tối hoặc theo hệ thống.',
                          style: LgText.callout(lg),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  LgSegmentedControl<ThemeMode>(
                    items: const [
                      (ThemeMode.light, 'Sáng'),
                      (ThemeMode.dark, 'Tối'),
                      (ThemeMode.system, 'Hệ thống'),
                    ],
                    value: themeCtrl.themeMode,
                    onChanged: themeCtrl.setThemeMode,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 4. System status
            LgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LgCardHeader(
                    title: 'Trạng thái dịch vụ SOA',
                    caption: 'Kiểm tra kết nối Auth & Reporting Service',
                    action: LgButton(
                      label: 'Kiểm tra',
                      size: LgButtonSize.xs,
                      variant: LgButtonVariant.secondary,
                      loading: _checkingHealth,
                      onPressed: _checkSystemStatus,
                    ),
                  ),
                  _StatusRow(
                    'Auth Service (/api/auth/instance)',
                    _authInstance != null
                        ? LgBadge(
                            label:
                                'Online • ${_authInstance!['hostname'] ?? 'port ${_authInstance!['port'] ?? ''}'}',
                            tone: LgTone.success,
                          )
                        : const LgBadge(
                            label: 'Không phản hồi',
                            tone: LgTone.neutral,
                          ),
                    lg,
                  ),
                  _StatusRow(
                    'Reporting Service (/api/report/health)',
                    _reportingHealthy == true
                        ? const LgBadge(label: 'Online', tone: LgTone.success)
                        : _reportingHealthy == false
                            ? const LgBadge(
                                label: 'Chế độ tổng hợp dự phòng',
                                tone: LgTone.warning,
                              )
                            : const LgBadge(
                                label: 'Chưa kiểm tra',
                                tone: LgTone.neutral,
                              ),
                    lg,
                    last: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 5. Logout
            LgCard(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Phiên đăng nhập', style: LgText.title3(lg)),
                        const SizedBox(height: 2),
                        Text(
                          'Đăng xuất an toàn khỏi tài khoản hiện tại.',
                          style: LgText.callout(lg),
                        ),
                      ],
                    ),
                  ),
                  LgButton(
                    label: 'Đăng xuất',
                    icon: Icons.logout_rounded,
                    variant: LgButtonVariant.dangerGhost,
                    onPressed: () async {
                      final confirmed = await showLgConfirmDialog(
                        context: context,
                        title: 'Đăng xuất',
                        message:
                            'Bạn có chắc muốn đăng xuất khỏi hệ thống?',
                        confirmLabel: 'Đăng xuất',
                        destructive: true,
                      );
                      if (!confirmed || !context.mounted) return;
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
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final LgColors lg;
  final bool last;

  const _InfoRow(this.label, this.value, this.lg, {this.last = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: lg.hairline, width: 1)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(label, style: LgText.callout(lg)),
          ),
          Expanded(
            child: Text(value, style: LgText.body(lg)),
          ),
        ],
      ),
    );
  }
}

class _StatusRow extends StatelessWidget {
  final String label;
  final Widget badge;
  final LgColors lg;
  final bool last;

  const _StatusRow(this.label, this.badge, this.lg, {this.last = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: last
            ? null
            : Border(bottom: BorderSide(color: lg.hairline, width: 1)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(label, style: LgText.callout(lg))),
          const SizedBox(width: 8),
          badge,
        ],
      ),
    );
  }
}
