import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/lg_tokens.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/extensions/format_extensions.dart';
import '../../../shared/widgets/lg/lg_widgets.dart';
import '../../auth/models/user_session_model.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';

class ProfileView extends StatefulWidget {
  final VoidCallback? onBack;

  const ProfileView({super.key, this.onBack});

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  final _usernameCtrl = TextEditingController();
  final _displayNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  final _twoFactorOtpCtrl = TextEditingController();
  final _oldPwdCtrl = TextEditingController();
  final _newPwdCtrl = TextEditingController();
  final _confirmPwdCtrl = TextEditingController();

  bool _initialized = false;
  bool _isUpdatingProfile = false;
  bool _isSendingCode = false;
  bool _isVerifyingCode = false;
  bool _isSendingTwoFactorCode = false;
  bool _isConfirmingTwoFactor = false;
  bool _twoFactorCodeSent = false;
  int _twoFactorCountdown = 0;
  Timer? _twoFactorTimer;
  bool _codeSent = false;

  List<UserSessionModel> _sessions = [];
  bool _isLoadingSessions = false;
  String? _sessionsError;
  String? _revokingSessionId;
  bool _isRevokingOthers = false;
  int _countdown = 0;
  Timer? _countdownTimer;

  bool _showOldPwd = false;
  bool _showNewPwd = false;
  bool _showConfirmPwd = false;
  bool _isChangingPwd = false;
  String? _pwdError;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      context.read<AuthViewModel>().fetchCurrentUser();
      _loadSessions();
    });
  }

  Future<void> _loadSessions() async {
    setState(() {
      _isLoadingSessions = true;
      _sessionsError = null;
    });
    try {
      final list = await context.read<AuthViewModel>().getSessions();
      if (!mounted) return;
      setState(() => _sessions = list);
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _sessionsError = e
            .toString()
            .replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoadingSessions = false);
      }
    }
  }

  Future<void> _handleRevokeSession(String sessionId) async {
    setState(() => _revokingSessionId = sessionId);
    final err = await context.read<AuthViewModel>().revokeSession(sessionId);
    if (!mounted) return;
    setState(() => _revokingSessionId = null);
    if (err != null) {
      context.showSnack(err, isError: true);
      return;
    }
    setState(
      () => _sessions =
          _sessions.where((item) => item.sessionId != sessionId).toList(),
    );
    context.showSnack('Đã đăng xuất thiết bị đã chọn.');
  }

  Future<void> _handleRevokeOtherSessions() async {
    setState(() => _isRevokingOthers = true);
    final (count, err) =
        await context.read<AuthViewModel>().revokeOtherSessions();
    if (!mounted) return;
    setState(() => _isRevokingOthers = false);
    if (err != null) {
      context.showSnack(err, isError: true);
      return;
    }
    setState(
      () => _sessions = _sessions.where((item) => item.isCurrent).toList(),
    );
    context.showSnack(
      (count ?? 0) > 0
          ? 'Đã đăng xuất $count thiết bị khác.'
          : 'Không có thiết bị nào khác đang đăng nhập.',
    );
  }

  String _formatSessionTime(DateTime? dt) {
    if (dt == null) return 'Không xác định';
    final local = dt.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    final dd = local.day.toString().padLeft(2, '0');
    final mo = local.month.toString().padLeft(2, '0');
    return '$hh:$mm $dd/$mo/${local.year}';
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _twoFactorTimer?.cancel();
    _usernameCtrl.dispose();
    _displayNameCtrl.dispose();
    _emailCtrl.dispose();
    _otpCtrl.dispose();
    _twoFactorOtpCtrl.dispose();
    _oldPwdCtrl.dispose();
    _newPwdCtrl.dispose();
    _confirmPwdCtrl.dispose();
    super.dispose();
  }

  void _syncFieldsIfNeeded(String? displayName, String? email) {
    if (_initialized) return;
    _initialized = true;
    _displayNameCtrl.text = displayName ?? '';
    _emailCtrl.text = email ?? '';
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    setState(() => _countdown = 60);
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_countdown <= 1) {
        timer.cancel();
        setState(() => _countdown = 0);
      } else {
        setState(() => _countdown -= 1);
      }
    });
  }

  Future<void> _handleUpdateProfile() async {
    final authVm = context.read<AuthViewModel>();
    final user = authVm.currentUser;
    final name = _displayNameCtrl.text.trim();
    if (name.isEmpty) {
      context.showSnack('Tên hiển thị không được để trống', isError: true);
      return;
    }
    setState(() => _isUpdatingProfile = true);
    final err = await authVm.updateProfile(
      displayName: name,
      email: (user?.isOAuth ?? false)
          ? null
          : (_emailCtrl.text.trim().isEmpty ? null : _emailCtrl.text.trim()),
    );
    if (!mounted) return;
    setState(() => _isUpdatingProfile = false);
    context.showSnack(
      err ?? 'Cập nhật thông tin tài khoản thành công!',
      isError: err != null,
    );
  }

  Future<void> _handleSendCode() async {
    final authVm = context.read<AuthViewModel>();
    final user = authVm.currentUser;
    if (user?.isOAuth ?? false) {
      context.showSnack('Tài khoản liên kết không hỗ trợ gửi mã xác thực');
      return;
    }
    final email = _emailCtrl.text.trim();
    if (email.isEmpty) {
      context.showSnack(
        'Vui lòng cung cấp email trước khi xác thực',
        isError: true,
      );
      return;
    }
    setState(() => _isSendingCode = true);
    final err = await authVm.sendEmailVerification(email: email);
    if (!mounted) return;
    setState(() => _isSendingCode = false);
    if (err != null) {
      context.showSnack(err, isError: true);
      return;
    }
    setState(() => _codeSent = true);
    _startCountdown();
    context.showSnack(
      'Mã xác thực đã được gửi! Vui lòng kiểm tra email của bạn.',
    );
  }

  Future<void> _handleVerifyCode() async {
    final code = _otpCtrl.text.trim();
    if (code.isEmpty) {
      context.showSnack('Vui lòng nhập mã xác thực OTP', isError: true);
      return;
    }
    setState(() => _isVerifyingCode = true);
    final err = await context.read<AuthViewModel>().verifyEmail(code);
    if (!mounted) return;
    setState(() => _isVerifyingCode = false);
    if (err != null) {
      context.showSnack(err, isError: true);
      return;
    }
    setState(() {
      _codeSent = false;
      _otpCtrl.clear();
    });
    context.showSnack('Xác thực email thành công!');
  }

  void _startTwoFactorCountdown() {
    _twoFactorTimer?.cancel();
    setState(() => _twoFactorCountdown = 60);
    _twoFactorTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_twoFactorCountdown <= 1) {
        timer.cancel();
        setState(() => _twoFactorCountdown = 0);
      } else {
        setState(() => _twoFactorCountdown -= 1);
      }
    });
  }

  Future<void> _handleSendTwoFactorCode() async {
    final authVm = context.read<AuthViewModel>();
    final user = authVm.currentUser;
    if (user?.isOAuth ?? false) {
      context.showSnack(
        'Chỉ tài khoản đăng nhập hệ thống mới hỗ trợ xác thực 2 yếu tố qua email',
      );
      return;
    }

    final isDisabling = user?.twoFactorEnabled ?? false;
    if (!isDisabling && !(user?.emailVerified ?? false)) {
      context.showSnack(
        'Vui lòng xác thực email trước khi bật xác thực 2 yếu tố',
        isError: true,
      );
      return;
    }

    setState(() => _isSendingTwoFactorCode = true);
    final err = isDisabling
        ? await authVm.sendDisableTwoFactorCode()
        : await authVm.sendEnableTwoFactorCode();
    if (!mounted) return;
    setState(() => _isSendingTwoFactorCode = false);
    if (err != null) {
      context.showSnack(err, isError: true);
      return;
    }
    setState(() => _twoFactorCodeSent = true);
    _startTwoFactorCountdown();
    context.showSnack(
      isDisabling
          ? 'Mã xác nhận tắt 2FA đã được gửi tới email của bạn!'
          : 'Mã xác nhận bật 2FA đã được gửi tới email của bạn!',
    );
  }

  Future<void> _handleConfirmTwoFactor() async {
    final authVm = context.read<AuthViewModel>();
    final isDisabling = authVm.currentUser?.twoFactorEnabled ?? false;
    final code = _twoFactorOtpCtrl.text.trim();
    if (code.isEmpty) {
      context.showSnack(
        isDisabling
            ? 'Vui lòng nhập mã xác nhận tắt 2FA'
            : 'Vui lòng nhập mã xác nhận bật 2FA',
        isError: true,
      );
      return;
    }
    setState(() => _isConfirmingTwoFactor = true);
    final err = isDisabling
        ? await authVm.confirmDisableTwoFactor(code)
        : await authVm.confirmEnableTwoFactor(code);
    if (!mounted) return;
    setState(() => _isConfirmingTwoFactor = false);
    if (err != null) {
      context.showSnack(err, isError: true);
      return;
    }
    _twoFactorTimer?.cancel();
    setState(() {
      _twoFactorCodeSent = false;
      _twoFactorCountdown = 0;
      _twoFactorOtpCtrl.clear();
    });
    context.showSnack(
      isDisabling
          ? 'Đã tắt xác thực 2 yếu tố.'
          : 'Đã bật xác thực 2 yếu tố qua email!',
    );
  }

  Future<void> _handleChangePassword() async {
    setState(() => _pwdError = null);
    final oldPwd = _oldPwdCtrl.text;
    final newPwd = _newPwdCtrl.text;
    final confirmPwd = _confirmPwdCtrl.text;
    if (newPwd.length < 6) {
      setState(() => _pwdError = 'Mật khẩu mới phải có tối thiểu 6 ký tự');
      return;
    }
    if (newPwd != confirmPwd) {
      setState(
        () => _pwdError = 'Mật khẩu xác nhận không khớp với mật khẩu mới',
      );
      return;
    }
    setState(() => _isChangingPwd = true);
    final err = await context.read<AuthViewModel>().changePassword(
          oldPassword: oldPwd,
          newPassword: newPwd,
        );
    if (!mounted) return;
    setState(() => _isChangingPwd = false);
    if (err != null) {
      setState(() => _pwdError = err);
      return;
    }
    _oldPwdCtrl.clear();
    _newPwdCtrl.clear();
    _confirmPwdCtrl.clear();
    context.showSnack('Đổi mật khẩu thành công!');
  }

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final authVm = context.watch<AuthViewModel>();
    final user = authVm.currentUser;
    _usernameCtrl.text = user?.username ?? '';
    _syncFieldsIfNeeded(user?.displayName ?? user?.fullName, user?.email);

    final isOAuth = user?.isOAuth ?? false;
    final pad = LgSpacing.pagePad(context);
    final displayName = user?.effectiveName ?? 'Người dùng';
    final providerLabel = switch (user?.provider?.toUpperCase()) {
      'GOOGLE' => 'Google OAuth',
      'MEZON' => 'Mezon OAuth',
      _ => 'Tài khoản hệ thống',
    };

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: 960 + pad * 2),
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
                    Text('Hồ sơ cá nhân', style: LgText.largeTitle(lg)),
                    const SizedBox(height: 2),
                    Text(
                      'Xem và cập nhật thông tin định danh, xác thực email và bảo mật tài khoản',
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

            // User overview card
            LgCard(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 60,
                    height: 60,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: lg.surface3,
                      borderRadius: LgRadius.panelAll,
                      border: Border.all(color: lg.hairline),
                    ),
                    child: Text(
                      user?.initials ?? 'U',
                      style: LgText.title1(lg),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(displayName, style: LgText.title2(lg)),
                            LgBadge(
                              label: '@${user?.username ?? '-'}',
                              tone: LgTone.info,
                              dot: false,
                              tabular: true,
                            ),
                            if (user?.role != null && user!.role.isNotEmpty)
                              LgBadge(
                                label: user.role,
                                tone: user.isManager
                                    ? LgTone.info
                                    : LgTone.neutral,
                              ),
                            LgBadge(label: providerLabel, dot: false),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 14,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.mail_outline_rounded,
                                    size: 15, color: lg.ink3),
                                const SizedBox(width: 6),
                                Text(
                                  (user?.email != null &&
                                          user!.email!.isNotEmpty)
                                      ? user.email!
                                      : 'Chưa thiết lập email',
                                  style: LgText.callout(lg),
                                ),
                              ],
                            ),
                            if (user?.email != null && user!.email!.isNotEmpty)
                              LgBadge(
                                label: user.emailVerified
                                    ? 'Đã xác thực'
                                    : 'Chưa xác thực',
                                tone: user.emailVerified
                                    ? LgTone.success
                                    : LgTone.danger,
                              ),
                            if (user?.twoFactorEnabled ?? false)
                              const LgBadge(
                                label: '2FA',
                                tone: LgTone.success,
                              ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.calendar_today_outlined,
                                    size: 14, color: lg.ink3),
                                const SizedBox(width: 6),
                                Text(
                                  'Tham gia: ${user?.joinedAt != null ? user!.joinedAt!.toDdMmYyyy() : 'Không xác định'}',
                                  style: LgText.callout(lg),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Basic info + Email verification (2 columns on wide)
            LayoutBuilder(
              builder: (context, constraints) {
                final isWide = constraints.maxWidth >= 780;
                final basicCard = LgCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const LgCardHeader(
                        title: 'Thông tin cơ bản',
                        caption: 'Thay đổi tên hiển thị và địa chỉ email',
                      ),
                      CustomTextField(
                        controller: _usernameCtrl,
                        label: 'Tên đăng nhập (Username)',
                        prefixIcon: Icons.person_outline_rounded,
                        enabled: false,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tên đăng nhập là định danh cố định không thể thay đổi',
                        style: LgText.caption(lg),
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: _displayNameCtrl,
                        label: 'Tên hiển thị *',
                        hint: 'Nhập tên hiển thị…',
                        prefixIcon: Icons.badge_outlined,
                      ),
                      const SizedBox(height: 12),
                      CustomTextField(
                        controller: _emailCtrl,
                        label: 'Địa chỉ Email',
                        hint: 'user@example.com',
                        prefixIcon: Icons.mail_outline_rounded,
                        keyboardType: TextInputType.emailAddress,
                        enabled: !isOAuth,
                      ),
                      if (isOAuth) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Tài khoản qua ${user?.provider} không thể thay đổi email.',
                          style: LgText.caption(lg),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Align(
                        alignment: Alignment.centerRight,
                        child: LgButton(
                          label: _isUpdatingProfile
                              ? 'Đang lưu…'
                              : 'Lưu thay đổi',
                          loading: _isUpdatingProfile,
                          onPressed: _handleUpdateProfile,
                        ),
                      ),
                    ],
                  ),
                );

                final verifyCard = LgCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const LgCardHeader(
                        title: 'Xác thực Email',
                        caption:
                            'Xác nhận quyền sở hữu email để nhận thông báo và bảo mật',
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: lg.canvasSubtle,
                          borderRadius: LgRadius.controlAll,
                          border: Border.all(color: lg.hairline),
                        ),
                        child: Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Row(
                                children: [
                                  Text(
                                    'Email cần xác thực',
                                    style: LgText.callout(lg),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      (user?.email != null &&
                                              user!.email!.isNotEmpty)
                                          ? user.email!
                                          : 'Chưa có email',
                                      textAlign: TextAlign.right,
                                      overflow: TextOverflow.ellipsis,
                                      style: LgText.callout(
                                        lg,
                                        color: lg.ink,
                                        weight: FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Divider(height: 1, color: lg.hairline),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('Trạng thái', style: LgText.callout(lg)),
                                  LgBadge(
                                    label: (user?.emailVerified ?? false)
                                        ? 'Đã xác thực'
                                        : 'Chưa xác thực',
                                    tone: (user?.emailVerified ?? false)
                                        ? LgTone.success
                                        : LgTone.danger,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      if (user?.emailVerified ?? false)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: lg.success.withValues(alpha: 0.1),
                            borderRadius: LgRadius.controlAll,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.check_circle_outline_rounded,
                                      size: 18, color: lg.successText),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Email của bạn đã được xác thực an toàn',
                                      style: LgText.headline(lg).copyWith(
                                        color: lg.successText,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isOAuth
                                    ? 'Địa chỉ email được liên kết và đồng bộ trực tiếp từ tài khoản ${user?.provider}.'
                                    : 'Nếu bạn thay đổi địa chỉ email ở mục bên cạnh, hệ thống sẽ chuyển sang trạng thái chờ xác thực lại.',
                                style: LgText.callout(lg),
                              ),
                            ],
                          ),
                        )
                      else if (isOAuth)
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: lg.canvasSubtle,
                            borderRadius: LgRadius.controlAll,
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Tài khoản liên kết ${user?.provider}',
                                style: LgText.headline(lg),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Email được quản lý bởi ${user?.provider} và không cần xác thực thủ công.',
                                style: LgText.callout(lg),
                              ),
                            ],
                          ),
                        )
                      else ...[
                        LgButton(
                          label: _isSendingCode
                              ? 'Đang gửi mã…'
                              : _countdown > 0
                                  ? 'Gửi lại sau (${_countdown}s)'
                                  : 'Gửi mã xác thực qua Email',
                          icon: Icons.send_outlined,
                          variant: LgButtonVariant.secondary,
                          fullWidth: true,
                          loading: _isSendingCode,
                          onPressed: (_isSendingCode ||
                                  _countdown > 0 ||
                                  user?.email == null ||
                                  user!.email!.isEmpty)
                              ? null
                              : _handleSendCode,
                        ),
                        if (_codeSent) ...[
                          const SizedBox(height: 14),
                          Divider(height: 1, color: lg.hairline),
                          const SizedBox(height: 14),
                          CustomTextField(
                            controller: _otpCtrl,
                            label: 'Mã OTP 6 chữ số',
                            hint: 'VD: 123456…',
                            prefixIcon: Icons.pin_outlined,
                            keyboardType: TextInputType.number,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Mã xác thực có hiệu lực trong vòng 15 phút.',
                            style: LgText.caption(lg),
                          ),
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: LgButton(
                              label: _isVerifyingCode
                                  ? 'Đang xác nhận…'
                                  : 'Xác nhận mã',
                              loading: _isVerifyingCode,
                              onPressed: _handleVerifyCode,
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                );

                if (isWide) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: basicCard),
                      const SizedBox(width: 16),
                      Expanded(child: verifyCard),
                    ],
                  );
                }
                return Column(
                  children: [
                    basicCard,
                    const SizedBox(height: 16),
                    verifyCard,
                  ],
                );
              },
            ),
            const SizedBox(height: 16),

            // Two-factor authentication card
            LgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const LgCardHeader(
                    title: 'Xác thực 2 yếu tố (2FA)',
                    caption:
                        'Yêu cầu mã OTP gửi qua email mỗi khi đăng nhập',
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: lg.canvasSubtle,
                      borderRadius: LgRadius.controlAll,
                      border: Border.all(color: lg.hairline),
                    ),
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Trạng thái bảo vệ 2FA',
                                style: LgText.callout(lg),
                              ),
                              LgBadge(
                                label: (user?.twoFactorEnabled ?? false)
                                    ? 'Đang bật'
                                    : 'Đang tắt',
                                tone: (user?.twoFactorEnabled ?? false)
                                    ? LgTone.success
                                    : LgTone.neutral,
                              ),
                            ],
                          ),
                        ),
                        Divider(height: 1, color: lg.hairline),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          child: Row(
                            children: [
                              Text(
                                'Email nhận mã OTP',
                                style: LgText.callout(lg),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  (user?.email != null &&
                                          user!.email!.isNotEmpty)
                                      ? user.email!
                                      : 'Chưa thiết lập',
                                  textAlign: TextAlign.right,
                                  overflow: TextOverflow.ellipsis,
                                  style: LgText.callout(
                                    lg,
                                    color: lg.ink,
                                    weight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (isOAuth)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: lg.canvasSubtle,
                        borderRadius: LgRadius.controlAll,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline_rounded,
                              size: 18, color: lg.accentStrong),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Chức năng xác thực 2 yếu tố qua email chỉ áp dụng cho tài khoản đăng nhập hệ thống (INTERNAL).',
                              style: LgText.callout(lg),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 560),
                              child: Text(
                                (user?.twoFactorEnabled ?? false)
                                    ? 'Mỗi lần đăng nhập, hệ thống sẽ gửi mã OTP 6 chữ số tới email đã xác thực. Để tắt 2FA, vui lòng xác nhận bằng mã gửi qua email.'
                                    : (user?.emailVerified ?? false)
                                        ? 'Để bật 2FA, vui lòng nhận và nhập mã xác nhận 6 chữ số được gửi tới email đã xác thực của bạn.'
                                        : 'Vui lòng xác thực địa chỉ email ở mục phía trên trước khi bật xác thực 2 yếu tố.',
                                style: LgText.callout(lg),
                              ),
                            ),
                            LgButton(
                              label: _isSendingTwoFactorCode
                                  ? 'Đang gửi mã…'
                                  : _twoFactorCountdown > 0
                                      ? 'Gửi lại sau (${_twoFactorCountdown}s)'
                                      : (user?.twoFactorEnabled ?? false)
                                          ? 'Gửi mã xác nhận tắt 2FA'
                                          : 'Gửi mã xác nhận bật 2FA',
                              icon: Icons.send_outlined,
                              variant: (user?.twoFactorEnabled ?? false)
                                  ? LgButtonVariant.secondary
                                  : LgButtonVariant.primary,
                              loading: _isSendingTwoFactorCode,
                              onPressed: (_isSendingTwoFactorCode ||
                                      _twoFactorCountdown > 0 ||
                                      (!(user?.twoFactorEnabled ?? false) &&
                                          !(user?.emailVerified ?? false)))
                                  ? null
                                  : _handleSendTwoFactorCode,
                            ),
                          ],
                        ),
                        if (_twoFactorCodeSent) ...[
                          const SizedBox(height: 14),
                          Divider(height: 1, color: lg.hairline),
                          const SizedBox(height: 14),
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 420),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                CustomTextField(
                                  controller: _twoFactorOtpCtrl,
                                  label: 'Mã xác nhận 6 chữ số',
                                  hint: 'VD: 123456…',
                                  prefixIcon: Icons.key_outlined,
                                  keyboardType: TextInputType.number,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  (user?.twoFactorEnabled ?? false)
                                      ? 'Mã xác nhận tắt 2FA có hiệu lực trong vòng 5 phút.'
                                      : 'Mã xác nhận bật 2FA có hiệu lực trong vòng 5 phút.',
                                  style: LgText.caption(lg),
                                ),
                                const SizedBox(height: 10),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: LgButton(
                                    label: _isConfirmingTwoFactor
                                        ? 'Đang xác nhận…'
                                        : (user?.twoFactorEnabled ?? false)
                                            ? 'Xác nhận tắt 2FA'
                                            : 'Xác nhận bật 2FA',
                                    icon: Icons.verified_user_outlined,
                                    variant: (user?.twoFactorEnabled ?? false)
                                        ? LgButtonVariant.secondary
                                        : LgButtonVariant.primary,
                                    loading: _isConfirmingTwoFactor,
                                    onPressed: _isConfirmingTwoFactor
                                        ? null
                                        : _handleConfirmTwoFactor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Active sessions card
            LgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      const LgCardHeader(
                        title: 'Quản lý phiên đăng nhập',
                        caption:
                            'Theo dõi các thiết bị đang đăng nhập và thu hồi phiên khi cần',
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          LgButton(
                            label: 'Làm mới',
                            icon: Icons.refresh_rounded,
                            variant: LgButtonVariant.secondary,
                            loading: _isLoadingSessions,
                            onPressed:
                                (_isLoadingSessions || _isRevokingOthers)
                                    ? null
                                    : _loadSessions,
                          ),
                          LgButton(
                            label: 'Đăng xuất thiết bị khác',
                            icon: Icons.logout_rounded,
                            variant: LgButtonVariant.secondary,
                            loading: _isRevokingOthers,
                            onPressed: (_isRevokingOthers ||
                                    _isLoadingSessions ||
                                    _sessions.every((s) => s.isCurrent))
                                ? null
                                : _handleRevokeOtherSessions,
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (_sessionsError != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: lg.danger.withValues(alpha: 0.12),
                        borderRadius: LgRadius.controlAll,
                      ),
                      child: Text(
                        _sessionsError!,
                        style: LgText.callout(
                          lg,
                          color: lg.dangerText,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  if (_isLoadingSessions && _sessions.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: lg.canvasSubtle,
                        borderRadius: LgRadius.controlAll,
                        border: Border.all(color: lg.hairline),
                      ),
                      child: Text(
                        'Đang tải danh sách phiên đăng nhập…',
                        textAlign: TextAlign.center,
                        style: LgText.callout(lg),
                      ),
                    )
                  else if (_sessions.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: lg.canvasSubtle,
                        borderRadius: LgRadius.controlAll,
                        border: Border.all(color: lg.hairline),
                      ),
                      child: Text(
                        'Không tìm thấy phiên đăng nhập nào đang hoạt động.',
                        textAlign: TextAlign.center,
                        style: LgText.callout(lg),
                      ),
                    )
                  else
                    Container(
                      decoration: BoxDecoration(
                        color: lg.canvasSubtle,
                        borderRadius: LgRadius.controlAll,
                        border: Border.all(color: lg.hairline),
                      ),
                      child: Column(
                        children: [
                          for (var i = 0; i < _sessions.length; i++) ...[
                            if (i > 0) Divider(height: 1, color: lg.hairline),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: lg.canvas,
                                      borderRadius: LgRadius.controlAll,
                                      border: Border.all(color: lg.hairline),
                                    ),
                                    child: Icon(
                                      Icons.devices_outlined,
                                      size: 18,
                                      color: lg.ink2,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 4,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Text(
                                              _sessions[i].deviceName,
                                              style: LgText.headline(lg),
                                            ),
                                            if (_sessions[i].isCurrent)
                                              const LgBadge(
                                                label: 'Phiên hiện tại',
                                                tone: LgTone.success,
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Wrap(
                                          spacing: 12,
                                          runSpacing: 2,
                                          children: [
                                            Text(
                                              'IP: ${_sessions[i].ipAddress}',
                                              style: LgText.caption(lg),
                                            ),
                                            Text(
                                              'Đăng nhập: ${_formatSessionTime(_sessions[i].createdAt)}',
                                              style: LgText.caption(lg),
                                            ),
                                            Text(
                                              'Hoạt động: ${_formatSessionTime(_sessions[i].lastActiveAt)}',
                                              style: LgText.caption(lg),
                                            ),
                                            Text(
                                              'Hết hạn: ${_formatSessionTime(_sessions[i].expiresAt)}',
                                              style: LgText.caption(lg),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (!_sessions[i].isCurrent) ...[
                                    const SizedBox(width: 12),
                                    LgButton(
                                      label: 'Đăng xuất',
                                      icon: Icons.logout_rounded,
                                      variant: LgButtonVariant.secondary,
                                      loading: _revokingSessionId ==
                                          _sessions[i].sessionId,
                                      onPressed: (_revokingSessionId != null ||
                                              _isRevokingOthers)
                                          ? null
                                          : () => _handleRevokeSession(
                                                _sessions[i].sessionId,
                                              ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Password & Security card
            LgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const LgCardHeader(
                    title: 'Bảo mật & Mật khẩu',
                    caption: 'Thay đổi mật khẩu đăng nhập tài khoản',
                  ),
                  if (isOAuth)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: lg.canvasSubtle,
                        borderRadius: LgRadius.controlAll,
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline_rounded,
                              size: 18, color: lg.accentStrong),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Tài khoản liên kết bên ngoài (${user?.provider})',
                                  style: LgText.headline(lg),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Tài khoản này được xác thực trực tiếp qua dịch vụ ${user?.provider}. Bạn không cần thiết lập mật khẩu riêng cho hệ thống PharmacySOA.',
                                  style: LgText.callout(lg),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_pwdError != null) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: lg.danger.withValues(alpha: 0.12),
                                borderRadius: LgRadius.controlAll,
                              ),
                              child: Text(
                                _pwdError!,
                                style: LgText.callout(
                                  lg,
                                  color: lg.dangerText,
                                  weight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          CustomTextField(
                            controller: _oldPwdCtrl,
                            label: 'Mật khẩu hiện tại *',
                            hint: 'Nhập mật khẩu cũ…',
                            prefixIcon: Icons.lock_outline_rounded,
                            obscureText: !_showOldPwd,
                            suffixIcon: IconButton(
                              icon: Icon(
                                _showOldPwd
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 18,
                                color: lg.ink3,
                              ),
                              onPressed: () =>
                                  setState(() => _showOldPwd = !_showOldPwd),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: CustomTextField(
                                  controller: _newPwdCtrl,
                                  label: 'Mật khẩu mới *',
                                  hint: 'Ít nhất 6 ký tự…',
                                  prefixIcon: Icons.lock_reset_rounded,
                                  obscureText: !_showNewPwd,
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _showNewPwd
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      size: 18,
                                      color: lg.ink3,
                                    ),
                                    onPressed: () => setState(
                                      () => _showNewPwd = !_showNewPwd,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: CustomTextField(
                                  controller: _confirmPwdCtrl,
                                  label: 'Xác nhận mật khẩu mới *',
                                  hint: 'Nhập lại mật khẩu…',
                                  prefixIcon: Icons.lock_reset_rounded,
                                  obscureText: !_showConfirmPwd,
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _showConfirmPwd
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      size: 18,
                                      color: lg.ink3,
                                    ),
                                    onPressed: () => setState(
                                      () => _showConfirmPwd = !_showConfirmPwd,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: LgButton(
                              label: _isChangingPwd
                                  ? 'Đang cập nhật…'
                                  : 'Đổi mật khẩu',
                              variant: LgButtonVariant.primary,
                              loading: _isChangingPwd,
                              onPressed: _handleChangePassword,
                            ),
                          ),
                        ],
                      ),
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
