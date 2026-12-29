import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/lg_tokens.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../models/customer_model.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/extensions/format_extensions.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/lg/lg_widgets.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../viewmodels/customers_viewmodel.dart';
import '../widgets/zalo_otp_modal.dart';

class CustomersView extends StatefulWidget {
  final bool standalone;

  const CustomersView({super.key, this.standalone = false});

  @override
  State<CustomersView> createState() => _CustomersViewState();
}

class _CustomersViewState extends State<CustomersView> {
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<CustomersViewModel>().loadCustomers();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _onSearchChanged(String val) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 200), () {
      if (!mounted) return;
      context.read<CustomersViewModel>().loadCustomers(page: 0, search: val);
    });
  }

  (String label, LgTone tone) _txMeta(String type) {
    if (type == 'EARN') return ('Cộng điểm', LgTone.success);
    if (type == 'REDEEM') return ('Đổi điểm', LgTone.warning);
    return ('Điều chỉnh', LgTone.info);
  }

  Future<void> _showCreateModal(BuildContext context) async {
    final vm = context.read<CustomersViewModel>();
    final phoneCtrl = TextEditingController();
    final nameCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showLgModal(
      context: context,
      title: 'Thêm khách hàng tích điểm',
      subtitle: 'Nhập số điện thoại để tạo hoặc cập nhật hồ sơ hội viên.',
      icon: Icons.badge_outlined,
      maxWidth: 440,
      builder: (ctx) => Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomTextField(
              controller: phoneCtrl,
              label: 'Số điện thoại *',
              hint: 'vd: 0901234567',
              keyboardType: TextInputType.phone,
              validator: Validators.requiredField,
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: nameCtrl,
              label: 'Họ và tên (tuỳ chọn)',
              hint: 'vd: Nguyễn Văn A',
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
          label: 'Lưu khách hàng',
          onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            try {
              final created = await vm.createCustomer(
                phone: phoneCtrl.text.trim(),
                fullName: nameCtrl.text.trim().isEmpty
                    ? null
                    : nameCtrl.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                context.showSnack(
                  'Đã lưu khách hàng ${created.fullName?.isNotEmpty == true ? created.fullName : created.phone}',
                );
              }
            } catch (e) {
              if (context.mounted) {
                context.showSnack('Không thể tạo khách hàng: $e', isError: true);
              }
            }
          },
        ),
      ],
    );
  }

  Future<void> _showRedeemModal(
    BuildContext context,
    CustomerLoyaltyModel customer, {
    ValueChanged<CustomerLoyaltyModel>? onUpdated,
  }) async {
    final vm = context.read<CustomersViewModel>();
    final ptsCtrl = TextEditingController(text: '1');
    final saleIdCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showLgModal(
      context: context,
      title: 'Đổi điểm thưởng',
      subtitle:
          '${customer.fullName?.isNotEmpty == true ? customer.fullName : customer.phone} · Hiện có ${customer.totalPoints} điểm',
      icon: Icons.redeem_rounded,
      maxWidth: 440,
      builder: (ctx) => Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomTextField(
              controller: ptsCtrl,
              label: 'Số điểm cần đổi *',
              keyboardType: TextInputType.number,
              validator: (v) {
                final n = int.tryParse(v?.trim() ?? '');
                if (n == null || n <= 0) return 'Số điểm phải là số nguyên dương';
                if (n > customer.totalPoints) {
                  return 'Không vượt quá ${customer.totalPoints} điểm hiện có';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: saleIdCtrl,
              label: 'Mã đơn áp dụng (tuỳ chọn)',
              hint: 'vd: 101',
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: noteCtrl,
              label: 'Ghi chú (tuỳ chọn)',
              hint: 'vd: Đổi voucher giảm giá',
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
          label: 'Xác nhận đổi điểm',
          onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            final pts = int.parse(ptsCtrl.text.trim());
            try {
              final updated = await vm.redeemPoints(
                customerId: customer.id,
                points: pts,
                saleId: saleIdCtrl.text.trim(),
                note: noteCtrl.text.trim(),
              );
              onUpdated?.call(updated);
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                context.showSnack(
                  'Đã đổi $pts điểm (còn ${updated.totalPoints} điểm)',
                );
              }
            } catch (e) {
              if (context.mounted) {
                context.showSnack('Đổi điểm thất bại: $e', isError: true);
              }
            }
          },
        ),
      ],
    );
  }

  Future<void> _showAdjustModal(
    BuildContext context,
    CustomerLoyaltyModel customer, {
    ValueChanged<CustomerLoyaltyModel>? onUpdated,
  }) async {
    final vm = context.read<CustomersViewModel>();
    final deltaCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showLgModal(
      context: context,
      title: 'Điều chỉnh điểm thủ công',
      subtitle:
          '${customer.fullName?.isNotEmpty == true ? customer.fullName : customer.phone} · Hiện có ${customer.totalPoints} điểm',
      icon: Icons.edit_outlined,
      maxWidth: 440,
      builder: (ctx) => Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CustomTextField(
              controller: deltaCtrl,
              label: 'Số điểm điều chỉnh (+ cộng / - trừ) *',
              hint: 'vd: 10 hoặc -5',
              keyboardType:
                  const TextInputType.numberWithOptions(signed: true),
              validator: (v) {
                final n = int.tryParse(v?.trim() ?? '');
                if (n == null || n == 0) {
                  return 'Nhập số nguyên khác 0';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: noteCtrl,
              label: 'Lý do điều chỉnh *',
              hint: 'vd: Cộng bù điểm đơn hàng thiếu SĐT',
              maxLines: 2,
              validator: Validators.requiredField,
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
          label: 'Lưu điều chỉnh',
          onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            final delta = int.parse(deltaCtrl.text.trim());
            try {
              final updated = await vm.adjustPoints(
                customerId: customer.id,
                pointsChange: delta,
                note: noteCtrl.text.trim(),
              );
              onUpdated?.call(updated);
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                final sign = delta > 0 ? '+$delta' : '$delta';
                context.showSnack(
                  'Đã điều chỉnh $sign điểm (tổng ${updated.totalPoints} điểm)',
                );
              }
            } catch (e) {
              if (context.mounted) {
                context.showSnack('Điều chỉnh điểm thất bại: $e', isError: true);
              }
            }
          },
        ),
      ],
    );
  }

  Future<void> _showDetailModal(
    BuildContext context,
    CustomerLoyaltyModel initialCustomer,
    bool isManager,
  ) async {
    final vm = context.read<CustomersViewModel>();
    final lg = LgColors.of(context);
    CustomerLoyaltyModel customer = initialCustomer;
    int txPage = 0;

    await showLgModal(
      context: context,
      title: customer.fullName?.isNotEmpty == true
          ? customer.fullName!
          : customer.phone,
      subtitle: 'SĐT: ${customer.phone}',
      icon: Icons.badge_outlined,
      maxWidth: 560,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => FutureBuilder<PointTransactionsPageResult>(
          key: ValueKey('${customer.id}-$txPage-${customer.totalPoints}'),
          future: vm.loadCustomerPoints(customer.id, page: txPage),
          builder: (ctx, snap) {
            final data = snap.data;
            final items = data?.items ?? const [];
            final totalTx = data?.total ?? 0;
            final totalTxPages = totalTx == 0
                ? 1
                : ((totalTx + CustomersViewModel.txPageSize - 1) ~/
                    CustomersViewModel.txPageSize);
            final displayPts = data?.totalPoints ?? customer.totalPoints;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: lg.surface2,
                    borderRadius: LgRadius.cardAll,
                    border: Border.all(color: lg.hairline),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Tổng điểm hiện tại', style: LgText.caption(lg)),
                          const SizedBox(height: 2),
                          Text(
                            '$displayPts điểm',
                            style: LgText.title1(lg).copyWith(
                              color: lg.accentStrong,
                            ),
                          ),
                        ],
                      ),
                      LgBadge(
                        label: customer.zaloLinked
                            ? 'Đã liên kết Zalo'
                            : 'Chưa liên kết Zalo',
                        tone: customer.zaloLinked
                            ? LgTone.success
                            : LgTone.neutral,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Lịch sử giao dịch điểm ($totalTx)',
                  style: LgText.headline(lg),
                ),
                const SizedBox(height: 8),
                if (snap.connectionState == ConnectionState.waiting)
                  const SizedBox(height: 120, child: LoadingWidget())
                else if (snap.hasError)
                  Text(
                    'Không tải được lịch sử điểm: ${snap.error}',
                    style: LgText.callout(lg, color: lg.dangerText),
                  )
                else if (items.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: lg.canvasSubtle,
                      borderRadius: LgRadius.controlAll,
                      border: Border.all(color: lg.hairline),
                    ),
                    child: Text(
                      'Chưa có giao dịch điểm nào.',
                      textAlign: TextAlign.center,
                      style: LgText.callout(lg),
                    ),
                  )
                else ...[
                  Container(
                    decoration: BoxDecoration(
                      color: lg.canvasSubtle,
                      borderRadius: LgRadius.controlAll,
                      border: Border.all(color: lg.hairline),
                    ),
                    child: Column(
                      children: [
                        for (int i = 0; i < items.length; i++) ...[
                          Builder(
                            builder: (_) {
                              final tx = items[i];
                              final (label, tone) = _txMeta(tx.type);
                              final positive = tx.pointsChange > 0;
                              return Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Wrap(
                                            spacing: 6,
                                            runSpacing: 4,
                                            children: [
                                              LgBadge(label: label, tone: tone),
                                              if (tx.saleId != null &&
                                                  tx.saleId!.isNotEmpty)
                                                LgBadge(
                                                  label: 'Đơn #${tx.saleId}',
                                                  dot: false,
                                                  tabular: true,
                                                ),
                                            ],
                                          ),
                                          if (tx.note != null &&
                                              tx.note!.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              tx.note!,
                                              style: LgText.callout(
                                                lg,
                                                color: lg.ink,
                                              ),
                                            ),
                                          ],
                                          const SizedBox(height: 3),
                                          Text(
                                            '${tx.createdAt.toDateTimeShort()}${tx.orderAmount > 0 ? ' · Giá trị: ${tx.orderAmount.toVnd()}' : ''}',
                                            style: LgText.caption(lg),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      '${positive ? '+' : ''}${tx.pointsChange} điểm',
                                      style: LgText.tabular(
                                        lg,
                                        weight: FontWeight.w600,
                                        color: positive
                                            ? lg.successText
                                            : lg.dangerText,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                          if (i < items.length - 1)
                            Divider(height: 1, color: lg.hairline),
                        ],
                      ],
                    ),
                  ),
                  if (totalTxPages > 1) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'Trang ${txPage + 1}/$totalTxPages',
                          style: LgText.caption(lg),
                        ),
                        const SizedBox(width: 8),
                        LgButton(
                          label: 'Trước',
                          size: LgButtonSize.xs,
                          variant: LgButtonVariant.secondary,
                          onPressed:
                              txPage > 0 ? () => setLocal(() => txPage -= 1) : null,
                        ),
                        const SizedBox(width: 6),
                        LgButton(
                          label: 'Sau',
                          size: LgButtonSize.xs,
                          variant: LgButtonVariant.secondary,
                          onPressed: txPage + 1 < totalTxPages
                              ? () => setLocal(() => txPage += 1)
                              : null,
                        ),
                      ],
                    ),
                  ],
                ],
                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (!customer.zaloLinked)
                      LgButton(
                        label: 'OTP Zalo',
                        size: LgButtonSize.xs,
                        variant: LgButtonVariant.secondary,
                        onPressed: () => showZaloOtpModal(
                          context,
                          customer,
                          onAlreadyLinked: () {
                            vm.loadCustomers();
                            if (ctx.mounted) {
                              setLocal(
                                () => customer =
                                    customer.copyWith(zaloLinked: true),
                              );
                            }
                          },
                        ),
                      ),
                    if (isManager)
                      LgButton(
                        label: 'Điều chỉnh',
                        icon: Icons.edit_outlined,
                        size: LgButtonSize.xs,
                        variant: LgButtonVariant.secondary,
                        onPressed: () => _showAdjustModal(
                          context,
                          customer,
                          onUpdated: (u) {
                            if (ctx.mounted) setLocal(() => customer = u);
                          },
                        ),
                      ),
                    LgButton(
                      label: 'Đổi điểm',
                      size: LgButtonSize.xs,
                      onPressed: customer.totalPoints <= 0
                          ? null
                          : () => _showRedeemModal(
                                context,
                                customer,
                                onUpdated: (u) {
                                  if (ctx.mounted) setLocal(() => customer = u);
                                },
                              ),
                    ),
                    LgButton(
                      label: 'Đóng',
                      size: LgButtonSize.xs,
                      variant: LgButtonVariant.primary,
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final vm = context.watch<CustomersViewModel>();
    final isManager = context.watch<AuthViewModel>().isManager;
    final pad = LgSpacing.pagePad(context);

    final start = vm.total == 0 ? 0 : vm.page * CustomersViewModel.pageSize + 1;
    final end = (vm.page * CustomersViewModel.pageSize + vm.customers.length)
        .clamp(0, vm.total);

    final content = Padding(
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
              SizedBox(
                width: 300,
                child: CustomTextField(
                  controller: _searchCtrl,
                  label: 'Tìm khách hàng',
                  hint: 'Tìm theo số điện thoại hoặc họ tên…',
                  prefixIcon: Icons.search_rounded,
                  onChanged: _onSearchChanged,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LgButton(
                    label: 'Làm mới',
                    icon: Icons.refresh_rounded,
                    variant: LgButtonVariant.secondary,
                    onPressed: () => vm.loadCustomers(),
                  ),
                  const SizedBox(width: 8),
                  LgButton(
                    label: 'Thêm khách hàng',
                    icon: Icons.add_rounded,
                    onPressed: () => _showCreateModal(context),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: vm.isLoading && vm.customers.isEmpty
                ? const LoadingWidget(
                    message: 'Đang tải danh sách khách hàng…',
                  )
                : vm.errorMessage != null && vm.customers.isEmpty
                    ? EmptyStateWidget(
                        icon: Icons.cloud_off_rounded,
                        title: 'Không tải được khách hàng',
                        subtitle: vm.errorMessage,
                        action: LgButton(
                          label: 'Thử lại',
                          icon: Icons.refresh_rounded,
                          onPressed: () => vm.loadCustomers(),
                        ),
                      )
                    : LgCard(
                        padded: false,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: SingleChildScrollView(
                                child: LgDataTable<CustomerLoyaltyModel>(
                                  minWidth: 780,
                                  rows: vm.customers,
                                  emptyWidget: const Padding(
                                    padding: EdgeInsets.all(32),
                                    child: EmptyStateWidget(
                                      icon: Icons.badge_outlined,
                                      title: 'Chưa có khách hàng phù hợp',
                                      subtitle:
                                          'Thêm khách hàng mới hoặc nhập SĐT khi lập đơn tại quầy POS.',
                                    ),
                                  ),
                                  columns: [
                                    LgTableColumn(
                                      header: 'Khách hàng',
                                      flex: 2,
                                      cell: (_, c) => Text(
                                        (c.fullName != null &&
                                                c.fullName!.isNotEmpty)
                                            ? c.fullName!
                                            : 'Chưa cập nhật tên',
                                        style: LgText.callout(
                                          lg,
                                          color: (c.fullName != null &&
                                                  c.fullName!.isNotEmpty)
                                              ? lg.ink
                                              : lg.ink3,
                                          weight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                    LgTableColumn(
                                      header: 'Số điện thoại',
                                      width: 140,
                                      cell: (_, c) => Text(
                                        c.phone,
                                        style: LgText.tabular(lg),
                                      ),
                                    ),
                                    LgTableColumn(
                                      header: 'Zalo Bot',
                                      width: 135,
                                      cell: (_, c) => LgBadge(
                                        label: c.zaloLinked
                                            ? 'Đã liên kết'
                                            : 'Chưa liên kết',
                                        tone: c.zaloLinked
                                            ? LgTone.success
                                            : LgTone.neutral,
                                      ),
                                    ),
                                    LgTableColumn(
                                      header: 'Tổng điểm',
                                      width: 100,
                                      align: TextAlign.end,
                                      cell: (_, c) => Text(
                                        '${c.totalPoints}',
                                        style: LgText.tabular(
                                          lg,
                                          weight: FontWeight.w600,
                                          color: lg.accentStrong,
                                        ),
                                      ),
                                    ),
                                    LgTableColumn(
                                      header: 'Cập nhật',
                                      width: 140,
                                      cell: (_, c) => Text(
                                        c.updatedAt.toDateTimeShort(),
                                        style: LgText.callout(lg),
                                      ),
                                    ),
                                    LgTableColumn(
                                      header: 'Thao tác',
                                      width: 240,
                                      align: TextAlign.end,
                                      cell: (_, c) => Wrap(
                                        spacing: 4,
                                        alignment: WrapAlignment.end,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          IconButton(
                                            tooltip: 'Chi tiết & lịch sử điểm',
                                            icon: Icon(
                                              Icons.visibility_outlined,
                                              size: 17,
                                              color: lg.ink2,
                                            ),
                                            visualDensity: VisualDensity.compact,
                                            onPressed: () => _showDetailModal(
                                              context,
                                              c,
                                              isManager,
                                            ),
                                          ),
                                          if (!c.zaloLinked)
                                            LgButton(
                                              label: 'OTP Zalo',
                                              size: LgButtonSize.xs,
                                              variant:
                                                  LgButtonVariant.secondary,
                                              onPressed: () => showZaloOtpModal(
                                                context,
                                                c,
                                                onAlreadyLinked: () =>
                                                    vm.loadCustomers(),
                                              ),
                                            ),
                                          LgButton(
                                            label: 'Đổi điểm',
                                            size: LgButtonSize.xs,
                                            variant: LgButtonVariant.secondary,
                                            onPressed: c.totalPoints <= 0
                                                ? null
                                                : () => _showRedeemModal(
                                                      context,
                                                      c,
                                                    ),
                                          ),
                                          if (isManager)
                                            IconButton(
                                              tooltip: 'Điều chỉnh điểm thủ công',
                                              icon: Icon(
                                                Icons.edit_outlined,
                                                size: 17,
                                                color: lg.ink2,
                                              ),
                                              visualDensity:
                                                  VisualDensity.compact,
                                              onPressed: () =>
                                                  _showAdjustModal(context, c),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            Divider(height: 1, color: lg.hairline),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Hiển thị $start–$end / ${vm.total} khách hàng',
                                      style: LgText.subhead(lg),
                                    ),
                                  ),
                                  LgButton(
                                    label: 'Trước',
                                    size: LgButtonSize.xs,
                                    variant: LgButtonVariant.secondary,
                                    onPressed: vm.hasPrevPage
                                        ? () => vm.loadCustomers(
                                              page: vm.page - 1,
                                            )
                                        : null,
                                  ),
                                  const SizedBox(width: 8),
                                  LgButton(
                                    label: 'Sau',
                                    size: LgButtonSize.xs,
                                    variant: LgButtonVariant.secondary,
                                    onPressed: vm.hasNextPage
                                        ? () => vm.loadCustomers(
                                              page: vm.page + 1,
                                            )
                                        : null,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );

    if (!widget.standalone) return content;
    return Scaffold(
      appBar: AppBar(title: const Text('Khách hàng & Tích điểm')),
      body: content,
    );
  }
}
