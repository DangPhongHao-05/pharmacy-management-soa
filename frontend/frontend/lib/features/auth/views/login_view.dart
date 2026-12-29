import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/routes/app_router.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/lg_tokens.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/widgets/lg/lg_widgets.dart';
import '../viewmodels/auth_viewmodel.dart';

const _capabilities = [
  (
    Icons.domain_outlined,
    'Quản lý nhà thuốc tập trung',
    'Đồng bộ kho thuốc, đơn hàng, khách hàng và báo cáo doanh thu trên một nền tảng SOA.',
  ),
  (
    Icons.shield_outlined,
    'Phân quyền theo vai trò minh bạch',
    'Kiểm soát chặt chẽ quyền hạn Quản lý (MANAGER) và Nhân viên (STAFF) qua JWT & Gateway.',
  ),
  (
    Icons.how_to_reg_outlined,
    'Xác thực đa phương thức an toàn',
    'Hỗ trợ đăng nhập nội bộ, Google/Mezon OAuth2, xác thực email OTP và làm mới phiên tự động.',
  ),
];

class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final authVm = context.read<AuthViewModel>();
    final ok = await authVm.signIn(_usernameCtrl.text, _passwordCtrl.text);
    if (!mounted) return;
    if (ok) {
      Navigator.pushNamedAndRemoveUntil(
        context,
        AppRouter.home,
        (route) => false,
      );
    } else if (authVm.errorMessage != null) {
      context.showSnack(authVm.errorMessage!, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final authVm = context.watch<AuthViewModel>();
    final themeCtrl = context.watch<ThemeController>();
    final isDesktop =
        MediaQuery.sizeOf(context).width >= LgSpacing.desktopBreakpoint;

    final formCard = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 400),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!isDesktop) ...[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.science_outlined, size: 22, color: lg.accentStrong),
                const SizedBox(width: 8),
                Text('PharmacySOA', style: LgText.title2(lg)),
              ],
            ),
            const SizedBox(height: 20),
          ],
          LgCard(
            padding: const EdgeInsets.all(28),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Đăng nhập hệ thống', style: LgText.title1(lg)),
                  const SizedBox(height: 4),
                  Text(
                    'Truy cập không gian quản lý nhà thuốc PharmacySOA',
                    style: LgText.callout(lg),
                  ),
                  const SizedBox(height: 24),
                  CustomTextField(
                    controller: _usernameCtrl,
                    label: 'Tên đăng nhập',
                    hint: 'Nhập tên đăng nhập…',
                    prefixIcon: Icons.person_outline_rounded,
                    validator: Validators.username,
                  ),
                  const SizedBox(height: 14),
                  CustomTextField(
                    controller: _passwordCtrl,
                    label: 'Mật khẩu',
                    hint: 'Nhập mật khẩu…',
                    prefixIcon: Icons.lock_outline_rounded,
                    obscureText: _obscurePassword,
                    validator: Validators.password,
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        size: 18,
                        color: lg.ink3,
                      ),
                      onPressed: () => setState(
                        () => _obscurePassword = !_obscurePassword,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  CustomButton(
                    label: 'Đăng nhập',
                    isLoading: authVm.isLoading,
                    icon: Icons.login_rounded,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: 18),
                  Divider(color: lg.hairline),
                  const SizedBox(height: 12),
                  Text(
                    'Tài khoản mới do Quản lý (MANAGER) cấp phát trong mục Nhân viên.',
                    textAlign: TextAlign.center,
                    style: LgText.callout(lg),
                  ),
                ],
              ),
            ),
          ),
          if (!isDesktop) ...[
            const SizedBox(height: 18),
            Text(
              'Hệ thống Quản lý Nhà thuốc PharmacySOA',
              textAlign: TextAlign.center,
              style: LgText.subhead(lg, color: lg.ink3),
            ),
          ],
        ],
      ),
    );

    return Scaffold(
      backgroundColor: lg.canvasSubtle,
      body: Row(
        children: [
          if (isDesktop)
            Expanded(
              flex: 10,
              child: Container(
                decoration: BoxDecoration(
                  color: lg.canvas,
                  border:
                      Border(right: BorderSide(color: lg.hairline, width: 1)),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 52, vertical: 44),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.science_outlined,
                          size: 22,
                          color: lg.accentStrong,
                        ),
                        const SizedBox(width: 8),
                        Text('PharmacySOA', style: LgText.title2(lg)),
                      ],
                    ),
                    const Spacer(),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text.rich(
                            TextSpan(
                              style: LgText.largeTitle(lg),
                              children: [
                                const TextSpan(
                                  text: 'Chuẩn hóa vận hành nhà thuốc. ',
                                ),
                                TextSpan(
                                  text:
                                      'Quản lý tồn kho, bán hàng và nhân sự tập trung.',
                                  style: TextStyle(color: lg.ink2),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Không gian làm việc thống nhất cho quản lý và đội ngũ nhân viên nhà thuốc.',
                            style: LgText.body(lg, color: lg.ink2),
                          ),
                          const SizedBox(height: 32),
                          for (final item in _capabilities) ...[
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: lg.surface2,
                                    borderRadius: LgRadius.controlAll,
                                    border: Border.all(color: lg.hairline),
                                  ),
                                  child: Icon(
                                    item.$1,
                                    size: 17,
                                    color: lg.ink2,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(item.$2, style: LgText.headline(lg)),
                                      const SizedBox(height: 2),
                                      Text(item.$3, style: LgText.callout(lg)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                          ],
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Hệ thống Quản lý Nhà thuốc PharmacySOA',
                      style: LgText.subhead(lg, color: lg.ink3),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            flex: 12,
            child: Stack(
              children: [
                Positioned(
                  top: 16,
                  right: 16,
                  child: IconButton(
                    tooltip: themeCtrl.isDark ? 'Chế độ sáng' : 'Chế độ tối',
                    icon: Icon(
                      themeCtrl.isDark
                          ? Icons.light_mode_outlined
                          : Icons.dark_mode_outlined,
                      size: 18,
                      color: lg.ink2,
                    ),
                    onPressed: themeCtrl.toggleTheme,
                  ),
                ),
                Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: formCard,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
