import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../app/theme/lg_tokens.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../models/medicine_model.dart';
import '../../../models/sale_model.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/extensions/format_extensions.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/lg/lg_widgets.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../../customers/widgets/zalo_otp_modal.dart';
import '../viewmodels/sales_viewmodel.dart';

class SalesPosView extends StatefulWidget {
  const SalesPosView({super.key});

  @override
  State<SalesPosView> createState() => _SalesPosViewState();
}

class _SalesPosViewState extends State<SalesPosView> {
  int _tab = 0; // 0 = POS, 1 = Lịch sử đơn bán
  final _searchCtrl = TextEditingController();
  final _discountCtrl = TextEditingController();
  final _customerPhoneCtrl = TextEditingController();
  final _customerNameCtrl = TextEditingController();
  String _searchText = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final isManager = context.read<AuthViewModel>().isManager;
      context.read<SalesViewModel>().loadInitial(isManager: isManager);
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _discountCtrl.dispose();
    _customerPhoneCtrl.dispose();
    _customerNameCtrl.dispose();
    super.dispose();
  }

  String _getSellerLabel(int? creatorUserId, [String? creatorUsername]) {
    final vm = context.read<SalesViewModel>();
    final me = context.read<AuthViewModel>().currentUser;
    if (creatorUserId != null && vm.staffMap.containsKey(creatorUserId)) {
      return vm.staffMap[creatorUserId]!;
    }
    if (creatorUsername != null && creatorUsername.trim().isNotEmpty) {
      return creatorUsername.trim();
    }
    if (me != null && creatorUserId != null && me.id == creatorUserId) {
      return me.effectiveName;
    }
    return creatorUserId != null ? 'NV #$creatorUserId' : '—';
  }

  void _resetCustomerFields() {
    _customerPhoneCtrl.clear();
    _customerNameCtrl.clear();
    context.read<SalesViewModel>().resetCustomerState();
  }

  Future<void> _lookupCustomer() async {
    final vm = context.read<SalesViewModel>();
    try {
      final foundName = await vm.lookupCustomerByPhone(_customerPhoneCtrl.text);
      if (foundName != null) {
        _customerNameCtrl.text = foundName;
      } else if (vm.customerLookupStatus == CustomerLookupStatus.found) {
        _customerNameCtrl.clear();
      }
    } catch (e) {
      if (mounted) {
        context.showSnack('Số điện thoại không hợp lệ: $e', isError: true);
      }
    }
  }

  Future<void> _pickBatchAndAdd(
    BuildContext context,
    MedicineStockSummaryModel medicine,
  ) async {
    final vm = context.read<SalesViewModel>();
    final isManager = context.read<AuthViewModel>().isManager;
    final results = await Future.wait([
      vm.getAvailableBatches(medicine.medicineId),
      vm.getUnitsForMedicine(medicine),
    ]);
    if (!context.mounted) return;

    final batches = results[0] as List<BatchDetailModel>;
    final units = results[1] as List<MedicineUnitModel>;

    if (batches.isEmpty) {
      context.showSnack(
        'Không có lô còn hạn khả dụng cho ${medicine.medicineName}',
        isError: true,
      );
      return;
    }

    final basePrice = vm.priceMap[medicine.medicineId] ??
        (medicine.salePrice > 0 ? medicine.salePrice : 5000);
    BatchDetailModel selectedBatch = batches.first;
    MedicineUnitModel? selectedUnit = units.isNotEmpty ? units.first : null;
    final qtyCtrl = TextEditingController(text: '1');
    final priceCtrl = TextEditingController(
      text: ((basePrice > 0 ? basePrice : 5000) *
              (selectedUnit?.conversionToBase ?? 1))
          .toInt()
          .toString(),
    );
    final formKey = GlobalKey<FormState>();

    await showLgModal(
      context: context,
      title: 'Thêm vào giỏ hàng',
      subtitle: medicine.medicineName,
      icon: Icons.add_shopping_cart_rounded,
      maxWidth: 440,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<BatchDetailModel>(
                initialValue: selectedBatch,
                isExpanded: true,
                decoration: const InputDecoration(
                  labelText: 'Chọn lô xuất (FEFO)',
                ),
                items: batches
                    .map(
                      (b) => DropdownMenuItem(
                        value: b,
                        child: Text(
                          '${b.batchNumber} • HSD ${b.expiryDate.toDdMmYyyy()} (Tồn: ${b.quantity})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (b) {
                  if (b != null) setLocal(() => selectedBatch = b);
                },
              ),
              if (units.isNotEmpty) ...[
                const SizedBox(height: 12),
                DropdownButtonFormField<MedicineUnitModel>(
                  initialValue: selectedUnit,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Đơn vị bán'),
                  items: units
                      .map(
                        (u) => DropdownMenuItem(
                          value: u,
                          child: Text(
                            u.conversionToBase == 1
                                ? '${u.unitName} (Đơn vị gốc)'
                                : '${u.unitName} (x${u.conversionToBase} ${medicine.baseUnit})',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: (u) {
                    if (u != null) {
                      setLocal(() {
                        selectedUnit = u;
                        final bp = basePrice > 0 ? basePrice : 5000;
                        priceCtrl.text =
                            (bp * u.conversionToBase).toInt().toString();
                      });
                    }
                  },
                ),
              ],
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: qtyCtrl,
                      label: 'Số lượng',
                      keyboardType: TextInputType.number,
                      validator: Validators.positiveInt,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CustomTextField(
                          controller: priceCtrl,
                          label: 'Đơn giá (đ)',
                          keyboardType: TextInputType.number,
                          enabled: isManager,
                          validator: Validators.positiveNumber,
                        ),
                        if (!isManager) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Giá niêm yết theo hệ thống (chỉ Quản lý được sửa).',
                            style: LgText.caption(LgColors.of(ctx)),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      footerBuilder: (ctx) => [
        LgButton(
          label: 'Hủy',
          variant: LgButtonVariant.secondary,
          onPressed: () => Navigator.pop(ctx),
        ),
        LgButton(
          label: 'Thêm vào giỏ',
          onPressed: () {
            if (!formKey.currentState!.validate()) return;
            final qty = int.parse(qtyCtrl.text.trim());
            final factor = selectedUnit?.conversionToBase ?? 1;
            final price = isManager
                ? double.parse(priceCtrl.text.trim())
                : ((basePrice > 0 ? basePrice : 5000.0) * factor).toDouble();
            if (qty * factor > selectedBatch.quantity) {
              context.showSnack(
                'Số lượng quy đổi (${qty * factor}) vượt quá tồn lô (${selectedBatch.quantity} ${medicine.baseUnit})',
                isError: true,
              );
              return;
            }
            vm.addToCart(
              CartItem(
                medicine: medicine,
                batch: selectedBatch,
                unit: selectedUnit,
                quantity: qty,
                unitPrice: price,
              ),
            );
            Navigator.pop(ctx);
          },
        ),
      ],
    );
  }

  Future<void> _submitCartAndPay(BuildContext context) async {
    final vm = context.read<SalesViewModel>();
    try {
      final sale = await vm.submitSale(
        customerPhone: _customerPhoneCtrl.text,
        customerName: _customerNameCtrl.text,
      );
      _discountCtrl.clear();
      _customerPhoneCtrl.clear();
      _customerNameCtrl.clear();
      if (!context.mounted || sale == null) return;
      context.showSnack('Đã tạo đơn #${sale.id}. Tiến hành thanh toán.');
      await _showPaymentModal(context, sale);
    } catch (e) {
      if (context.mounted) {
        context.showSnack('Tạo đơn thất bại: $e', isError: true);
      }
    }
  }

  Future<void> _showPaymentModal(BuildContext context, SaleModel sale) async {
    final vm = context.read<SalesViewModel>();
    final lg = LgColors.of(context);
    String method = 'CASH';
    final cashCtrl = TextEditingController(
      text: sale.totalPrice.toInt().toString(),
    );
    final refCtrl = TextEditingController();
    bool isProcessing = false;

    await showLgModal(
      context: context,
      title: 'Thanh toán đơn #${sale.id}',
      subtitle: 'Số tiền cần thu: ${sale.totalPrice.toVnd()}',
      icon: Icons.payments_outlined,
      maxWidth: 480,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final cash = double.tryParse(cashCtrl.text.trim()) ?? 0;
          final change = (cash - sale.totalPrice).clamp(0, double.infinity);
          final needsRef = method == 'BANK_TRANSFER' ||
              method == 'CARD' ||
              method == 'E_WALLET';

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
                    Text('Tổng thanh toán', style: LgText.callout(lg)),
                    Text(sale.totalPrice.toVnd(), style: LgText.title1(lg)),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Text('Phương thức thanh toán', style: LgText.subhead(lg)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in const [
                    ('CASH', 'Tiền mặt', Icons.payments_outlined),
                    (
                      'BANK_TRANSFER',
                      'Chuyển khoản',
                      Icons.account_balance_outlined
                    ),
                    ('CARD', 'Thẻ', Icons.credit_card_outlined),
                    ('E_WALLET', 'Ví điện tử', Icons.wallet_outlined),
                    ('PAYOS', 'VietQR payOS', Icons.qr_code_2_rounded),
                  ])
                    ChoiceChip(
                      avatar: Icon(m.$3, size: 15),
                      label: Text(m.$2),
                      selected: method == m.$1,
                      onSelected: (_) => setLocal(() => method = m.$1),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              if (method == 'CASH') ...[
                CustomTextField(
                  controller: cashCtrl,
                  label: 'Tiền khách đưa (đ)',
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setLocal(() {}),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final preset in <double>[
                      sale.totalPrice,
                      50000,
                      100000,
                      200000,
                      500000,
                    ].where((p) => p >= sale.totalPrice).toSet())
                      ActionChip(
                        label: Text(preset.toVnd()),
                        onPressed: () {
                          cashCtrl.text = preset.toInt().toString();
                          setLocal(() {});
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Tiền thừa trả khách', style: LgText.callout(lg)),
                    Text(
                      change.toVnd(),
                      style: LgText.tabular(
                        lg,
                        weight: FontWeight.w600,
                        color: lg.successText,
                      ),
                    ),
                  ],
                ),
              ] else if (needsRef) ...[
                CustomTextField(
                  controller: refCtrl,
                  label: 'Mã tham chiếu giao dịch *',
                  hint: 'vd: FT2635190123 / trace card / mã ví',
                  prefixIcon: Icons.tag_rounded,
                ),
                const SizedBox(height: 6),
                Text(
                  'Bắt buộc nhập mã giao dịch cho phương thức $method.',
                  style: LgText.caption(lg),
                ),
              ] else if (method == 'PAYOS') ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: lg.accent.withValues(alpha: 0.08),
                    borderRadius: LgRadius.controlAll,
                    border: Border.all(color: lg.accent.withValues(alpha: 0.2)),
                  ),
                  child: Text(
                    'Hệ thống sẽ tạo mã VietQR payOS động và tự động kiểm tra trạng thái thanh toán mỗi 3 giây.',
                    style: LgText.callout(lg, color: lg.accentStrong),
                  ),
                ),
              ],
              if (isProcessing) ...[
                const SizedBox(height: 14),
                const LinearProgressIndicator(),
              ],
            ],
          );
        },
      ),
      footerBuilder: (ctx) => [
        LgButton(
          label: 'Để sau',
          variant: LgButtonVariant.secondary,
          onPressed: () => Navigator.pop(ctx),
        ),
        LgButton(
          label: method == 'PAYOS' ? 'Tạo mã VietQR' : 'Xác nhận thu tiền',
          loading: isProcessing,
          onPressed: () async {
            if (method == 'PAYOS') {
              Navigator.pop(ctx);
              await _showPayosQrModal(context, sale);
              return;
            }
            double? cashReceived;
            String? ref;
            if (method == 'CASH') {
              cashReceived = double.tryParse(cashCtrl.text.trim()) ?? 0;
              if (cashReceived < sale.totalPrice) {
                context.showSnack(
                  'Tiền khách đưa chưa đủ tổng thanh toán.',
                  isError: true,
                );
                return;
              }
            } else {
              ref = refCtrl.text.trim();
              if (ref.isEmpty) {
                context.showSnack(
                  'Vui lòng nhập mã tham chiếu giao dịch.',
                  isError: true,
                );
                return;
              }
            }
            isProcessing = true;
            final result = await vm.paySale(
              saleId: sale.id,
              method: method,
              amount: sale.totalPrice,
              transactionReference: ref,
              cashReceived: cashReceived,
            );
            isProcessing = false;
            if (!ctx.mounted) return;
            Navigator.pop(ctx);
            if (context.mounted) {
              if (result.error != null) {
                context.showSnack(result.error!, isError: true);
              } else {
                final loyalty = result.loyalty;
                if (loyalty != null && loyalty.pointsEarned > 0) {
                  context.showSnack(
                    'Thanh toán thành công đơn #${sale.id} (+${loyalty.pointsEarned} điểm · Tổng ${loyalty.totalPoints} điểm)',
                  );
                } else {
                  context.showSnack('Thanh toán thành công đơn #${sale.id}');
                }
                await _showInvoiceModal(context, sale.id);
              }
            }
          },
        ),
      ],
    );
  }

  Future<void> _showPayosQrModal(BuildContext context, SaleModel sale) async {
    final vm = context.read<SalesViewModel>();
    final lg = LgColors.of(context);
    Map<String, dynamic> intent;
    try {
      intent = await vm.createPayosPayment(
        saleId: sale.id,
        amount: sale.totalPrice,
        description: 'Don hang #${sale.id}',
      );
    } catch (e) {
      if (context.mounted) {
        context.showSnack('Không tạo được mã QR payOS: $e', isError: true);
      }
      return;
    }

    if (!context.mounted) return;
    final qrCode = intent['qrCode'] as String? ?? '';
    final orderCode = (intent['orderCode'] as num?)?.toInt() ?? 0;
    final intentId = (intent['id'] as num?)?.toInt() ?? orderCode;
    String status = intent['status'] as String? ?? 'PENDING';
    Timer? pollTimer;

    await showLgModal(
      context: context,
      title: 'Quét mã VietQR payOS',
      subtitle: 'Đơn #${sale.id} • Mã GD: $orderCode',
      icon: Icons.qr_code_2_rounded,
      maxWidth: 420,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          pollTimer ??= Timer.periodic(const Duration(seconds: 3), (_) async {
            try {
              final res = await vm.checkPayosPaymentStatus(
                saleId: sale.id,
                orderCode: intentId,
              );
              final next = res['status'] as String? ??
                  (res['payment'] as Map?)?['paymentStatus'] as String? ??
                  status;
              if (ctx.mounted) setLocal(() => status = next);
              if (next == 'PAID') {
                pollTimer?.cancel();
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  context.showSnack('Thanh toán VietQR thành công!');
                  await _showInvoiceModal(context, sale.id);
                }
              }
            } catch (_) {}
          });

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(sale.totalPrice.toVnd(), style: LgText.metric(lg)),
              const SizedBox(height: 12),
              if (qrCode.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: LgRadius.cardAll,
                    border: Border.all(color: lg.hairline),
                  ),
                  child: QrImageView(
                    data: qrCode,
                    version: QrVersions.auto,
                    size: 200,
                  ),
                )
              else
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Không có dữ liệu QR.'),
                ),
              const SizedBox(height: 12),
              LgBadge(
                label: status == 'PAID'
                    ? 'Đã thanh toán'
                    : 'Đang chờ thanh toán',
                tone: status == 'PAID' ? LgTone.success : LgTone.warning,
              ),
              const SizedBox(height: 8),
              Text('Tự động cập nhật mỗi 3 giây.', style: LgText.caption(lg)),
            ],
          );
        },
      ),
      footerBuilder: (ctx) => [
        LgButton(
          label: 'Hủy QR',
          variant: LgButtonVariant.dangerGhost,
          onPressed: () async {
            pollTimer?.cancel();
            try {
              await vm.cancelPayosPayment(
                saleId: sale.id,
                orderCode: intentId,
                reason: 'Nhân viên hủy từ POS',
              );
            } catch (_) {}
            if (ctx.mounted) Navigator.pop(ctx);
          },
        ),
        LgButton(
          label: 'Kiểm tra ngay',
          variant: LgButtonVariant.secondary,
          onPressed: () async {
            try {
              final res = await vm.checkPayosPaymentStatus(
                saleId: sale.id,
                orderCode: intentId,
              );
              final paid =
                  (res['payment'] as Map?)?['paymentStatus'] == 'PAID' ||
                      res['status'] == 'PAID';
              if (paid) {
                pollTimer?.cancel();
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  context.showSnack('Đã nhận thanh toán!');
                  await _showInvoiceModal(context, sale.id);
                }
              } else if (context.mounted) {
                context.showSnack('Giao dịch chưa hoàn tất.');
              }
            } catch (e) {
              if (context.mounted) {
                context.showSnack('Không kiểm tra được: $e', isError: true);
              }
            }
          },
        ),
        LgButton(
          label: 'Đóng',
          variant: LgButtonVariant.primary,
          onPressed: () {
            pollTimer?.cancel();
            Navigator.pop(ctx);
          },
        ),
      ],
    );
    pollTimer?.cancel();
  }

  Future<void> _showSaleDetailModal(BuildContext context, int saleId) async {
    final vm = context.read<SalesViewModel>();
    final lg = LgColors.of(context);

    await showLgModal(
      context: context,
      title: 'Chi tiết đơn bán #$saleId',
      icon: Icons.receipt_long_outlined,
      maxWidth: 620,
      builder: (ctx) => FutureBuilder<List<dynamic>>(
        future: Future.wait([
          vm.getSaleDetail(saleId),
          vm.getSalePayments(saleId).catchError((_) => <PaymentModel>[]),
        ]),
        builder: (ctx, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const SizedBox(height: 160, child: LoadingWidget());
          }
          if (snap.hasError || !snap.hasData) {
            return Text('Không tải được chi tiết đơn: ${snap.error}');
          }
          final sale = snap.data![0] as SaleModel;
          final payments = snap.data![1] as List<PaymentModel>;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  LgBadge(
                    label: sale.status,
                    tone: sale.status == 'COMPLETED'
                        ? LgTone.success
                        : sale.status == 'CANCELLED'
                            ? LgTone.danger
                            : LgTone.warning,
                  ),
                  LgBadge(
                    label: 'Thanh toán: ${sale.paymentStatus}',
                    tone: sale.paymentStatus == 'PAID'
                        ? LgTone.success
                        : LgTone.neutral,
                    dot: false,
                  ),
                  if (sale.invoice != null)
                    LgBadge(
                      label: sale.invoice!.invoiceNumber,
                      tone: LgTone.info,
                      dot: false,
                      tabular: true,
                    ),
                  if (sale.customerPhone != null &&
                      sale.customerPhone!.isNotEmpty)
                    LgBadge(
                      label: 'KH: ${sale.customerPhone}',
                      tone: LgTone.info,
                      dot: false,
                    ),
                  LgBadge(
                    label:
                        'Người lập đơn: ${_getSellerLabel(sale.creatorUserId, sale.creatorUsername)}',
                    tone: LgTone.neutral,
                    dot: false,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text('Danh sách thuốc', style: LgText.headline(lg)),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: lg.hairline),
                  borderRadius: LgRadius.cardAll,
                ),
                child: Column(
                  children: [
                    for (int i = 0; i < sale.details.length; i++) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    sale.details[i].medicineName ??
                                        'Thuốc #${sale.details[i].medicineId}',
                                    style: LgText.headline(lg),
                                  ),
                                  Text(
                                    'Lô #${sale.details[i].batchId} • ${sale.details[i].quantity} ${sale.details[i].unitName ?? ''} × ${sale.details[i].unitPrice.toVnd()}',
                                    style: LgText.subhead(lg),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              sale.details[i].lineTotal.toVnd(),
                              style: LgText.tabular(lg, weight: FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                      if (i < sale.details.length - 1)
                        Divider(height: 1, color: lg.hairline),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _summaryLine('Tạm tính', sale.subtotal.toVnd(), lg),
              _summaryLine('Giảm giá', '-${sale.discountAmount.toVnd()}', lg),
              Divider(height: 16, color: lg.hairline),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Tổng cộng', style: LgText.title3(lg)),
                  Text(sale.totalPrice.toVnd(), style: LgText.title2(lg)),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                'Lịch sử thanh toán (${payments.length})',
                style: LgText.headline(lg),
              ),
              const SizedBox(height: 8),
              if (payments.isEmpty)
                Text(
                  'Chưa có giao dịch thanh toán nào.',
                  style: LgText.callout(lg),
                )
              else
                for (final p in payments)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: lg.surface2,
                      borderRadius: LgRadius.controlAll,
                      border: Border.all(color: lg.hairline),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.method, style: LgText.headline(lg)),
                              if (p.transactionReference != null &&
                                  p.transactionReference!.isNotEmpty)
                                Text(
                                  'Ref: ${p.transactionReference}',
                                  style: LgText.caption(lg),
                                ),
                              if (p.paidAt != null)
                                Text(
                                  p.paidAt!.toDateTimeShort(),
                                  style: LgText.caption(lg),
                                ),
                              Text(
                                'Người thu: ${p.createdBy != null ? _getSellerLabel(p.createdBy) : (p.method == 'PAYOS' ? 'Hệ thống (PayOS)' : '—')}',
                                style: LgText.caption(lg),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              p.amount.toVnd(),
                              style: LgText.tabular(lg, weight: FontWeight.w600),
                            ),
                            LgBadge(
                              label: p.paymentStatus,
                              tone: p.paymentStatus == 'PAID'
                                  ? LgTone.success
                                  : LgTone.warning,
                              dot: false,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
            ],
          );
        },
      ),
      footerBuilder: (ctx) => [
        LgButton(
          label: 'Xem hóa đơn',
          icon: Icons.receipt_outlined,
          variant: LgButtonVariant.secondary,
          onPressed: () {
            Navigator.pop(ctx);
            _showInvoiceModal(context, saleId);
          },
        ),
        LgButton(
          label: 'Đóng',
          variant: LgButtonVariant.primary,
          onPressed: () => Navigator.pop(ctx),
        ),
      ],
    );
  }

  Future<void> _showInvoiceModal(BuildContext context, int saleId) async {
    final vm = context.read<SalesViewModel>();
    final lg = LgColors.of(context);
    Map<String, dynamic> inv;
    try {
      inv = await vm.getInvoice(saleId);
    } catch (e) {
      if (context.mounted) {
        context.showSnack('Không tải được hóa đơn: $e', isError: true);
      }
      return;
    }
    if (!context.mounted) return;
    final lines = inv['lines'] as List<dynamic>? ?? [];
    final cashier = inv['cashier'] as Map<String, dynamic>?;
    final cashierId = (cashier?['userId'] as num?)?.toInt();
    final cashierName = cashier?['username'] as String?;
    final issuedAt = DateTime.tryParse(inv['issuedAt']?.toString() ?? '');
    final payments = (inv['payments'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .where((p) => p['paymentStatus'] == 'PAID')
        .toList();
    String? collectorLabel;
    if (payments.isNotEmpty) {
      final latestPaid = payments.last;
      final createdBy = (latestPaid['createdBy'] as num?)?.toInt();
      if (createdBy != null) {
        collectorLabel = _getSellerLabel(createdBy);
      } else if (latestPaid['method'] == 'PAYOS') {
        collectorLabel = 'Hệ thống (PayOS)';
      } else {
        collectorLabel = '—';
      }
    }

    await showLgModal(
      context: context,
      title: 'Hóa đơn bán lẻ',
      subtitle: 'Số: ${inv['invoiceNumber'] ?? '#$saleId'}',
      icon: Icons.receipt_outlined,
      maxWidth: 460,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'PharmacySOA',
            textAlign: TextAlign.center,
            style: LgText.title2(lg),
          ),
          const SizedBox(height: 2),
          Text(
            'Mã đơn #$saleId${issuedAt != null ? ' · ${issuedAt.toDateTimeShort()}' : ''}',
            textAlign: TextAlign.center,
            style: LgText.callout(lg),
          ),
          Text(
            'Người lập đơn: ${_getSellerLabel(cashierId, cashierName)}',
            textAlign: TextAlign.center,
            style: LgText.caption(lg),
          ),
          if (collectorLabel != null)
            Text(
              'Người thu: $collectorLabel',
              textAlign: TextAlign.center,
              style: LgText.caption(lg),
            ),
          Divider(height: 20, color: lg.hairline),
          for (final l in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${l['medicineName'] ?? 'Thuốc'} (${l['quantity']} ${l['unitName'] ?? ''})',
                      style: LgText.body(lg),
                    ),
                  ),
                  Text(
                    ((l['lineTotal'] as num?)?.toDouble() ?? 0).toVnd(),
                    style: LgText.tabular(lg),
                  ),
                ],
              ),
            ),
          Divider(height: 20, color: lg.hairline),
          _summaryLine(
            'Tạm tính',
            ((inv['subtotal'] as num?)?.toDouble() ?? 0).toVnd(),
            lg,
          ),
          _summaryLine(
            'Giảm giá',
            '-${((inv['discountAmount'] as num?)?.toDouble() ?? 0).toVnd()}',
            lg,
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Tổng cộng', style: LgText.title3(lg)),
              Text(
                ((inv['totalAmount'] as num?)?.toDouble() ?? 0).toVnd(),
                style: LgText.title2(lg),
              ),
            ],
          ),
        ],
      ),
      footerBuilder: (ctx) => [
        LgButton(
          label: 'Đóng',
          variant: LgButtonVariant.primary,
          onPressed: () => Navigator.pop(ctx),
        ),
      ],
    );
  }

  Future<void> _showMobileCartSheet(BuildContext context) async {
    await showLgModal(
      context: context,
      title: 'Giỏ hàng hiện tại',
      icon: Icons.shopping_cart_outlined,
      maxWidth: 460,
      builder: (ctx) => _CartPane(
        discountCtrl: _discountCtrl,
        customerPhoneCtrl: _customerPhoneCtrl,
        customerNameCtrl: _customerNameCtrl,
        onLookupCustomer: _lookupCustomer,
        onResetCustomer: _resetCustomerFields,
        inModal: true,
        onCheckout: () {
          Navigator.pop(ctx);
          _submitCartAndPay(context);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final vm = context.watch<SalesViewModel>();
    final isManager = context.watch<AuthViewModel>().isManager;
    final pad = LgSpacing.pagePad(context);

    if (vm.isLoading) {
      return const LoadingWidget(message: 'Đang tải dữ liệu bán hàng...');
    }

    if (vm.errorMessage != null) {
      return EmptyStateWidget(
        icon: Icons.cloud_off_rounded,
        title: 'Không tải được dữ liệu bán hàng',
        subtitle: vm.errorMessage,
        action: LgButton(
          label: 'Thử lại',
          icon: Icons.refresh_rounded,
          onPressed: () => vm.loadInitial(isManager: isManager),
        ),
      );
    }

    return Padding(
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
              LgSegmentedControl<int>(
                items: [
                  (0, 'Bán hàng (POS)'),
                  (1, 'Lịch sử đơn (${vm.totalSales})'),
                ],
                value: _tab,
                onChanged: (v) => setState(() => _tab = v),
              ),
              LgButton(
                label: 'Làm mới',
                icon: Icons.refresh_rounded,
                variant: LgButtonVariant.secondary,
                onPressed: () => _tab == 0
                    ? vm.loadInitial(isManager: isManager)
                    : vm.loadHistory(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _tab == 0
                ? _buildPosTab(context, vm, lg)
                : _buildHistoryTab(context, vm, lg),
          ),
        ],
      ),
    );
  }

  Widget _buildPosTab(BuildContext context, SalesViewModel vm, LgColors lg) {
    final filtered = vm.medicines
        .where(
          (m) =>
              m.medicineName.toLowerCase().contains(_searchText.toLowerCase()),
        )
        .toList();
    final isWide = MediaQuery.sizeOf(context).width >= 960;

    final catalogPane = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CustomTextField(
          controller: _searchCtrl,
          label: 'Tìm kiếm thuốc',
          hint: 'Nhập tên thuốc cần bán...',
          prefixIcon: Icons.search_rounded,
          onChanged: (v) => setState(() => _searchText = v),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: filtered.isEmpty
              ? const EmptyStateWidget(
                  icon: Icons.search_off_rounded,
                  title: 'Không tìm thấy thuốc phù hợp',
                )
              : LgCard(
                  padded: false,
                  child: ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) =>
                        Divider(height: 1, color: lg.hairline),
                    itemBuilder: (ctx, i) {
                      final m = filtered[i];
                      final available = m.availableQuantity > 0;
                      final displayPrice = vm.priceMap[m.medicineId] ??
                          (m.salePrice > 0 ? m.salePrice : 5000);
                      return InkWell(
                        onTap: available
                            ? () => _pickBatchAndAdd(context, m)
                            : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              LgMedicineImage(imageUrl: m.imageUrl, size: 40),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m.medicineName,
                                      style: LgText.headline(lg),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'ĐVT: ${m.baseUnit} • Khả dụng: ${m.availableQuantity}',
                                      style: LgText.subhead(lg),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 12),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    displayPrice.toVnd(),
                                    style: LgText.tabular(
                                      lg,
                                      weight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  LgBadge(
                                    label: available ? 'Còn hàng' : 'Hết hàng',
                                    tone: available
                                        ? LgTone.success
                                        : LgTone.danger,
                                  ),
                                ],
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
    );

    if (isWide) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(flex: 3, child: catalogPane),
          const SizedBox(width: 16),
          SizedBox(
            width: 372,
            child: LgCard(
              padded: false,
              child: _CartPane(
                discountCtrl: _discountCtrl,
                customerPhoneCtrl: _customerPhoneCtrl,
                customerNameCtrl: _customerNameCtrl,
                onLookupCustomer: _lookupCustomer,
                onResetCustomer: _resetCustomerFields,
                onCheckout: () => _submitCartAndPay(context),
              ),
            ),
          ),
        ],
      );
    }

    return Column(
      children: [
        Expanded(child: catalogPane),
        if (vm.cart.isNotEmpty) ...[
          const SizedBox(height: 12),
          LgCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${vm.cart.length} dòng sản phẩm',
                        style: LgText.subhead(lg),
                      ),
                      Text(vm.total.toVnd(), style: LgText.title2(lg)),
                    ],
                  ),
                ),
                LgButton(
                  label: 'Mở giỏ hàng',
                  icon: Icons.shopping_cart_outlined,
                  onPressed: () => _showMobileCartSheet(context),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildHistoryTab(
    BuildContext context,
    SalesViewModel vm,
    LgColors lg,
  ) {
    final start = vm.totalSales == 0 ? 0 : vm.offset + 1;
    final end = (vm.offset + vm.salesHistory.length).clamp(0, vm.totalSales);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LgCard(
          padding: const EdgeInsets.all(14),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 170,
                child: DropdownButtonFormField<String>(
                  key: ValueKey('status-${vm.statusFilter ?? ''}'),
                  initialValue: vm.statusFilter ?? '',
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Trạng thái đơn'),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Tất cả')),
                    DropdownMenuItem(value: 'PENDING', child: Text('Chờ xử lý')),
                    DropdownMenuItem(value: 'COMPLETED', child: Text('Hoàn tất')),
                    DropdownMenuItem(value: 'CANCELLED', child: Text('Đã hủy')),
                  ],
                  onChanged: (v) => vm.setFilters(
                    status: v,
                    clearStatus: v == null || v.isEmpty,
                  ),
                ),
              ),
              SizedBox(
                width: 185,
                child: DropdownButtonFormField<String>(
                  key: ValueKey('pay-${vm.paymentStatusFilter ?? ''}'),
                  initialValue: vm.paymentStatusFilter ?? '',
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Thanh toán'),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Tất cả')),
                    DropdownMenuItem(value: 'PENDING', child: Text('Chờ thu')),
                    DropdownMenuItem(value: 'PARTIAL', child: Text('Một phần')),
                    DropdownMenuItem(value: 'PAID', child: Text('Đã trả')),
                    DropdownMenuItem(value: 'REFUNDED', child: Text('Hoàn tiền')),
                  ],
                  onChanged: (v) => vm.setFilters(
                    paymentStatus: v,
                    clearPaymentStatus: v == null || v.isEmpty,
                  ),
                ),
              ),
              LgButton(
                label: vm.fromDate == null
                    ? 'Lọc ngày'
                    : '${vm.fromDate!.toDdMmYyyy()} - ${vm.toDate?.toDdMmYyyy() ?? '...'}',
                icon: Icons.date_range_outlined,
                variant: LgButtonVariant.secondary,
                onPressed: () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 1)),
                  );
                  if (picked != null) {
                    vm.setFilters(fromDate: picked.start, toDate: picked.end);
                  }
                },
              ),
              if (vm.fromDate != null ||
                  vm.statusFilter != null ||
                  vm.paymentStatusFilter != null)
                LgButton(
                  label: 'Xóa lọc',
                  variant: LgButtonVariant.ghost,
                  onPressed: () => vm.setFilters(
                    clearStatus: true,
                    clearPaymentStatus: true,
                    clearDates: true,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: vm.isHistoryLoading
              ? const LoadingWidget()
              : LgCard(
                  padded: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: LgDataTable<SaleModel>(
                            minWidth: 920,
                            rows: vm.salesHistory,
                            emptyWidget: const Padding(
                              padding: EdgeInsets.all(32),
                              child: EmptyStateWidget(
                                icon: Icons.receipt_long_outlined,
                                title: 'Chưa có đơn bán phù hợp',
                              ),
                            ),
                            columns: [
                              LgTableColumn(
                                header: 'Mã Đơn',
                                width: 125,
                                cell: (_, s) => Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      '#${s.id}',
                                      style: LgText.tabular(
                                        lg,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    if (s.customerPhone != null &&
                                        s.customerPhone!.isNotEmpty)
                                      Text(
                                        'KH: ${s.customerPhone}',
                                        style: LgText.caption(lg),
                                      ),
                                  ],
                                ),
                              ),
                              LgTableColumn(
                                header: 'Ngày Tạo',
                                width: 145,
                                cell: (_, s) => Text(
                                  s.createdAt.toDateTimeShort(),
                                  style: LgText.callout(lg),
                                ),
                              ),
                              LgTableColumn(
                                header: 'Người Lập Đơn',
                                flex: 2,
                                cell: (_, s) => Text(
                                  _getSellerLabel(
                                    s.creatorUserId,
                                    s.creatorUsername,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                  style: LgText.callout(lg),
                                ),
                              ),
                              LgTableColumn(
                                header: 'Trạng Thái',
                                width: 118,
                                cell: (_, s) => LgBadge(
                                  label: s.status == 'COMPLETED'
                                      ? 'Hoàn tất'
                                      : s.status == 'CANCELLED'
                                          ? 'Đã hủy'
                                          : 'Chờ xử lý',
                                  tone: s.status == 'COMPLETED'
                                      ? LgTone.success
                                      : s.status == 'CANCELLED'
                                          ? LgTone.danger
                                          : LgTone.warning,
                                ),
                              ),
                              LgTableColumn(
                                header: 'Thanh Toán',
                                width: 118,
                                cell: (_, s) => LgBadge(
                                  label: s.paymentStatus == 'PAID'
                                      ? 'Đã trả'
                                      : s.paymentStatus,
                                  tone: s.paymentStatus == 'PAID'
                                      ? LgTone.success
                                      : LgTone.neutral,
                                ),
                              ),
                              LgTableColumn(
                                header: 'Tổng Tiền',
                                width: 125,
                                align: TextAlign.end,
                                cell: (_, s) => Text(
                                  s.totalPrice.toVnd(),
                                  style: LgText.tabular(
                                    lg,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              LgTableColumn(
                                header: 'Thao Tác',
                                width: 205,
                                align: TextAlign.end,
                                cell: (_, s) => Wrap(
                                  spacing: 4,
                                  alignment: WrapAlignment.end,
                                  children: [
                                    IconButton(
                                      tooltip: 'Chi tiết & thanh toán',
                                      icon: Icon(
                                        Icons.visibility_outlined,
                                        size: 17,
                                        color: lg.ink2,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () =>
                                          _showSaleDetailModal(context, s.id),
                                    ),
                                    IconButton(
                                      tooltip: 'Hóa đơn',
                                      icon: Icon(
                                        Icons.receipt_outlined,
                                        size: 17,
                                        color: lg.ink2,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      onPressed: () =>
                                          _showInvoiceModal(context, s.id),
                                    ),
                                    if (s.status == 'PENDING' &&
                                        s.paymentStatus != 'PAID') ...[
                                      LgButton(
                                        label: 'Thu tiền',
                                        size: LgButtonSize.xs,
                                        onPressed: () =>
                                            _showPaymentModal(context, s),
                                      ),
                                      IconButton(
                                        tooltip: 'Hủy đơn',
                                        icon: Icon(
                                          Icons.cancel_outlined,
                                          size: 17,
                                          color: lg.dangerText,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () async {
                                          final ok = await showLgConfirmDialog(
                                            context: context,
                                            title: 'Hủy đơn bán #${s.id}',
                                            message:
                                                'Bạn có chắc muốn hủy đơn chưa thanh toán này?',
                                            confirmLabel: 'Hủy đơn',
                                            destructive: true,
                                          );
                                          if (!ok || !context.mounted) return;
                                          final err = await vm.cancelSale(s.id);
                                          if (context.mounted) {
                                            context.showSnack(
                                              err ?? 'Đã hủy đơn #${s.id}',
                                              isError: err != null,
                                            );
                                          }
                                        },
                                      ),
                                    ],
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
                                'Hiển thị $start–$end / ${vm.totalSales} đơn',
                                style: LgText.subhead(lg),
                              ),
                            ),
                            LgButton(
                              label: 'Trước',
                              size: LgButtonSize.xs,
                              variant: LgButtonVariant.secondary,
                              onPressed: vm.hasPrevPage ? vm.prevPage : null,
                            ),
                            const SizedBox(width: 8),
                            LgButton(
                              label: 'Sau',
                              size: LgButtonSize.xs,
                              variant: LgButtonVariant.secondary,
                              onPressed: vm.hasNextPage ? vm.nextPage : null,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        ),
      ],
    );
  }
}

class _CartPane extends StatelessWidget {
  final TextEditingController discountCtrl;
  final TextEditingController customerPhoneCtrl;
  final TextEditingController customerNameCtrl;
  final VoidCallback onLookupCustomer;
  final VoidCallback onResetCustomer;
  final VoidCallback onCheckout;
  final bool inModal;

  const _CartPane({
    required this.discountCtrl,
    required this.customerPhoneCtrl,
    required this.customerNameCtrl,
    required this.onLookupCustomer,
    required this.onResetCustomer,
    required this.onCheckout,
    this.inModal = false,
  });

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final vm = context.watch<SalesViewModel>();
    final matched = vm.matchedCustomer;
    final status = vm.customerLookupStatus;

    final itemsList = vm.cart.isEmpty
        ? Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Chọn thuốc ở danh sách bên trái để thêm vào giỏ hàng.',
              textAlign: TextAlign.center,
              style: LgText.callout(lg),
            ),
          )
        : ListView.separated(
            shrinkWrap: inModal,
            itemCount: vm.cart.length,
            separatorBuilder: (_, _) => Divider(height: 1, color: lg.hairline),
            itemBuilder: (_, i) {
              final item = vm.cart[i];
              return Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.medicine.medicineName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LgText.headline(lg),
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.close_rounded,
                            size: 16,
                            color: lg.ink3,
                          ),
                          visualDensity: VisualDensity.compact,
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints.tightFor(
                            width: 24,
                            height: 24,
                          ),
                          onPressed: () => vm.removeFromCart(i),
                        ),
                      ],
                    ),
                    Text(
                      'Lô ${item.batch.batchNumber} • ${item.unitPrice.toVnd()}/${item.unitName}',
                      style: LgText.caption(lg),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        _QtyStepper(
                          quantity: item.quantity,
                          onChanged: (q) {
                            final err = vm.updateCartQuantity(i, q);
                            if (err != null) {
                              context.showSnack(err, isError: true);
                            }
                          },
                        ),
                        const Spacer(),
                        Text(
                          item.lineTotal.toVnd(),
                          style: LgText.tabular(lg, weight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );

    return Column(
      mainAxisSize: inModal ? MainAxisSize.min : MainAxisSize.max,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!inModal) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Giỏ hàng (${vm.cart.length})',
                    style: LgText.title3(lg),
                  ),
                ),
                if (vm.cart.isNotEmpty)
                  LgButton(
                    label: 'Xóa hết',
                    variant: LgButtonVariant.dangerGhost,
                    size: LgButtonSize.xs,
                    onPressed: () {
                      vm.clearCart();
                      discountCtrl.clear();
                      customerPhoneCtrl.clear();
                      customerNameCtrl.clear();
                    },
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: lg.hairline),
        ],
        if (inModal) itemsList else Expanded(child: itemsList),
        Divider(height: 1, color: lg.hairline),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Customer Loyalty Lookup
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: CustomTextField(
                      controller: customerPhoneCtrl,
                      label: 'Khách hàng tích điểm (tuỳ chọn)',
                      hint: 'SĐT (vd: 0901234567)',
                      keyboardType: TextInputType.phone,
                      onChanged: (_) => vm.clearCustomerLookupIfEdited(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: customerPhoneCtrl,
                    builder: (_, val, _) => LgButton(
                      label: 'Tra',
                      variant: LgButtonVariant.secondary,
                      size: LgButtonSize.md,
                      loading: status == CustomerLookupStatus.loading,
                      onPressed:
                          val.text.trim().isEmpty ? null : onLookupCustomer,
                    ),
                  ),
                ],
              ),
              if (status == CustomerLookupStatus.found && matched != null) ...[
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: lg.surface2,
                    borderRadius: LgRadius.controlAll,
                    border: Border.all(color: lg.hairline),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${matched.fullName?.isNotEmpty == true ? matched.fullName : matched.phone} · ${matched.totalPoints} điểm',
                              style: LgText.caption(
                                lg,
                                color: lg.ink,
                                weight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                LgBadge(
                                  label: matched.zaloLinked
                                      ? 'Đã liên kết Zalo'
                                      : 'Chưa liên kết Zalo',
                                  tone: matched.zaloLinked
                                      ? LgTone.success
                                      : LgTone.neutral,
                                ),
                                if (!matched.zaloLinked)
                                  LgButton(
                                    label: 'OTP Zalo',
                                    size: LgButtonSize.xs,
                                    variant: LgButtonVariant.secondary,
                                    onPressed: () => showZaloOtpModal(
                                      context,
                                      matched,
                                      onAlreadyLinked: () =>
                                          vm.markMatchedCustomerZaloLinked(
                                        matched.id,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Bỏ chọn khách hàng',
                        icon: Icon(Icons.close_rounded,
                            size: 16, color: lg.ink3),
                        visualDensity: VisualDensity.compact,
                        onPressed: onResetCustomer,
                      ),
                    ],
                  ),
                ),
              ] else if (status == CustomerLookupStatus.notFound) ...[
                const SizedBox(height: 8),
                CustomTextField(
                  controller: customerNameCtrl,
                  label: 'Tên khách hàng (khách mới)',
                  hint: 'Nhập họ tên nếu có',
                ),
                const SizedBox(height: 4),
                Text(
                  'Khách mới — tự tạo tài khoản tích điểm khi lập đơn.',
                  style: LgText.caption(lg),
                ),
              ],
              const SizedBox(height: 12),
              CustomTextField(
                controller: discountCtrl,
                label: 'Giảm giá (đ)',
                hint: '0',
                keyboardType: TextInputType.number,
                onChanged: (v) {
                  vm.setDiscount(double.tryParse(v.trim()) ?? 0);
                },
              ),
              const SizedBox(height: 12),
              _summaryLine('Tạm tính', vm.subtotal.toVnd(), lg),
              _summaryLine('Giảm giá', '-${vm.discountAmount.toVnd()}', lg),
              Divider(height: 14, color: lg.hairline),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Tổng thanh toán', style: LgText.title3(lg)),
                  Text(vm.total.toVnd(), style: LgText.title2(lg)),
                ],
              ),
              const SizedBox(height: 12),
              LgButton(
                label: 'Tạo đơn & Thanh toán',
                icon: Icons.check_rounded,
                size: LgButtonSize.lg,
                fullWidth: true,
                loading: vm.isSubmitting,
                onPressed: vm.cart.isEmpty ? null : onCheckout,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _QtyStepper extends StatelessWidget {
  final int quantity;
  final ValueChanged<int> onChanged;

  const _QtyStepper({required this.quantity, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: lg.surface2,
        borderRadius: LgRadius.controlAll,
        border: Border.all(color: lg.hairlineStrong),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () => onChanged(quantity - 1),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(Icons.remove_rounded, size: 14, color: lg.ink2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Text(
              '$quantity',
              style: LgText.tabular(lg, fontSize: 13, weight: FontWeight.w600),
            ),
          ),
          InkWell(
            onTap: () => onChanged(quantity + 1),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(Icons.add_rounded, size: 14, color: lg.ink2),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _summaryLine(String label, String value, LgColors lg) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: LgText.callout(lg)),
        Text(value, style: LgText.tabular(lg, fontSize: 13, color: lg.ink2)),
      ],
    ),
  );
}
