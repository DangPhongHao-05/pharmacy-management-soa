import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_button.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../models/medicine_model.dart';
import '../../../models/sale_model.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/extensions/format_extensions.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/status_badge.dart';
import '../viewmodels/sales_viewmodel.dart';

class SalesPosView extends StatefulWidget {
  const SalesPosView({super.key});

  @override
  State<SalesPosView> createState() => _SalesPosViewState();
}

class _SalesPosViewState extends State<SalesPosView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchCtrl = TextEditingController();
  String _searchText = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    Future.microtask(() {
      if (mounted) context.read<SalesViewModel>().loadInitial();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickBatchAndAdd(
    BuildContext context,
    MedicineStockSummaryModel medicine,
  ) async {
    final vm = context.read<SalesViewModel>();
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

    BatchDetailModel selectedBatch = batches.first;
    MedicineUnitModel? selectedUnit = units.isNotEmpty ? units.first : null;
    final qtyCtrl = TextEditingController(text: '1');
    final priceCtrl = TextEditingController(
      text: ((medicine.salePrice > 0 ? medicine.salePrice : 5000) *
              (selectedUnit?.conversionToBase ?? 1))
          .toInt()
          .toString(),
    );
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(
            'Thêm: ${medicine.medicineName}',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<BatchDetailModel>(
                      initialValue: selectedBatch,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Chọn lô xuất (FEFO)',
                      ),
                      items: batches
                          .map((b) => DropdownMenuItem(
                                value: b,
                                child: Text(
                                  '${b.batchNumber} • HSD ${b.expiryDate.toDdMmYyyy()} (Tồn: ${b.quantity})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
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
                        decoration:
                            const InputDecoration(labelText: 'Đơn vị bán'),
                        items: units
                            .map((u) => DropdownMenuItem(
                                  value: u,
                                  child: Text(
                                    '${u.unitName} (x${u.conversionToBase} ${medicine.baseUnit})',
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (u) {
                          if (u != null) {
                            setLocal(() {
                              selectedUnit = u;
                              final basePrice = medicine.salePrice > 0
                                  ? medicine.salePrice
                                  : 5000;
                              priceCtrl.text = (basePrice * u.conversionToBase)
                                  .toInt()
                                  .toString();
                            });
                          }
                        },
                      ),
                    ],
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: CustomTextField(
                            controller: qtyCtrl,
                            label: 'Số lượng',
                            keyboardType: TextInputType.number,
                            validator: (v) {
                              final err = Validators.positiveInt(v);
                              if (err != null) return err;
                              final qty = int.parse(v!.trim());
                              final factor =
                                  selectedUnit?.conversionToBase ?? 1;
                              if (qty * factor > selectedBatch.quantity) {
                                return 'Vượt tồn lô (${selectedBatch.quantity})';
                              }
                              return null;
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: CustomTextField(
                            controller: priceCtrl,
                            label: 'Đơn giá (₫)',
                            keyboardType: TextInputType.number,
                            validator: (v) => Validators.nonNegativeNumber(v),
                          ),
                        ),
                      ],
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
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                vm.addToCart(
                  CartItem(
                    medicine: medicine,
                    batch: selectedBatch,
                    unit: selectedUnit,
                    quantity: int.parse(qtyCtrl.text.trim()),
                    unitPrice: double.parse(priceCtrl.text.trim()),
                  ),
                );
                Navigator.pop(ctx);
              },
              child: const Text('Thêm vào giỏ'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _checkout(BuildContext context) async {
    final vm = context.read<SalesViewModel>();
    try {
      final sale = await vm.submitSale();
      if (!context.mounted || sale == null) return;
      context.showSnack('Đã lập phiếu bán #${sale.id}');
      _showPaymentDialog(context, sale);
    } catch (e) {
      if (context.mounted) {
        context.showSnack(
          'Không thể tạo phiếu bán (Kiểm tra Sales Service port 3000): $e',
          isError: true,
        );
      }
    }
  }

  void _showPaymentDialog(BuildContext context, SaleModel sale) {
    final vm = context.read<SalesViewModel>();
    String method = 'CASH';
    final cashCtrl =
        TextEditingController(text: sale.totalPrice.toInt().toString());
    final refCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final cashVal = double.tryParse(cashCtrl.text.trim()) ?? 0;
          final change = (cashVal - sale.totalPrice).clamp(0, double.infinity);

          return AlertDialog(
            title: Text('Thanh toán phiếu #${sale.id}'),
            content: Form(
              key: formKey,
              child: SizedBox(
                width: 400,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Tổng cần thu: ${sale.totalPrice.toVnd()}',
                        style: context.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Tiền mặt'),
                            selected: method == 'CASH',
                            onSelected: (_) =>
                                setLocal(() => method = 'CASH'),
                          ),
                          ChoiceChip(
                            label: const Text('Chuyển khoản'),
                            selected: method == 'TRANSFER',
                            onSelected: (_) =>
                                setLocal(() => method = 'TRANSFER'),
                          ),
                          ChoiceChip(
                            label: const Text('Thẻ'),
                            selected: method == 'CARD',
                            onSelected: (_) =>
                                setLocal(() => method = 'CARD'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (method == 'CASH') ...[
                        CustomTextField(
                          controller: cashCtrl,
                          label: 'Tiền khách đưa (₫)',
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setLocal(() {}),
                          validator: (v) {
                            final val = double.tryParse(v?.trim() ?? '');
                            if (val == null || val < sale.totalPrice) {
                              return 'Phải >= ${sale.totalPrice.toVnd()}';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tiền thối lại: ${change.toVnd()}',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ] else
                        CustomTextField(
                          controller: refCtrl,
                          label: 'Mã giao dịch (Transaction Ref)',
                          validator: (v) =>
                              Validators.requiredField(v, label: 'Mã giao dịch'),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Để sau'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (!formKey.currentState!.validate()) return;
                  final err = await vm.paySale(
                    saleId: sale.id,
                    method: method,
                    amount: sale.totalPrice,
                    cashReceived: method == 'CASH'
                        ? double.parse(cashCtrl.text.trim())
                        : null,
                    transactionReference:
                        method != 'CASH' ? refCtrl.text.trim() : null,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    if (err != null) {
                      context.showSnack(err, isError: true);
                    } else {
                      context.showSnack('Thanh toán thành công!');
                      _showInvoiceDialog(context, sale.id);
                    }
                  }
                },
                child: const Text('Xác nhận thu tiền'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showInvoiceDialog(BuildContext context, int saleId) async {
    final invoice = await context.read<SalesViewModel>().getInvoice(saleId);
    if (!context.mounted) return;

    final lines = invoice['lines'] as List<dynamic>? ?? [];
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.receipt_long_rounded, color: AppColors.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Hóa đơn ${invoice['invoiceNumber'] ?? '#$saleId'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('NHÀ THUỐC GPP AN TÂM',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                Text('Mã phiếu bán: #$saleId'),
                const Divider(height: 20),
                ...lines.map((line) {
                  final m = line as Map<String, dynamic>;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            '${m['medicineName'] ?? 'Thuốc'} (${m['unitName'] ?? ''}) x${m['quantity']}',
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          ((m['lineTotal'] as num?)?.toDouble() ?? 0).toVnd(),
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  );
                }),
                const Divider(height: 20),
                _InvoiceRow(
                  label: 'Tạm tính',
                  value:
                      ((invoice['subtotal'] as num?)?.toDouble() ?? 0).toVnd(),
                ),
                _InvoiceRow(
                  label: 'Giảm giá',
                  value: ((invoice['discountAmount'] as num?)?.toDouble() ?? 0)
                      .toVnd(),
                ),
                _InvoiceRow(
                  label: 'Tổng thanh toán',
                  value: ((invoice['totalAmount'] as num?)?.toDouble() ?? 0)
                      .toVnd(),
                  bold: true,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Đóng'),
          ),
          ElevatedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              context.showSnack('Đã gửi lệnh in hóa đơn');
            },
            icon: const Icon(Icons.print_outlined, size: 18),
            label: const Text('In hóa đơn'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<SalesViewModel>();
    final filteredMedicines = vm.medicines
        .where((m) =>
            m.availableQuantity > 0 &&
            (_searchText.isEmpty ||
                m.medicineName
                    .toLowerCase()
                    .contains(_searchText.toLowerCase())))
        .toList();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1400),
        child: Column(
          children: [
            Material(
              color: context.theme.appBarTheme.backgroundColor,
              child: TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(text: 'Bán hàng (POS)'),
                  Tab(text: 'Lịch sử đơn bán'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  vm.isLoading
                      ? const LoadingWidget(
                          message: 'Đang tải danh mục bán hàng...')
                      : vm.errorMessage != null
                          ? EmptyStateWidget(
                              icon: Icons.cloud_off_rounded,
                              title: 'Không kết nối được backend',
                              subtitle: vm.errorMessage,
                              action: ElevatedButton.icon(
                                onPressed: vm.loadInitial,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Thử lại'),
                              ),
                            )
                          : context.isWide
                          ? Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: _buildCatalogPane(filteredMedicines),
                                ),
                                const VerticalDivider(width: 1),
                                Expanded(
                                  flex: 2,
                                  child: _buildCartPane(context, vm),
                                ),
                              ],
                            )
                          : Column(
                              children: [
                                Expanded(
                                  child: _buildCatalogPane(filteredMedicines),
                                ),
                                _buildMobileCartBar(context, vm),
                              ],
                            ),
                  vm.salesHistory.isEmpty
                      ? const EmptyStateWidget(
                          icon: Icons.receipt_outlined,
                          title: 'Chưa có đơn bán nào',
                        )
                      : RefreshIndicator(
                          onRefresh: vm.loadInitial,
                          child: ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: vm.salesHistory.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final s = vm.salesHistory[index];
                              final isPaid = s.paymentStatus == 'PAID';
                              final isCancelled = s.status == 'CANCELLED';
                              final statusColor = isCancelled
                                  ? AppColors.error
                                  : isPaid
                                      ? AppColors.success
                                      : AppColors.warning;
                              return Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              'Đơn #${s.id} • ${s.invoice?.invoiceNumber ?? ''}',
                                              style: const TextStyle(
                                                  fontWeight: FontWeight.bold),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          StatusBadge(
                                            label: isCancelled
                                                ? 'Đã hủy'
                                                : isPaid
                                                    ? 'Đã thanh toán'
                                                    : 'Chờ thanh toán',
                                            color: statusColor,
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Tổng: ${s.totalPrice.toVnd()} • ${s.createdAt.toDdMmYyyyHm()}',
                                      ),
                                      const SizedBox(height: 10),
                                      Align(
                                        alignment: Alignment.centerRight,
                                        child: Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          alignment: WrapAlignment.end,
                                          children: [
                                            TextButton.icon(
                                              onPressed: () =>
                                                  _showInvoiceDialog(
                                                      context, s.id),
                                              icon: const Icon(
                                                  Icons.receipt_long_outlined,
                                                  size: 18),
                                              label: const Text('Hóa đơn'),
                                            ),
                                            if (!isPaid && !isCancelled) ...[
                                              TextButton(
                                                onPressed: () async {
                                                  final err = await vm
                                                      .cancelSale(s.id);
                                                  if (context.mounted) {
                                                    context.showSnack(
                                                      err ??
                                                          'Đã hủy đơn #${s.id}',
                                                      isError: err != null,
                                                    );
                                                  }
                                                },
                                                child: const Text('Hủy đơn'),
                                              ),
                                              ElevatedButton(
                                                onPressed: () =>
                                                    _showPaymentDialog(
                                                        context, s),
                                                child: const Text('Thu tiền'),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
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

  Widget _buildCatalogPane(List<MedicineStockSummaryModel> items) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchCtrl,
            decoration: const InputDecoration(
              hintText: 'Tìm thuốc để bán...',
              prefixIcon: Icon(Icons.search_rounded),
            ),
            onChanged: (v) => setState(() => _searchText = v),
          ),
        ),
        Expanded(
          child: items.isEmpty
              ? const EmptyStateWidget(
                  icon: Icons.medication_outlined,
                  title: 'Không có thuốc khả dụng',
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final m = items[index];
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.medicineName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Khả dụng: ${m.availableQuantity} ${m.baseUnit} • ${m.salePrice.toVnd()}',
                                    style: context.textTheme.bodySmall,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.tonalIcon(
                              onPressed: () => _pickBatchAndAdd(context, m),
                              icon: const Icon(Icons.add_shopping_cart_rounded,
                                  size: 18),
                              label: const Text('Chọn'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildCartPane(BuildContext context, SalesViewModel vm) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.shopping_cart_outlined,
                  color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Giỏ hàng (${vm.cart.length})',
                  style: context.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              if (vm.cart.isNotEmpty)
                TextButton(
                  onPressed: vm.clearCart,
                  child: const Text('Xóa hết'),
                ),
            ],
          ),
          const Divider(),
          Expanded(
            child: vm.cart.isEmpty
                ? const EmptyStateWidget(
                    icon: Icons.shopping_bag_outlined,
                    title: 'Chưa chọn thuốc nào',
                  )
                : ListView.separated(
                    itemCount: vm.cart.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (_, index) {
                      final item = vm.cart[index];
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.medicine.medicineName,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Lô ${item.batch.batchNumber} • ${item.quantity} ${item.unitName} x ${item.unitPrice.toVnd()}',
                                    style: context.textTheme.bodySmall,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              item.lineTotal.toVnd(),
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 18),
                              onPressed: () => vm.removeFromCart(index),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const Divider(),
          _InvoiceRow(label: 'Tạm tính', value: vm.subtotal.toVnd()),
          _InvoiceRow(
            label: 'Tổng thanh toán',
            value: vm.total.toVnd(),
            bold: true,
          ),
          const SizedBox(height: 12),
          CustomButton(
            label: 'Tạo phiếu & Thanh toán',
            icon: Icons.point_of_sale_rounded,
            isLoading: vm.isSubmitting,
            onPressed: vm.cart.isEmpty ? null : () => _checkout(context),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileCartBar(BuildContext context, SalesViewModel vm) {
    if (vm.cart.isEmpty) return const SizedBox.shrink();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.theme.cardTheme.color,
        border: Border(top: BorderSide(color: context.theme.dividerColor)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('${vm.cart.length} sản phẩm trong giỏ'),
                Text(
                  vm.total.toVnd(),
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ElevatedButton(
            onPressed: () {
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                builder: (_) => SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.72,
                  child: _buildCartPane(context, vm),
                ),
              );
            },
            child: const Text('Xem giỏ & Thu tiền'),
          ),
        ],
      ),
    );
  }
}

class _InvoiceRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;

  const _InvoiceRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? context.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.primary,
          )
        : context.textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: style),
          Text(value, style: style),
        ],
      ),
    );
  }
}
