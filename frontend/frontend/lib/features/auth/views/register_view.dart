import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/lg_tokens.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/widgets/lg/lg_widgets.dart';
import '../viewmodels/auth_viewmodel.dart';

class RegisterView extends StatefulWidget {
  const RegisterView({super.key});

  @override
  State<RegisterView> createState() => _RegisterViewState();
}

class _RegisterViewState extends State<RegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _usernameCtrl = TextEditingController();
  final _displayNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _usernameCtrl.dispose();
    _displayNameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final vm = context.read<AuthViewModel>();
    final ok = await vm.signUp(
      _usernameCtrl.text,
      _passwordCtrl.text,
      displayName: _displayNameCtrl.text,
      email: _emailCtrl.text,
    );
    if (!mounted) return;
    if (ok) {
      context.showSnack('Đăng ký thành công. Vui lòng đăng nhập.');
      Navigator.pop(context);
    } else if (vm.errorMessage != null) {
      context.showSnack(vm.errorMessage!, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final vm = context.watch<AuthViewModel>();
    final themeCtrl = context.watch<ThemeController>();
    final isDesktop =
        MediaQuery.sizeOf(context).width >= LgSpacing.desktopBreakpoint;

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
                          Icons.local_pharmacy_outlined,
                          size: 22,
                          color: lg.accentStrong,
                        ),
                        const SizedBox(width: 8),
                        Text('PharmaSOA', style: LgText.title2(lg)),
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
                                const TextSpan(text: 'Tạo tài khoản nhân viên. '),
                                TextSpan(
                                  text: 'Kết nối ngay với hệ thống nhà thuốc.',
                                  style: TextStyle(color: lg.ink2),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Tài khoản mới được tạo với vai trò Nhân viên (STAFF) và trạng thái Hoạt động (ACTIVE). Quản lý có thể kiểm soát truy cập trong mục Nhân viên.',
                            style: LgText.body(lg, color: lg.ink2),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'PharmaSOA • Auth Service',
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
                  left: 16,
                  child: LgButton(
                    label: 'Quay lại',
                    icon: Icons.arrow_back_rounded,
                    variant: LgButtonVariant.ghost,
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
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
                    padding: const EdgeInsets.fromLTRB(24, 64, 24, 24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: LgCard(
                        padding: const EdgeInsets.all(28),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('Đăng ký tài khoản',
                                  style: LgText.title1(lg)),
                              const SizedBox(height: 4),
                              Text(
                                'Nhập thông tin nhân viên mới để sử dụng hệ thống.',
                                style: LgText.callout(lg),
                              ),
                              const SizedBox(height: 20),
                              CustomTextField(
                                controller: _usernameCtrl,
                                label: 'Tên đăng nhập *',
                                hint: 'vd: duocsi_lan',
                                prefixIcon: Icons.person_outline_rounded,
                                validator: Validators.username,
                              ),
                              const SizedBox(height: 12),
                              CustomTextField(
                                controller: _displayNameCtrl,
                                label: 'Họ và tên hiển thị',
                                hint: 'Tùy chọn',
                                prefixIcon: Icons.badge_outlined,
                              ),
                              const SizedBox(height: 12),
                              CustomTextField(
                                controller: _emailCtrl,
                                label: 'Email',
                                hint: 'Tùy chọn (vd: ten@nhathuoc.vn)',
                                prefixIcon: Icons.mail_outline_rounded,
                                keyboardType: TextInputType.emailAddress,
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return null;
                                  }
                                  if (!v.contains('@') || !v.contains('.')) {
                                    return 'Email không hợp lệ';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 12),
                              CustomTextField(
                                controller: _passwordCtrl,
                                label: 'Mật khẩu *',
                                prefixIcon: Icons.lock_outline_rounded,
                                obscureText: _obscure,
                                validator: Validators.password,
                                suffixIcon: IconButton(
                                  icon: Icon(
                                    _obscure
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 18,
                                    color: lg.ink3,
                                  ),
                                  onPressed: () =>
                                      setState(() => _obscure = !_obscure),
                                ),
                              ),
                              const SizedBox(height: 12),
                              CustomTextField(
                                controller: _confirmCtrl,
                                label: 'Xác nhận mật khẩu *',
                                prefixIcon: Icons.lock_reset_outlined,
                                obscureText: _obscure,
                                validator: (v) {
                                  if (v != _passwordCtrl.text) {
                                    return 'Mật khẩu xác nhận không khớp';
                                  }
                                  return null;
                                },
                              ),
                              const SizedBox(height: 20),
                              CustomButton(
                                label: 'Tạo tài khoản',
                                isLoading: vm.isLoading,
                                icon: Icons.person_add_alt_1_rounded,
                                onPressed: _submit,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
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
