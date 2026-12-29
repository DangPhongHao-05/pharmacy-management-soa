import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/lg_tokens.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../models/customer_model.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/extensions/format_extensions.dart';
import '../../../shared/widgets/lg/lg_widgets.dart';
import '../viewmodels/customers_viewmodel.dart';

Future<void> showZaloOtpModal(
  BuildContext context,
  CustomerLoyaltyModel customer, {
  VoidCallback? onAlreadyLinked,
}) async {
  final vm = context.read<CustomersViewModel>();
  await showLgModal(
    context: context,
    title: 'Mã OTP liên kết Zalo',
    subtitle:
        '${(customer.fullName != null && customer.fullName!.isNotEmpty) ? customer.fullName! : customer.phone} · SĐT: ${customer.phone}',
    icon: Icons.chat_bubble_outline_rounded,
    maxWidth: 420,
    builder: (ctx) => _ZaloOtpModalBody(
      vm: vm,
      customer: customer,
      parentContext: context,
      onAlreadyLinked: () {
        Navigator.of(ctx).pop();
        onAlreadyLinked?.call();
      },
    ),
  );
}

class _ZaloOtpModalBody extends StatefulWidget {
  final CustomersViewModel vm;
  final CustomerLoyaltyModel customer;
  final BuildContext parentContext;
  final VoidCallback onAlreadyLinked;

  const _ZaloOtpModalBody({
    required this.vm,
    required this.customer,
    required this.parentContext,
    required this.onAlreadyLinked,
  });

  @override
  State<_ZaloOtpModalBody> createState() => _ZaloOtpModalBodyState();
}

class _ZaloOtpModalBodyState extends State<_ZaloOtpModalBody> {
  ZaloLinkOtpModel? _otp;
  bool _loading = true;
  bool _issuing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await widget.vm.getZaloOtp(widget.customer.id);
      if (!mounted) return;
      if (res.zaloLinked) {
        if (widget.parentContext.mounted) {
          widget.parentContext.showSnack(
            'SĐT ${widget.customer.phone} đã liên kết Zalo',
          );
        }
        widget.onAlreadyLinked();
        return;
      }
      setState(() {
        _otp = res.otp;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Không tải được mã OTP Zalo: $e';
        _loading = false;
      });
    }
  }

  Future<void> _issueOtp() async {
    setState(() => _issuing = true);
    try {
      final res = await widget.vm.issueZaloOtp(widget.customer.id);
      if (!mounted) return;
      setState(() => _otp = res.otp);
      if (widget.parentContext.mounted) {
        widget.parentContext.showSnack('Đã tạo mã OTP 6 số mới');
      }
    } catch (e) {
      if (widget.parentContext.mounted) {
        widget.parentContext.showSnack('Không thể cấp mã OTP: $e', isError: true);
      }
    } finally {
      if (mounted) setState(() => _issuing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final otp = _otp;
    final remaining = otp == null
        ? 0
        : (otp.maxAttempts - otp.attempts).clamp(0, otp.maxAttempts);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_loading)
          const SizedBox(height: 120, child: LoadingWidget())
        else if (_error != null)
          Text(_error!, style: LgText.callout(lg, color: lg.dangerText))
        else if (otp != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
            decoration: BoxDecoration(
              color: lg.surface2,
              borderRadius: LgRadius.cardAll,
              border: Border.all(color: lg.hairline),
            ),
            child: Column(
              children: [
                Text(
                  'Cung cấp mã này cho khách nhập trên Zalo Bot',
                  textAlign: TextAlign.center,
                  style: LgText.caption(lg, color: lg.ink2),
                ),
                const SizedBox(height: 10),
                Text(
                  otp.otpCode,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 8,
                    fontFamily: 'monospace',
                    color: lg.accentStrong,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              if (otp.hasPendingZaloRequest)
                const LgBadge(
                  label: 'Khách đã gửi yêu cầu từ Zalo',
                  tone: LgTone.success,
                ),
              LgBadge(
                label: 'Hết hạn: ${otp.expiresAt.toDateTimeShort()}',
                tone: LgTone.warning,
                tabular: true,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Nhập sai còn $remaining/${otp.maxAttempts} lần thử.',
            textAlign: TextAlign.center,
            style: LgText.caption(lg, color: lg.ink2),
          ),
        ] else ...[
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              children: [
                Text(
                  'Chưa có mã OTP nào đang hiệu lực cho số điện thoại này.',
                  textAlign: TextAlign.center,
                  style: LgText.callout(lg),
                ),
                const SizedBox(height: 6),
                Text(
                  'Nhấn "Cấp mã OTP 6 số" để tạo mã cho khách xác thực trên Zalo Bot.',
                  textAlign: TextAlign.center,
                  style: LgText.callout(lg),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            LgButton(
              label: 'Đóng',
              variant: LgButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(),
            ),
            const SizedBox(width: 8),
            LgButton(
              label: otp != null ? 'Tạo mã mới' : 'Cấp mã OTP 6 số',
              loading: _issuing,
              onPressed: _loading ? null : _issueOtp,
            ),
          ],
        ),
      ],
    );
  }
}
