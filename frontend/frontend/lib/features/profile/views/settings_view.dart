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

class SettingsView extends StatefulWidget {
  final VoidCallback? onBack;

  const SettingsView({super.key, this.onBack});

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  Map<String, dynamic>? _authInstance;
  bool? _reportingHealthy;
  bool _checkingHealth = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      context.read<ProfileViewModel>().loadProfile();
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
      subtitle: 'Lưu trữ cục bộ trên thiết bị này.',
      icon: Icons.domain_outlined,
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
    final profileVm = context.watch<ProfileViewModel>();
    final themeCtrl = context.watch<ThemeController>();
    final authVm = context.read<AuthViewModel>();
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
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Cài đặt hệ thống', style: LgText.largeTitle(lg)),
                    const SizedBox(height: 2),
                    Text(
                      'Tùy chỉnh giao diện, thông tin nhà thuốc và trạng thái dịch vụ SOA',
                      style: LgText.callout(lg),
                    ),
                  ],
                ),
                if (widget.onBack != null)
                  LgButton(
                    label: 'Tổng quan',
                    icon: Icons.arrow_back_rounded,
                    variant: LgButtonVariant.secondary,
                    onPressed: widget.onBack,
                  ),
              ],
            ),
            const SizedBox(height: 20),

            // Appearance card
            LgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Giao diện tối (Dark Mode)',
                              style: LgText.title3(lg),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Chuyển đổi bảng màu nền tối tương phản cao cho môi trường ánh sáng yếu.',
                              style: LgText.callout(lg),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: themeCtrl.isDark,
                        onChanged: (checked) => setThemeChecked(
                          themeCtrl,
                          checked,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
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

            // Pharmacy info card
            if (pharmacy != null)
              LgCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LgCardHeader(
                      title: 'Thông tin nhà thuốc',
                      caption: 'Lưu trữ cục bộ trên thiết bị này',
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

            // Service Health card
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
                                'Online · ${_authInstance!['hostname'] ?? _authInstance!['port'] ?? ''}',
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
                                label: 'Tổng hợp dự phòng',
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

            // Logout card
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
                        message: 'Bạn có chắc muốn đăng xuất khỏi hệ thống?',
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

  void setThemeChecked(ThemeController ctrl, bool checked) {
    ctrl.setThemeMode(checked ? ThemeMode.dark : ThemeMode.light);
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
            width: 145,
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
