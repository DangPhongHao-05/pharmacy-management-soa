import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../models/medicine_model.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/extensions/format_extensions.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/status_badge.dart';
import '../viewmodels/medicines_viewmodel.dart';

class MedicinesView extends StatefulWidget {
  const MedicinesView({super.key});

  @override
  State<MedicinesView> createState() => _MedicinesViewState();
}

class _MedicinesViewState extends State<MedicinesView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    Future.microtask(() {
      if (mounted) context.read<MedicinesViewModel>().loadInitial();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  void _showBatchesSheet(
    BuildContext context,
    MedicineStockSummaryModel medicine,
  ) {
    final vm = context.read<MedicinesViewModel>();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        maxChildSize: 0.92,
        minChildSize: 0.4,
        expand: false,
        builder: (_, scrollCtrl) => FutureBuilder<List<BatchDetailModel>>(
          future: vm.loadBatches(medicine.medicineId),
          builder: (ctx, snapshot) {
            return Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              medicine.medicineName,
                              style: context.textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              'Đơn vị cơ sở: ${medicine.baseUnit} • Khả dụng: ${medicine.availableQuantity}',
                              style: context.textTheme.bodyMedium?.copyWith(
                                color: context.colors.onSurface
                                    .withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const Divider(height: 24),
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const Expanded(child: LoadingWidget())
                  else if (snapshot.hasError)
                    Expanded(
                      child: EmptyStateWidget(
                        icon: Icons.error_outline_rounded,
                        title: 'Không tải được danh sách lô',
                        subtitle: snapshot.error.toString(),
                      ),
                    )
                  else if (!snapshot.hasData || snapshot.data!.isEmpty)
                    const Expanded(
                      child: EmptyStateWidget(
                        icon: Icons.inventory_2_outlined,
                        title: 'Chưa có lô thuốc nào',
                      ),
                    )
                  else
                    Expanded(
                      child: ListView.separated(
                        controller: scrollCtrl,
                        itemCount: snapshot.data!.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (_, idx) {
                          final batch = snapshot.data![idx];
                          final isExpiring =
                              !batch.isExpired && batch.daysUntilExpiry <= 30;
                          final color = batch.isExpired
                              ? AppColors.error
                              : isExpiring
                                  ? AppColors.warning
                                  : AppColors.success;

                          return Card(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Row(
                                children: [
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
                                              'Lô: ${batch.batchNumber}',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            StatusBadge(
                                              label: batch.isExpired
                                                  ? 'Hết hạn'
                                                  : isExpiring
                                                      ? 'Còn ${batch.daysUntilExpiry} ngày'
                                                      : 'Còn hạn',
                                              color: color,
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'HSD: ${batch.expiryDate.toDdMmYyyy()} • Tồn: ${batch.quantity} ${medicine.baseUnit}',
                                          style: context.textTheme.bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (action) {
                                      Navigator.pop(ctx);
                                      _showAdjustDialog(
                                        context,
                                        medicine,
                                        batch,
                                        action,
                                      );
                                    },
                                    itemBuilder: (_) => const [
                                      PopupMenuItem(
                                        value: 'ADJUST',
                                        child: Text('Điều chỉnh kiểm kê (ADJUST)'),
                                      ),
                                      PopupMenuItem(
                                        value: 'RECALL',
                                        child: Text('Thu hồi / Hủy lô (RECALL)'),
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
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  void _showUnitConversionsSheet(
    BuildContext context,
    MedicineStockSummaryModel medicine,
  ) {
    final vm = context.read<MedicinesViewModel>();
    final convertQtyCtrl = TextEditingController(text: '1');
    String? selectedConvertUnit;
    UnitConversionResultModel? convertResult;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => DraggableScrollableSheet(
          initialChildSize: 0.78,
          maxChildSize: 0.94,
          minChildSize: 0.45,
          expand: false,
          builder: (_, scrollCtrl) => FutureBuilder<List<MedicineUnitModel>>(
            future: vm.loadUnitConversions(medicine.medicineId),
            builder: (ctx, snapshot) {
              final units = snapshot.data ?? [];
              if (selectedConvertUnit == null && units.isNotEmpty) {
                selectedConvertUnit = units.first.unitName;
              }

              return Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Quy đổi đơn vị: ${medicine.medicineName}',
                                style: context.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                'Đơn vị cơ sở: ${medicine.baseUnit}',
                                style: context.textTheme.bodySmall?.copyWith(
                                  color: context.colors.onSurface
                                      .withValues(alpha: 0.65),
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton.tonalIcon(
                          onPressed: () async {
                            await _showUnitFormDialog(context, medicine);
                            setLocal(() {});
                          },
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('Thêm'),
                        ),
                        const SizedBox(width: 4),
                        IconButton(
                          onPressed: () => Navigator.pop(ctx),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const Expanded(child: LoadingWidget())
                    else if (snapshot.hasError)
                      Expanded(
                        child: EmptyStateWidget(
                          icon: Icons.error_outline_rounded,
                          title: 'Không tải được đơn vị quy đổi',
                          subtitle: snapshot.error.toString(),
                        ),
                      )
                    else
                      Expanded(
                        child: ListView(
                          controller: scrollCtrl,
                          children: [
                            if (units.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 20),
                                child: EmptyStateWidget(
                                  icon: Icons.straighten_rounded,
                                  title: 'Chưa có đơn vị quy đổi nào',
                                  subtitle:
                                      'Bấm "Thêm" để tạo đơn vị như Vỉ, Hộp, Thùng...',
                                ),
                              )
                            else ...[
                              ...units.map(
                                (u) => Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: AppColors.secondary
                                          .withValues(alpha: 0.14),
                                      child: const Icon(
                                        Icons.swap_horiz_rounded,
                                        color: AppColors.secondary,
                                      ),
                                    ),
                                    title: Text(
                                      u.unitName,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600),
                                    ),
                                    subtitle: Text(
                                      '1 ${u.unitName} = ${u.conversionToBase} ${medicine.baseUnit}',
                                    ),
                                    trailing: PopupMenuButton<String>(
                                      onSelected: (action) async {
                                        if (action == 'edit') {
                                          await _showUnitFormDialog(
                                            context,
                                            medicine,
                                            existing: u,
                                          );
                                          setLocal(() {});
                                        } else if (action == 'delete') {
                                          final err =
                                              await vm.deleteUnitConversion(u.id);
                                          if (context.mounted) {
                                            context.showSnack(
                                              err ?? 'Đã xóa đơn vị quy đổi',
                                              isError: err != null,
                                            );
                                          }
                                          setLocal(() {});
                                        }
                                      },
                                      itemBuilder: (_) => const [
                                        PopupMenuItem(
                                            value: 'edit', child: Text('Sửa')),
                                        PopupMenuItem(
                                            value: 'delete',
                                            child: Text('Xóa')),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const Divider(height: 24),
                              Text(
                                'Tính quy đổi nhanh',
                                style: context.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    flex: 2,
                                    child: DropdownButtonFormField<String>(
                                      initialValue: selectedConvertUnit,
                                      isExpanded: true,
                                      decoration: const InputDecoration(
                                          labelText: 'Đơn vị'),
                                      items: units
                                          .map((u) => DropdownMenuItem(
                                                value: u.unitName,
                                                child: Text(
                                                  u.unitName,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ))
                                          .toList(),
                                      onChanged: (v) => setLocal(
                                          () => selectedConvertUnit = v),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: CustomTextField(
                                      controller: convertQtyCtrl,
                                      label: 'Số lượng',
                                      keyboardType: TextInputType.number,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  ElevatedButton(
                                    onPressed: () async {
                                      final qty = double.tryParse(
                                              convertQtyCtrl.text.trim()) ??
                                          0;
                                      if (qty <= 0 ||
                                          selectedConvertUnit == null) {
                                        return;
                                      }
                                      try {
                                        final res = await vm.convertUnit(
                                          medicineId: medicine.medicineId,
                                          unitName: selectedConvertUnit!,
                                          quantity: qty,
                                        );
                                        setLocal(() => convertResult = res);
                                      } catch (e) {
                                        if (context.mounted) {
                                          context.showSnack('Lỗi quy đổi: $e',
                                              isError: true);
                                        }
                                      }
                                    },
                                    child: const Text('Quy đổi'),
                                  ),
                                ],
                              ),
                              if (convertResult != null) ...[
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary
                                        .withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '${convertResult!.quantity} ${convertResult!.unitName} '
                                    '= ${convertResult!.baseQuantity} ${convertResult!.baseUnit} '
                                    '(Hệ số x${convertResult!.factor})',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Future<void> _showUnitFormDialog(
    BuildContext context,
    MedicineStockSummaryModel medicine, {
    MedicineUnitModel? existing,
  }) {
    final nameCtrl = TextEditingController(text: existing?.unitName ?? '');
    final factorCtrl = TextEditingController(
      text: existing != null ? '${existing.conversionToBase}' : '10',
    );
    final formKey = GlobalKey<FormState>();

    return showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null
            ? 'Thêm đơn vị quy đổi'
            : 'Cập nhật đơn vị quy đổi'),
        content: Form(
          key: formKey,
          child: SizedBox(
            width: 360,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomTextField(
                    controller: nameCtrl,
                    label: 'Tên đơn vị (vd: Vỉ, Hộp)',
                    validator: (v) =>
                        Validators.requiredField(v, label: 'Tên đơn vị'),
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    controller: factorCtrl,
                    label: 'Hệ số quy đổi về ${medicine.baseUnit}',
                    keyboardType: TextInputType.number,
                    validator: (v) => Validators.positiveInt(v, label: 'Hệ số'),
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
              final err =
                  await context.read<MedicinesViewModel>().saveUnitConversion(
                        id: existing?.id,
                        medicineId: medicine.medicineId,
                        unitName: nameCtrl.text.trim(),
                        factor: int.parse(factorCtrl.text.trim()),
                      );
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                context.showSnack(
                  err ?? 'Đã lưu đơn vị quy đổi',
                  isError: err != null,
                );
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  void _showAdjustDialog(
    BuildContext context,
    MedicineStockSummaryModel medicine,
    BatchDetailModel batch,
    String movementType,
  ) {
    final qtyCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          movementType == 'RECALL'
              ? 'Thu hồi lô ${batch.batchNumber}'
              : 'Điều chỉnh lô ${batch.batchNumber}',
        ),
        content: Form(
          key: formKey,
          child: SizedBox(
            width: 380,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${medicine.medicineName} (Tồn hiện tại: ${batch.quantity} ${medicine.baseUnit})',
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    controller: qtyCtrl,
                    label: movementType == 'RECALL'
                        ? 'Số lượng thu hồi (sẽ trừ âm)'
                        : 'Số lượng thay đổi (+ hoặc -)',
                    keyboardType:
                        const TextInputType.numberWithOptions(signed: true),
                    validator: (v) {
                      final parsed = int.tryParse(v?.trim() ?? '');
                      if (parsed == null || parsed == 0) {
                        return 'Nhập số nguyên khác 0';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    controller: reasonCtrl,
                    label: 'Lý do',
                    hint: 'VD: Kiểm kê định kỳ / Hết hạn sử dụng',
                    validator: (v) =>
                        Validators.requiredField(v, label: 'Lý do'),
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
              var qty = int.parse(qtyCtrl.text.trim());
              if (movementType == 'RECALL' && qty > 0) qty = -qty;

              final err = await context.read<MedicinesViewModel>().adjustOrRecall(
                    batchId: batch.batchId,
                    movementType: movementType,
                    quantityChange: qty,
                    reason: reasonCtrl.text.trim(),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                context.showSnack(
                  err ??
                      'Đã ghi nhận ${movementType == 'RECALL' ? 'thu hồi' : 'điều chỉnh'} kho',
                  isError: err != null,
                );
              }
            },
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
  }

  void _showMedicineFormDialog(
    BuildContext context, {
    MedicineStockSummaryModel? existing,
  }) {
    final vm = context.read<MedicinesViewModel>();
    if (vm.categories.isEmpty) {
      context.showSnack(
        'Vui lòng tạo ít nhất 1 danh mục thuốc trước khi thêm thuốc.',
        isError: true,
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: existing?.medicineName ?? '');
    final baseUnitCtrl = TextEditingController(text: existing?.baseUnit ?? '');
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.salePrice.round().toString() : '',
    );
    int selectedCategoryId = existing?.categoryId != null &&
            vm.categories.any((c) => c.id == existing!.categoryId)
        ? existing!.categoryId!
        : vm.categories.first.id;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(existing == null ? 'Thêm thuốc mới' : 'Chỉnh sửa thuốc'),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 420,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CustomTextField(
                      controller: nameCtrl,
                      label: 'Tên thuốc',
                      prefixIcon: Icons.medication_outlined,
                      validator: (v) =>
                          Validators.requiredField(v, label: 'tên thuốc'),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<int>(
                      initialValue: selectedCategoryId,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Danh mục thuốc',
                      ),
                      items: vm.categories
                          .map(
                            (c) => DropdownMenuItem<int>(
                              value: c.id,
                              child: Text(
                                c.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setLocal(() => selectedCategoryId = v);
                      },
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: baseUnitCtrl,
                      label: 'Đơn vị cơ sở (VD: Viên, Gói, Tuýp)',
                      prefixIcon: Icons.scale_outlined,
                      validator: (v) =>
                          Validators.requiredField(v, label: 'đơn vị cơ sở'),
                    ),
                    const SizedBox(height: 12),
                    CustomTextField(
                      controller: priceCtrl,
                      label: 'Giá bán / đơn vị cơ sở (VND)',
                      prefixIcon: Icons.payments_outlined,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        final parsed = int.tryParse((v ?? '').trim());
                        if (parsed == null || parsed < 0) {
                          return 'Nhập giá bán hợp lệ (>= 0)';
                        }
                        return null;
                      },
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
                final err = await vm.saveMedicine(
                  id: existing?.medicineId,
                  categoryId: selectedCategoryId,
                  name: nameCtrl.text.trim(),
                  baseUnit: baseUnitCtrl.text.trim(),
                  salePrice: int.parse(priceCtrl.text.trim()),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  context.showSnack(
                    err ??
                        (existing == null
                            ? 'Đã thêm thuốc mới'
                            : 'Đã cập nhật thông tin thuốc'),
                    isError: err != null,
                  );
                }
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddCategoryDialog(BuildContext context) {
    final nameCtrl = TextEditingController();
    final slugCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Thêm danh mục thuốc'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CustomTextField(controller: nameCtrl, label: 'Tên danh mục'),
              const SizedBox(height: 12),
              CustomTextField(
                controller: slugCtrl,
                label: 'Slug (vd: khang-sinh)',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Hủy'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty || slugCtrl.text.trim().isEmpty) {
                return;
              }
              final err = await context
                  .read<MedicinesViewModel>()
                  .addCategory(nameCtrl.text.trim(), slugCtrl.text.trim());
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                context.showSnack(
                  err ?? 'Đã thêm danh mục',
                  isError: err != null,
                );
              }
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<MedicinesViewModel>();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: Column(
          children: [
            Material(
              color: context.theme.appBarTheme.backgroundColor,
              child: TabBar(
                controller: _tabController,
                tabs: const [
                  Tab(text: 'Danh mục & Tồn kho'),
                  Tab(text: 'Thẻ kho (Biến động)'),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchCtrl,
                                decoration: InputDecoration(
                                  hintText: 'Tìm tên thuốc...',
                                  prefixIcon: const Icon(Icons.search_rounded),
                                  suffixIcon: _searchCtrl.text.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear_rounded),
                                          onPressed: () {
                                            _searchCtrl.clear();
                                            vm.search(keyword: '');
                                          },
                                        )
                                      : null,
                                ),
                                onSubmitted: (v) => vm.search(keyword: v),
                                onChanged: (v) => vm.search(keyword: v),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              tooltip: 'Thêm danh mục thuốc',
                              onPressed: () => _showAddCategoryDialog(context),
                              icon:
                                  const Icon(Icons.create_new_folder_outlined),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.icon(
                              onPressed: () => _showMedicineFormDialog(context),
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Thêm thuốc'),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(
                        height: 44,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: const Text('Tất cả'),
                                selected: vm.selectedCategoryId == null,
                                onSelected: (_) =>
                                    vm.search(clearCategory: true),
                              ),
                            ),
                            ...vm.categories.map(
                              (cat) => Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: FilterChip(
                                  label: Text(cat.name),
                                  selected: vm.selectedCategoryId == cat.id,
                                  onSelected: (_) =>
                                      vm.search(categoryId: cat.id),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: vm.isLoading
                            ? const LoadingWidget(
                                message: 'Đang tải tồn kho...')
                            : vm.errorMessage != null
                                ? EmptyStateWidget(
                                    icon: Icons.cloud_off_rounded,
                                    title: 'Không kết nối được Core Service',
                                    subtitle: vm.errorMessage,
                                    action: ElevatedButton.icon(
                                      onPressed: vm.loadInitial,
                                      icon: const Icon(Icons.refresh_rounded),
                                      label: const Text('Thử lại'),
                                    ),
                                  )
                                : vm.stocks.isEmpty
                                    ? const EmptyStateWidget(
                                        icon: Icons.medication_outlined,
                                        title: 'Không tìm thấy thuốc',
                                      )
                                    : RefreshIndicator(
                                        onRefresh: vm.loadInitial,
                                        child: ListView.separated(
                                          padding: const EdgeInsets.all(16),
                                          itemCount: vm.stocks.length,
                                          separatorBuilder: (_, _) =>
                                              const SizedBox(height: 10),
                                          itemBuilder: (context, index) {
                                            final item = vm.stocks[index];
                                            final isInactive =
                                                item.status.toUpperCase() ==
                                                    'INACTIVE';
                                            final lowStock =
                                                item.availableQuantity < 50;
                                            final badgeLabel = isInactive
                                                ? 'Ngừng bán'
                                                : lowStock
                                                    ? 'Tồn thấp'
                                                    : 'Sẵn sàng';
                                            final badgeColor = isInactive
                                                ? AppColors.error
                                                : lowStock
                                                    ? AppColors.warning
                                                    : AppColors.success;
                                            return Card(
                                              clipBehavior: Clip.antiAlias,
                                              child: InkWell(
                                                onTap: () => _showBatchesSheet(
                                                    context, item),
                                                child: Padding(
                                                  padding:
                                                      const EdgeInsets.all(14),
                                                  child: Row(
                                                    children: [
                                                      CircleAvatar(
                                                        backgroundColor:
                                                            (isInactive
                                                                    ? AppColors
                                                                        .error
                                                                    : AppColors
                                                                        .primary)
                                                                .withValues(
                                                                    alpha:
                                                                        0.12),
                                                        child: Icon(
                                                          Icons
                                                              .medication_liquid_rounded,
                                                          color: isInactive
                                                              ? AppColors.error
                                                              : AppColors
                                                                  .primary,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 12),
                                                      Expanded(
                                                        child: Column(
                                                          crossAxisAlignment:
                                                              CrossAxisAlignment
                                                                  .start,
                                                          children: [
                                                            Text(
                                                              item.medicineName,
                                                              style:
                                                                  const TextStyle(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w600,
                                                              ),
                                                              maxLines: 2,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                            ),
                                                            const SizedBox(
                                                                height: 4),
                                                            Text(
                                                              'ĐVT: ${item.baseUnit} • Giá: ${item.salePrice.toVnd()} • Khả dụng: ${item.availableQuantity}'
                                                              '${item.expiredQuantity > 0 ? ' • Hết hạn: ${item.expiredQuantity}' : ''}',
                                                              style: context
                                                                  .textTheme
                                                                  .bodySmall,
                                                              maxLines: 2,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                      const SizedBox(width: 8),
                                                      StatusBadge(
                                                        label: badgeLabel,
                                                        color: badgeColor,
                                                      ),
                                                      PopupMenuButton<String>(
                                                        tooltip: 'Thao tác',
                                                        onSelected:
                                                            (action) async {
                                                          if (action ==
                                                              'edit') {
                                                            _showMedicineFormDialog(
                                                              context,
                                                              existing: item,
                                                            );
                                                          } else if (action ==
                                                              'units') {
                                                            _showUnitConversionsSheet(
                                                              context,
                                                              item,
                                                            );
                                                          } else if (action ==
                                                              'toggle') {
                                                            final err = await vm
                                                                .toggleMedicineStatus(
                                                              item.medicineId,
                                                            );
                                                            if (context
                                                                .mounted) {
                                                              context.showSnack(
                                                                err ??
                                                                    (isInactive
                                                                        ? 'Đã kích hoạt lại ${item.medicineName}'
                                                                        : 'Đã ngừng kinh doanh ${item.medicineName}'),
                                                                isError:
                                                                    err != null,
                                                              );
                                                            }
                                                          }
                                                        },
                                                        itemBuilder: (_) => [
                                                          const PopupMenuItem(
                                                            value: 'edit',
                                                            child: Row(
                                                              children: [
                                                                Icon(
                                                                  Icons
                                                                      .edit_outlined,
                                                                  size: 18,
                                                                ),
                                                                SizedBox(
                                                                    width: 8),
                                                                Text(
                                                                    'Sửa thuốc'),
                                                              ],
                                                            ),
                                                          ),
                                                          const PopupMenuItem(
                                                            value: 'units',
                                                            child: Row(
                                                              children: [
                                                                Icon(
                                                                  Icons
                                                                      .swap_horiz_rounded,
                                                                  size: 18,
                                                                ),
                                                                SizedBox(
                                                                    width: 8),
                                                                Text(
                                                                    'Quy đổi đơn vị'),
                                                              ],
                                                            ),
                                                          ),
                                                          PopupMenuItem(
                                                            value: 'toggle',
                                                            child: Row(
                                                              children: [
                                                                Icon(
                                                                  isInactive
                                                                      ? Icons
                                                                          .play_circle_outline_rounded
                                                                      : Icons
                                                                          .pause_circle_outline_rounded,
                                                                  size: 18,
                                                                  color: isInactive
                                                                      ? AppColors
                                                                          .success
                                                                      : AppColors
                                                                          .error,
                                                                ),
                                                                const SizedBox(
                                                                    width: 8),
                                                                Text(
                                                                  isInactive
                                                                      ? 'Kích hoạt lại'
                                                                      : 'Ngừng kinh doanh',
                                                                ),
                                                              ],
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                      ),
                    ],
                  ),
                  vm.isLoading
                      ? const LoadingWidget()
                      : vm.errorMessage != null
                          ? EmptyStateWidget(
                              icon: Icons.cloud_off_rounded,
                              title: 'Không tải được thẻ kho',
                              subtitle: vm.errorMessage,
                              action: ElevatedButton.icon(
                                onPressed: vm.loadInitial,
                                icon: const Icon(Icons.refresh_rounded),
                                label: const Text('Thử lại'),
                              ),
                            )
                          : vm.movements.isEmpty
                              ? const EmptyStateWidget(
                                  icon: Icons.history_rounded,
                                  title: 'Chưa có lịch sử biến động kho',
                                )
                              : ListView.separated(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: vm.movements.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final mv = vm.movements[index];
                                    final isPositive = mv.quantityChange > 0;
                                    final color = isPositive
                                        ? AppColors.success
                                        : AppColors.error;
                                    return Card(
                                      child: Padding(
                                        padding: const EdgeInsets.all(14),
                                        child: Row(
                                          children: [
                                            CircleAvatar(
                                              backgroundColor:
                                                  color.withValues(alpha: 0.14),
                                              child: Icon(
                                                isPositive
                                                    ? Icons.arrow_downward_rounded
                                                    : Icons.arrow_upward_rounded,
                                                color: color,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    '${mv.medicineName} (${mv.batchNumber})',
                                                    style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w600),
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    '${mv.movementType} • ${mv.createdAt.toDdMmYyyyHm()}',
                                                    style: context
                                                        .textTheme.bodySmall,
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Text(
                                              '${isPositive ? '+' : ''}${mv.quantityChange} ${mv.baseUnit}',
                                              style: TextStyle(
                                                color: color,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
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
}
