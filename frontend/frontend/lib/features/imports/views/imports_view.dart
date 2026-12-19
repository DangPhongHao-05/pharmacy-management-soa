import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../models/import_receipt_model.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/extensions/format_extensions.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/status_badge.dart';
import '../viewmodels/imports_viewmodel.dart';

class ImportsView extends StatefulWidget {
  const ImportsView({super.key});

  @override
  State<ImportsView> createState() => _ImportsViewState();
}

class _ImportsViewState extends State<ImportsView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<ImportsViewModel>().loadAll();
    });
  }

  void _showCreateImportDialog(BuildContext context) {
    final vm = context.read<ImportsViewModel>();
    if (vm.suppliers.isEmpty || vm.medicines.isEmpty) {
      context.showSnack('Cần có dữ liệu Nhà cung cấp và Thuốc để lập phiếu',
          isError: true);
      return;
    }

    int supplierId = vm.suppliers.first.id;
    int medicineId = vm.medicines.first.medicineId;
    final batchCtrl = TextEditingController(
      text:
          'LOT-${DateTime.now().year}${DateTime.now().month.toString().padLeft(2, '0')}',
    );
    final qtyCtrl = TextEditingController(text: '100');
    final priceCtrl = TextEditingController(text: '1200');
    DateTime expiryDate = DateTime.now().add(const Duration(days: 365));
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Lập phiếu nhập kho (Nháp)'),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 440,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<int>(
                      initialValue: supplierId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Nhà cung cấp'),
                      items: vm.suppliers
                          .map((s) => DropdownMenuItem(
                                value: s.id,
                                child: Text(
                                  s.name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setLocal(() => supplierId = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: medicineId,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Thuốc nhập'),
                      items: vm.medicines
                          .map((m) => DropdownMenuItem(
                                value: m.medicineId,
                                child: Text(
                                  '${m.medicineName} (${m.baseUnit})',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setLocal(() => medicineId = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: batchCtrl,
                      label: 'Số lô (Batch Number)',
                      validator: (v) =>
                          Validators.requiredField(v, label: 'Số lô'),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Hạn sử dụng'),
                      subtitle: Text(expiryDate.toDdMmYyyy()),
                      trailing: const Icon(Icons.calendar_today_outlined),
                      onTap: () async {
                        final picked = await showDatePicker(
                          context: ctx,
                          initialDate: expiryDate,
                          firstDate: DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 3650)),
                        );
                        if (picked != null) {
                          setLocal(() => expiryDate = picked);
                        }
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: CustomTextField(
                            controller: qtyCtrl,
                            label: 'Số lượng (ĐV cơ sở)',
                            keyboardType: TextInputType.number,
                            validator: (v) => Validators.positiveInt(v),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: CustomTextField(
                            controller: priceCtrl,
                            label: 'Giá nhập (₫)',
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
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                final err = await vm.createImport(
                  supplierId: supplierId,
                  details: [
                    ImportDetailModel(
                      medicineId: medicineId,
                      batchNumber: batchCtrl.text.trim(),
                      expiryDate: expiryDate,
                      quantity: int.parse(qtyCtrl.text.trim()),
                      importPrice: double.parse(priceCtrl.text.trim()),
                    ),
                  ],
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  context.showSnack(
                    err ?? 'Đã lập phiếu nhập nháp',
                    isError: err != null,
                  );
                }
              },
              child: const Text('Tạo phiếu'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ImportsViewModel>();

    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            children: [
              SizedBox(
                height: 56,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  children: [
                    FilterChip(
                      label: const Text('Tất cả'),
                      selected: vm.statusFilter == null,
                      onSelected: (_) => vm.loadAll(clearStatus: true),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('Nháp (PENDING)'),
                      selected: vm.statusFilter == 'PENDING',
                      onSelected: (_) => vm.loadAll(status: 'PENDING'),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('Đã duyệt'),
                      selected: vm.statusFilter == 'CONFIRMED',
                      onSelected: (_) => vm.loadAll(status: 'CONFIRMED'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: vm.isLoading
                    ? const LoadingWidget(message: 'Đang tải phiếu nhập kho...')
                    : vm.errorMessage != null
                        ? EmptyStateWidget(
                            icon: Icons.cloud_off_rounded,
                            title: 'Không kết nối được Core Service',
                            subtitle: vm.errorMessage,
                            action: ElevatedButton.icon(
                              onPressed: () => vm.loadAll(),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Thử lại'),
                            ),
                          )
                        : vm.receipts.isEmpty
                        ? const EmptyStateWidget(
                            icon: Icons.inventory_outlined,
                            title: 'Chưa có phiếu nhập kho',
                          )
                        : RefreshIndicator(
                            onRefresh: () => vm.loadAll(),
                            child: ListView.separated(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
                              itemCount: vm.receipts.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(height: 12),
                              itemBuilder: (context, index) {
                                final r = vm.receipts[index];
                                final isConfirmed = r.status == 'CONFIRMED';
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
                                                'Phiếu nhập #${r.id}',
                                                style: context
                                                    .textTheme.titleMedium
                                                    ?.copyWith(
                                                        fontWeight:
                                                            FontWeight.bold),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            StatusBadge(
                                              label: isConfirmed
                                                  ? 'Đã nhập kho'
                                                  : 'Chờ xác nhận',
                                              color: isConfirmed
                                                  ? AppColors.success
                                                  : AppColors.warning,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          'NCC: ${r.supplierName ?? 'NCC #${r.supplierId}'}',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        Text(
                                          'Ngày tạo: ${r.createdAt.toDdMmYyyyHm()} • Tổng: ${r.totalAmount.toVnd()}',
                                          style: context.textTheme.bodySmall
                                              ?.copyWith(
                                            color: context.colors.onSurface
                                                .withValues(alpha: 0.65),
                                          ),
                                        ),
                                        if (r.details.isNotEmpty) ...[
                                          const Divider(height: 20),
                                          ...r.details.map(
                                            (d) => Padding(
                                              padding: const EdgeInsets.only(
                                                  bottom: 4),
                                              child: Row(
                                                children: [
                                                  Expanded(
                                                    child: Text(
                                                      '• ${d.medicineName ?? 'Thuốc #${d.medicineId}'} (Lô ${d.batchNumber})',
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                  const SizedBox(width: 8),
                                                  Text(
                                                    'x${d.quantity} • ${d.importPrice.toVnd()}',
                                                    style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w500),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                        if (!isConfirmed) ...[
                                          const SizedBox(height: 12),
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: Wrap(
                                              spacing: 8,
                                              runSpacing: 8,
                                              alignment: WrapAlignment.end,
                                              children: [
                                                TextButton(
                                                  onPressed: () async {
                                                    final err = await vm
                                                        .deleteImport(r.id);
                                                    if (context.mounted) {
                                                      context.showSnack(
                                                        err ??
                                                            'Đã xóa phiếu nháp',
                                                        isError: err != null,
                                                      );
                                                    }
                                                  },
                                                  child: const Text('Xóa nháp'),
                                                ),
                                                ElevatedButton.icon(
                                                  onPressed: () async {
                                                    final err = await vm
                                                        .confirmImport(r.id);
                                                    if (context.mounted) {
                                                      context.showSnack(
                                                        err ??
                                                            'Đã xác nhận & cập nhật tồn kho',
                                                        isError: err != null,
                                                      );
                                                    }
                                                  },
                                                  icon: const Icon(
                                                      Icons
                                                          .check_circle_outline,
                                                      size: 18),
                                                  label: const Text(
                                                      'Xác nhận nhập'),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showCreateImportDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Lập phiếu nhập'),
      ),
    );
  }
}
