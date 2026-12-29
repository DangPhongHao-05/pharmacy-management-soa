import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/lg_tokens.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../models/import_receipt_model.dart';
import '../../../models/medicine_model.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/extensions/format_extensions.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/lg/lg_widgets.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../viewmodels/imports_viewmodel.dart';

class _DraftLine {
  int medicineId;
  String unitName;
  int conversionFactor = 1;
  final TextEditingController batchCtrl;
  final TextEditingController qtyCtrl;
  final TextEditingController priceCtrl;
  DateTime expiryDate;

  _DraftLine({
    required this.medicineId,
    required this.unitName,
    required String batchNumber,
    required String qty,
    required String price,
    required this.expiryDate,
  })  : batchCtrl = TextEditingController(text: batchNumber),
        qtyCtrl = TextEditingController(text: qty),
        priceCtrl = TextEditingController(text: price);

  double get lineTotal {
    final q = int.tryParse(qtyCtrl.text.trim()) ?? 0;
    final p = double.tryParse(priceCtrl.text.trim()) ?? 0;
    return q * p;
  }

  void dispose() {
    batchCtrl.dispose();
    qtyCtrl.dispose();
    priceCtrl.dispose();
  }
}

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

  MedicineCatalogModel? _findMed(ImportsViewModel vm, int id) {
    for (final m in vm.medicines) {
      if (m.id == id) return m;
    }
    return null;
  }

  Future<void> _showReceiptFormModal(
    BuildContext context, {
    ImportReceiptModel? existing,
  }) async {
    final vm = context.read<ImportsViewModel>();
    final lg = LgColors.of(context);

    if (vm.suppliers.isEmpty || vm.medicines.isEmpty) {
      context.showSnack(
        'Cần có dữ liệu Nhà cung cấp và Thuốc để lập phiếu nhập.',
        isError: true,
      );
      return;
    }

    int supplierId = existing?.supplierId ?? vm.suppliers.first.id;
    final defaultBatch =
        'LOT-${DateTime.now().year}${DateTime.now().month.toString().padLeft(2, '0')}';

    final lines = <_DraftLine>[
      if (existing != null && existing.details.isNotEmpty)
        ...existing.details.map((d) {
          final med = _findMed(vm, d.medicineId);
          return _DraftLine(
            medicineId: d.medicineId,
            unitName: med?.baseUnit ?? '',
            batchNumber: d.batchNumber,
            qty: '${d.quantity}',
            price: d.importPrice.toInt().toString(),
            expiryDate: d.expiryDate,
          );
        })
      else
        _DraftLine(
          medicineId: vm.medicines.first.id,
          unitName: vm.medicines.first.baseUnit,
          batchNumber: defaultBatch,
          qty: '100',
          price: '1200',
          expiryDate: DateTime.now().add(const Duration(days: 365)),
        ),
    ];

    final formKey = GlobalKey<FormState>();
    for (final l in lines) {
      vm.loadUnitsForMedicine(l.medicineId);
    }

    await showLgModal(
      context: context,
      title: existing == null
          ? 'Lập phiếu nhập kho (Nháp)'
          : 'Chỉnh sửa phiếu nhập #${existing.id}',
      subtitle:
          'Hỗ trợ thêm nhiều dòng thuốc và tự quy đổi về đơn vị gốc khi lưu.',
      icon: Icons.move_to_inbox_outlined,
      maxWidth: 760,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final grandTotal = lines.fold<double>(0, (s, l) => s + l.lineTotal);
          return Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: vm.suppliers.any((s) => s.id == supplierId)
                      ? supplierId
                      : vm.suppliers.first.id,
                  isExpanded: true,
                  decoration:
                      const InputDecoration(labelText: 'Nhà cung cấp *'),
                  items: vm.suppliers
                      .map(
                        (s) => DropdownMenuItem(
                          value: s.id,
                          child: Text(s.name, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => supplierId = v);
                  },
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Chi tiết thuốc nhập (${lines.length})',
                        style: LgText.headline(lg),
                      ),
                    ),
                    LgButton(
                      label: 'Thêm dòng',
                      icon: Icons.add_rounded,
                      size: LgButtonSize.xs,
                      variant: LgButtonVariant.secondary,
                      onPressed: () {
                        final firstMed = vm.medicines.first;
                        vm.loadUnitsForMedicine(firstMed.id).then((_) {
                          if (ctx.mounted) setLocal(() {});
                        });
                        setLocal(() {
                          lines.add(
                            _DraftLine(
                              medicineId: firstMed.id,
                              unitName: firstMed.baseUnit,
                              batchNumber: '$defaultBatch-${lines.length + 1}',
                              qty: '50',
                              price: '1000',
                              expiryDate: DateTime.now()
                                  .add(const Duration(days: 365)),
                            ),
                          );
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                for (int i = 0; i < lines.length; i++) ...[
                  Builder(
                    builder: (_) {
                      final line = lines[i];
                      final med = _findMed(vm, line.medicineId);
                      final baseUnit = med?.baseUnit ?? '';
                      final convUnits = vm.unitsByMed[line.medicineId] ?? const [];
                      final unitOptions = <(String value, String label, int factor)>[
                        (
                          baseUnit,
                          '${baseUnit.isNotEmpty ? baseUnit : 'Đơn vị gốc'} (Đơn vị gốc)',
                          1,
                        ),
                        ...convUnits
                            .where(
                              (u) =>
                                  u.unitName.toLowerCase() !=
                                  baseUnit.toLowerCase(),
                            )
                            .map(
                              (u) => (
                                u.unitName,
                                '${u.unitName} (x${u.conversionToBase} $baseUnit)',
                                u.conversionToBase,
                              ),
                            ),
                      ];
                      final displayUnit =
                          line.unitName.isNotEmpty ? line.unitName : baseUnit;
                      final validUnitValue = unitOptions
                              .any((o) => o.$1 == displayUnit)
                          ? displayUnit
                          : unitOptions.first.$1;
                      final qtyNum = int.tryParse(line.qtyCtrl.text.trim()) ?? 0;
                      final priceNum =
                          double.tryParse(line.priceCtrl.text.trim()) ?? 0;
                      final baseQty = qtyNum * line.conversionFactor;
                      final basePrice = line.conversionFactor > 1
                          ? ((priceNum / line.conversionFactor) * 100).round() /
                              100
                          : priceNum;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: lg.surface2,
                          borderRadius: LgRadius.cardAll,
                          border: Border.all(color: lg.hairline),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                LgBadge(
                                  label: 'Dòng #${i + 1}',
                                  dot: false,
                                ),
                                if (med != null) ...[
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      med.name,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: LgText.caption(lg),
                                    ),
                                  ),
                                ] else
                                  const Spacer(),
                                Text(
                                  line.lineTotal.toVnd(),
                                  style: LgText.tabular(
                                    lg,
                                    fontSize: 13,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                                if (lines.length > 1) ...[
                                  const SizedBox(width: 4),
                                  IconButton(
                                    tooltip: 'Xóa dòng',
                                    icon: Icon(Icons.delete_outline_rounded,
                                        size: 18, color: lg.dangerText),
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () {
                                      setLocal(() {
                                        lines[i].dispose();
                                        lines.removeAt(i);
                                      });
                                    },
                                  ),
                                ],
                              ],
                            ),
                            Divider(height: 16, color: lg.hairline),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                SizedBox(
                                  width: 280,
                                  child: DropdownButtonFormField<int>(
                                    initialValue: vm.medicines
                                            .any((m) => m.id == line.medicineId)
                                        ? line.medicineId
                                        : vm.medicines.first.id,
                                    isExpanded: true,
                                    decoration:
                                        const InputDecoration(labelText: 'Thuốc'),
                                    items: vm.medicines
                                        .map(
                                          (m) => DropdownMenuItem(
                                            value: m.id,
                                            child: Text(
                                              '${m.name} (${m.baseUnit})',
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (v) {
                                      if (v == null) return;
                                      final nextMed = _findMed(vm, v);
                                      vm.loadUnitsForMedicine(v).then((_) {
                                        if (ctx.mounted) setLocal(() {});
                                      });
                                      setLocal(() {
                                        line.medicineId = v;
                                        line.unitName = nextMed?.baseUnit ?? '';
                                        line.conversionFactor = 1;
                                      });
                                    },
                                  ),
                                ),
                                SizedBox(
                                  width: 210,
                                  child: DropdownButtonFormField<String>(
                                    key: ValueKey(
                                      'unit-$i-${line.medicineId}-$validUnitValue-${unitOptions.length}',
                                    ),
                                    initialValue: validUnitValue,
                                    isExpanded: true,
                                    decoration: const InputDecoration(
                                      labelText: 'Đơn vị nhập',
                                    ),
                                    items: unitOptions
                                        .map(
                                          (o) => DropdownMenuItem(
                                            value: o.$1,
                                            child: Text(
                                              o.$2,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (val) {
                                      if (val == null) return;
                                      final matched = unitOptions
                                          .firstWhere((o) => o.$1 == val);
                                      setLocal(() {
                                        line.unitName = matched.$1;
                                        line.conversionFactor = matched.$3;
                                      });
                                    },
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                SizedBox(
                                  width: 150,
                                  child: CustomTextField(
                                    controller: line.batchCtrl,
                                    label: 'Số lô *',
                                    validator: Validators.requiredField,
                                  ),
                                ),
                                SizedBox(
                                  width: 135,
                                  child: CustomTextField(
                                    controller: line.qtyCtrl,
                                    label: displayUnit.isNotEmpty
                                        ? 'Số lượng ($displayUnit) *'
                                        : 'Số lượng *',
                                    keyboardType: TextInputType.number,
                                    validator: Validators.positiveInt,
                                    onChanged: (_) => setLocal(() {}),
                                  ),
                                ),
                                SizedBox(
                                  width: 155,
                                  child: CustomTextField(
                                    controller: line.priceCtrl,
                                    label: displayUnit.isNotEmpty
                                        ? 'Giá nhập / $displayUnit (đ) *'
                                        : 'Giá nhập (đ) *',
                                    keyboardType: TextInputType.number,
                                    validator: Validators.positiveNumber,
                                    onChanged: (_) => setLocal(() {}),
                                  ),
                                ),
                                LgButton(
                                  label:
                                      'HSD: ${line.expiryDate.toDdMmYyyy()}',
                                  icon: Icons.event_outlined,
                                  variant: LgButtonVariant.secondary,
                                  size: LgButtonSize.md,
                                  onPressed: () async {
                                    final picked = await showDatePicker(
                                      context: ctx,
                                      initialDate: line.expiryDate,
                                      firstDate: DateTime.now(),
                                      lastDate: DateTime.now()
                                          .add(const Duration(days: 3650)),
                                    );
                                    if (picked != null) {
                                      setLocal(() => line.expiryDate = picked);
                                    }
                                  },
                                ),
                              ],
                            ),
                            if (line.conversionFactor > 1 &&
                                baseUnit.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: lg.accent.withValues(alpha: 0.08),
                                  borderRadius: LgRadius.controlAll,
                                  border: Border.all(
                                    color: lg.accent.withValues(alpha: 0.25),
                                  ),
                                ),
                                child: Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  spacing: 12,
                                  children: [
                                    Text(
                                      'Quy đổi nhập kho: $baseQty $baseUnit',
                                      style: LgText.caption(
                                        lg,
                                        color: lg.accentStrong,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      'Đơn giá gốc: ${basePrice.toVnd()}/$baseUnit',
                                      style: LgText.caption(
                                        lg,
                                        color: lg.accentStrong,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
                ],
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Tổng giá trị phiếu nhập', style: LgText.title3(lg)),
                    Text(grandTotal.toVnd(), style: LgText.title2(lg)),
                  ],
                ),
              ],
            ),
          );
        },
      ),
      footerBuilder: (ctx) => [
        LgButton(
          label: 'Hủy',
          variant: LgButtonVariant.secondary,
          onPressed: () => Navigator.pop(ctx),
        ),
        LgButton(
          label: existing == null ? 'Lưu phiếu nháp' : 'Cập nhật phiếu',
          onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            final details = lines.map((l) {
              final qty = int.parse(l.qtyCtrl.text.trim());
              final price = double.parse(l.priceCtrl.text.trim());
              final factor = l.conversionFactor > 0 ? l.conversionFactor : 1;
              return ImportDetailModel(
                medicineId: l.medicineId,
                batchNumber: l.batchCtrl.text.trim(),
                expiryDate: l.expiryDate,
                quantity: qty * factor,
                importPrice: factor > 1
                    ? ((price / factor) * 100).round() / 100
                    : price,
              );
            }).toList();

            final err = existing == null
                ? await vm.createImport(
                    supplierId: supplierId,
                    details: details,
                  )
                : await vm.updateImport(
                    id: existing.id,
                    supplierId: supplierId,
                    details: details,
                  );
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) {
              context.showSnack(
                err ??
                    (existing == null
                        ? 'Đã lập phiếu nhập kho nháp'
                        : 'Đã cập nhật phiếu nhập #${existing.id}'),
                isError: err != null,
              );
            }
          },
        ),
      ],
    );

    for (final l in lines) {
      l.dispose();
    }
  }

  Future<void> _showReceiptDetailModal(
    BuildContext context,
    int id,
    bool isManager,
  ) async {
    final vm = context.read<ImportsViewModel>();
    final lg = LgColors.of(context);
    ImportReceiptModel receipt;
    try {
      receipt = await vm.getReceiptDetail(id);
    } catch (e) {
      if (context.mounted) {
        context.showSnack('Không tải được chi tiết phiếu: $e', isError: true);
      }
      return;
    }
    if (!context.mounted) return;
    final isPending = receipt.status == 'PENDING';

    await showLgModal(
      context: context,
      title: 'Chi tiết phiếu nhập #${receipt.id}',
      subtitle:
          '${receipt.supplierName ?? 'NCC #${receipt.supplierId}'} • ${receipt.createdAt.toDateTimeShort()}',
      icon: Icons.description_outlined,
      maxWidth: 640,
      builder: (ctx) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: LgBadge(
              label: isPending ? 'Nháp (Chờ duyệt)' : 'Đã xác nhận',
              tone: isPending ? LgTone.warning : LgTone.success,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: lg.hairline),
              borderRadius: LgRadius.cardAll,
            ),
            child: LgDataTable<ImportDetailModel>(
              minWidth: 500,
              compact: true,
              rows: receipt.details,
              columns: [
                LgTableColumn(
                  header: 'Thuốc',
                  flex: 2,
                  cell: (_, d) => Text(
                    d.medicineName ?? 'Thuốc #${d.medicineId}',
                    style: LgText.headline(lg),
                  ),
                ),
                LgTableColumn(
                  header: 'Số Lô',
                  width: 110,
                  cell: (_, d) => Text(d.batchNumber, style: LgText.callout(lg)),
                ),
                LgTableColumn(
                  header: 'HSD',
                  width: 100,
                  cell: (_, d) =>
                      Text(d.expiryDate.toDdMmYyyy(), style: LgText.callout(lg)),
                ),
                LgTableColumn(
                  header: 'SL',
                  width: 60,
                  align: TextAlign.end,
                  cell: (_, d) =>
                      Text('${d.quantity}', style: LgText.tabular(lg)),
                ),
                LgTableColumn(
                  header: 'Giá Nhập',
                  width: 110,
                  align: TextAlign.end,
                  cell: (_, d) =>
                      Text(d.importPrice.toVnd(), style: LgText.tabular(lg)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Tổng tiền', style: LgText.title3(lg)),
              Text(receipt.totalAmount.toVnd(), style: LgText.title2(lg)),
            ],
          ),
        ],
      ),
      footerBuilder: (ctx) => [
        if (isPending) ...[
          if (isManager)
            LgButton(
              label: 'Xóa nháp',
              variant: LgButtonVariant.dangerGhost,
              onPressed: () async {
                final ok = await showLgConfirmDialog(
                  context: context,
                  title: 'Xóa phiếu nhập #${receipt.id}',
                  message: 'Bạn chắc chắn muốn xóa phiếu nhập nháp này?',
                  confirmLabel: 'Xóa',
                  destructive: true,
                );
                if (!ok) return;
                final err = await vm.deleteImport(receipt.id);
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  context.showSnack(
                    err ?? 'Đã xóa phiếu nháp #${receipt.id}',
                    isError: err != null,
                  );
                }
              },
            ),
          LgButton(
            label: 'Chỉnh sửa',
            variant: LgButtonVariant.secondary,
            onPressed: () {
              Navigator.pop(ctx);
              _showReceiptFormModal(context, existing: receipt);
            },
          ),
          if (isManager)
            LgButton(
              label: 'Xác nhận nhập kho',
              onPressed: () async {
                final ok = await showLgConfirmDialog(
                  context: context,
                  title: 'Xác nhận nhập kho #${receipt.id}',
                  message:
                      'Số lượng thuốc sẽ được cộng vào tồn kho theo từng lô và không thể chỉnh sửa sau đó.',
                  confirmLabel: 'Xác nhận',
                );
                if (!ok) return;
                final err = await vm.confirmImport(receipt.id);
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  context.showSnack(
                    err ?? 'Đã xác nhận phiếu nhập #${receipt.id}',
                    isError: err != null,
                  );
                }
              },
            ),
        ] else
          LgButton(
            label: 'Đóng',
            variant: LgButtonVariant.primary,
            onPressed: () => Navigator.pop(ctx),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final vm = context.watch<ImportsViewModel>();
    final isManager = context.watch<AuthViewModel>().isManager;
    final pad = LgSpacing.pagePad(context);

    if (vm.isLoading && vm.receipts.isEmpty) {
      return const LoadingWidget(message: 'Đang tải phiếu nhập kho...');
    }

    if (vm.errorMessage != null && vm.receipts.isEmpty) {
      return EmptyStateWidget(
        icon: Icons.cloud_off_rounded,
        title: 'Không tải được phiếu nhập kho',
        subtitle: vm.errorMessage,
        action: LgButton(
          label: 'Thử lại',
          icon: Icons.refresh_rounded,
          onPressed: vm.loadAll,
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
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  LgSegmentedControl<String>(
                    items: const [
                      ('', 'Tất cả'),
                      ('PENDING', 'Chờ duyệt'),
                      ('CONFIRMED', 'Đã xác nhận'),
                    ],
                    value: vm.statusFilter ?? '',
                    onChanged: (v) => vm.loadAll(
                      status: v,
                      clearStatus: v.isEmpty,
                    ),
                  ),
                  SizedBox(
                    width: 210,
                    child: DropdownButtonFormField<int?>(
                      initialValue: vm.supplierFilter,
                      isExpanded: true,
                      decoration:
                          const InputDecoration(labelText: 'Nhà cung cấp'),
                      items: [
                        const DropdownMenuItem<int?>(
                          value: null,
                          child: Text('Tất cả NCC'),
                        ),
                        ...vm.suppliers.map(
                          (s) => DropdownMenuItem<int?>(
                            value: s.id,
                            child: Text(s.name, overflow: TextOverflow.ellipsis),
                          ),
                        ),
                      ],
                      onChanged: (v) => vm.loadAll(
                        supplierId: v,
                        clearSupplier: v == null,
                      ),
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LgButton(
                    label: 'Làm mới',
                    icon: Icons.refresh_rounded,
                    variant: LgButtonVariant.secondary,
                    onPressed: vm.loadAll,
                  ),
                  const SizedBox(width: 8),
                  LgButton(
                    label: 'Lập phiếu nhập',
                    icon: Icons.add_rounded,
                    onPressed: () => _showReceiptFormModal(context),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: LgCard(
              padded: false,
              child: SingleChildScrollView(
                child: LgDataTable<ImportReceiptModel>(
                  minWidth: 740,
                  rows: vm.receipts,
                  onRowTap: (r) =>
                      _showReceiptDetailModal(context, r.id, isManager),
                  emptyWidget: const Padding(
                    padding: EdgeInsets.all(32),
                    child: EmptyStateWidget(
                      icon: Icons.move_to_inbox_outlined,
                      title: 'Chưa có phiếu nhập kho nào',
                    ),
                  ),
                  columns: [
                    LgTableColumn(
                      header: 'Mã Phiếu',
                      width: 96,
                      cell: (_, r) => Text(
                        '#${r.id}',
                        style: LgText.tabular(lg, weight: FontWeight.w600),
                      ),
                    ),
                    LgTableColumn(
                      header: 'Nhà Cung Cấp',
                      flex: 2,
                      cell: (_, r) => Text(
                        r.supplierName ?? 'NCC #${r.supplierId}',
                        style: LgText.headline(lg),
                      ),
                    ),
                    LgTableColumn(
                      header: 'Ngày Lập',
                      width: 145,
                      cell: (_, r) => Text(
                        r.createdAt.toDateTimeShort(),
                        style: LgText.callout(lg),
                      ),
                    ),
                    LgTableColumn(
                      header: 'Số Dòng',
                      width: 86,
                      align: TextAlign.end,
                      cell: (_, r) => Text(
                        '${r.details.length}',
                        style: LgText.tabular(lg),
                      ),
                    ),
                    LgTableColumn(
                      header: 'Trạng Thái',
                      width: 130,
                      cell: (_, r) => LgBadge(
                        label:
                            r.status == 'PENDING' ? 'Chờ duyệt' : 'Đã xác nhận',
                        tone: r.status == 'PENDING'
                            ? LgTone.warning
                            : LgTone.success,
                      ),
                    ),
                    LgTableColumn(
                      header: 'Tổng Tiền',
                      width: 130,
                      align: TextAlign.end,
                      cell: (_, r) => Text(
                        r.totalAmount.toVnd(),
                        style: LgText.tabular(lg, weight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
