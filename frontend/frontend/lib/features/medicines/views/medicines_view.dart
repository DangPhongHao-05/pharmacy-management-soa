import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/lg_tokens.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../models/inventory_alert_model.dart';
import '../../../models/medicine_model.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/extensions/format_extensions.dart';
import '../../../shared/utils/image_utils.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/lg/lg_widgets.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../viewmodels/medicines_viewmodel.dart';

class MedicinesView extends StatefulWidget {
  const MedicinesView({super.key});

  @override
  State<MedicinesView> createState() => _MedicinesViewState();
}

class _MedicinesViewState extends State<MedicinesView> {
  int _tab = 0; // 0 = Thuốc & Tồn kho, 1 = Danh mục, 2 = Thẻ kho
  final _searchCtrl = TextEditingController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<MedicinesViewModel>().loadInitial();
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
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      context.read<MedicinesViewModel>().search(keyword: val);
    });
  }

  Future<void> _showMedicineFormModal(
    BuildContext context, {
    MedicineStockSummaryModel? existing,
  }) async {
    final vm = context.read<MedicinesViewModel>();
    if (vm.categories.isEmpty) {
      context.showSnack('Cần tạo ít nhất 1 danh mục thuốc trước.', isError: true);
      return;
    }

    int categoryId = existing?.categoryId ?? vm.categories.first.id;
    final nameCtrl = TextEditingController(text: existing?.medicineName ?? '');
    final baseUnitCtrl = TextEditingController(text: existing?.baseUnit ?? 'Viên');
    final priceCtrl = TextEditingController(
      text: existing != null ? existing.salePrice.toInt().toString() : '5000',
    );
    String imageUrl = existing?.imageUrl ?? '';
    bool imageBusy = false;
    final imageUrlCtrl = TextEditingController(
      text: imageUrl.startsWith('data:image/') ? '' : imageUrl,
    );
    final formKey = GlobalKey<FormState>();

    await showLgModal(
      context: context,
      title: existing == null ? 'Thêm thuốc mới' : 'Cập nhật thông tin thuốc',
      icon: Icons.medication_outlined,
      maxWidth: 480,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) {
          final lg = LgColors.of(ctx);
          return Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: vm.categories.any((c) => c.id == categoryId)
                      ? categoryId
                      : vm.categories.first.id,
                  isExpanded: true,
                  decoration:
                      const InputDecoration(labelText: 'Danh mục thuốc'),
                  items: vm.categories
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(c.name, overflow: TextOverflow.ellipsis),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setLocal(() => categoryId = v);
                  },
                ),
                const SizedBox(height: 12),
                CustomTextField(
                  controller: nameCtrl,
                  label: 'Tên thuốc *',
                  hint: 'vd: Paracetamol 500mg',
                  validator: Validators.requiredField,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: CustomTextField(
                        controller: baseUnitCtrl,
                        label: 'Đơn vị gốc *',
                        hint: 'Viên / Chai / Gói',
                        validator: Validators.requiredField,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CustomTextField(
                        controller: priceCtrl,
                        label: 'Giá bán (đ) *',
                        keyboardType: TextInputType.number,
                        validator: Validators.positiveInt,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: lg.canvasSubtle,
                    borderRadius: LgRadius.controlAll,
                    border: Border.all(color: lg.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Ảnh sản phẩm',
                        style: LgText.caption(
                          lg,
                          color: lg.ink,
                          weight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          LgMedicineImage(imageUrl: imageUrl, size: 64),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                LgButton(
                                  label: imageBusy
                                      ? 'Đang xử lý…'
                                      : 'Chọn ảnh từ máy',
                                  icon: Icons.upload_outlined,
                                  variant: LgButtonVariant.secondary,
                                  loading: imageBusy,
                                  onPressed: () async {
                                    setLocal(() => imageBusy = true);
                                    try {
                                      final dataUrl =
                                          await pickAndCompressImageAsDataUrl();
                                      if (dataUrl != null) {
                                        setLocal(() {
                                          imageUrl = dataUrl;
                                          imageUrlCtrl.clear();
                                        });
                                      }
                                    } catch (e) {
                                      if (context.mounted) {
                                        context.showSnack(
                                          'Không thể tải ảnh lên: $e',
                                          isError: true,
                                        );
                                      }
                                    } finally {
                                      if (ctx.mounted) {
                                        setLocal(() => imageBusy = false);
                                      }
                                    }
                                  },
                                ),
                                if (imageUrl.isNotEmpty)
                                  LgButton(
                                    label: 'Xóa ảnh',
                                    variant: LgButtonVariant.dangerGhost,
                                    size: LgButtonSize.xs,
                                    onPressed: () => setLocal(() {
                                      imageUrl = '';
                                      imageUrlCtrl.clear();
                                    }),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      CustomTextField(
                        controller: imageUrlCtrl,
                        label: 'Hoặc dán link ảnh (https://...)',
                        hint: 'https://example.com/thuoc.jpg',
                        onChanged: (v) => setLocal(() => imageUrl = v.trim()),
                      ),
                      if (imageUrl.startsWith('data:image/')) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Đã chọn ảnh tải từ máy tính (đã tự động nén tối ưu).',
                          style: LgText.caption(lg),
                        ),
                      ],
                    ],
                  ),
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
          label: existing == null ? 'Thêm thuốc' : 'Lưu thay đổi',
          onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            final err = await vm.saveMedicine(
              id: existing?.medicineId,
              categoryId: categoryId,
              name: nameCtrl.text.trim(),
              baseUnit: baseUnitCtrl.text.trim(),
              salePrice: int.parse(priceCtrl.text.trim()),
              imageUrl: imageUrl.trim().isEmpty ? null : imageUrl.trim(),
            );
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) {
              context.showSnack(
                err ??
                    (existing == null
                        ? 'Đã thêm thuốc mới'
                        : 'Đã cập nhật thuốc'),
                isError: err != null,
              );
            }
          },
        ),
      ],
    );
  }

  Future<void> _showCategoryModal(
    BuildContext context, {
    MedicineCategoryModel? existing,
  }) async {
    final vm = context.read<MedicinesViewModel>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final slugCtrl = TextEditingController(text: existing?.slug ?? '');
    final formKey = GlobalKey<FormState>();

    await showLgModal(
      context: context,
      title: existing == null ? 'Thêm danh mục thuốc' : 'Sửa danh mục thuốc',
      icon: Icons.category_outlined,
      maxWidth: 420,
      builder: (ctx) => Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomTextField(
              controller: nameCtrl,
              label: 'Tên danh mục *',
              hint: 'vd: Kháng sinh',
              validator: Validators.requiredField,
              onChanged: (v) {
                if (existing == null) {
                  slugCtrl.text = v
                      .trim()
                      .toLowerCase()
                      .replaceAll(RegExp(r'[^a-z0-9]+'), '-');
                }
              },
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: slugCtrl,
              label: 'Slug *',
              hint: 'vd: khang-sinh',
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
          label: existing == null ? 'Tạo danh mục' : 'Lưu thay đổi',
          variant: LgButtonVariant.accent,
          onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            final err = existing == null
                ? await vm.addCategory(
                    nameCtrl.text.trim(),
                    slugCtrl.text.trim(),
                  )
                : await vm.updateCategory(
                    existing.id,
                    nameCtrl.text.trim(),
                    slugCtrl.text.trim(),
                  );
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) {
              context.showSnack(
                err ??
                    (existing == null
                        ? 'Đã tạo danh mục'
                        : 'Đã cập nhật danh mục'),
                isError: err != null,
              );
            }
          },
        ),
      ],
    );
  }

  Future<void> _showBatchesModal(
    BuildContext context,
    MedicineStockSummaryModel medicine,
    bool isManager,
  ) async {
    final vm = context.read<MedicinesViewModel>();
    final lg = LgColors.of(context);
    bool onlyInStock = false;

    await showLgModal(
      context: context,
      title: 'Lô hàng tồn kho',
      subtitle:
          '${medicine.medicineName} • ĐVT: ${medicine.baseUnit} • Khả dụng: ${medicine.availableQuantity}',
      icon: Icons.layers_outlined,
      maxWidth: 640,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                FilterChip(
                  label: const Text('Chỉ hiện lô còn tồn'),
                  selected: onlyInStock,
                  onSelected: (v) => setLocal(() => onlyInStock = v),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FutureBuilder<List<BatchDetailModel>>(
              future: vm.loadBatches(
                medicine.medicineId,
                onlyInStock: onlyInStock,
              ),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const SizedBox(height: 140, child: LoadingWidget());
                }
                if (snap.hasError) {
                  return Text('Lỗi tải danh sách lô: ${snap.error}');
                }
                final list = snap.data ?? const [];
                if (list.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: EmptyStateWidget(
                      icon: Icons.inventory_2_outlined,
                      title: 'Chưa có lô thuốc nào',
                    ),
                  );
                }
                return Column(
                  children: [
                    for (int i = 0; i < list.length; i++) ...[
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        list[i].batchNumber,
                                        style: LgText.headline(lg),
                                      ),
                                      LgBadge(
                                        label: list[i].isExpired
                                            ? 'Hết hạn'
                                            : list[i].daysUntilExpiry <= 90
                                                ? 'Còn ${list[i].daysUntilExpiry} ngày'
                                                : 'Còn hạn',
                                        tone: list[i].isExpired
                                            ? LgTone.danger
                                            : list[i].daysUntilExpiry <= 90
                                                ? LgTone.warning
                                                : LgTone.success,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'HSD: ${list[i].expiryDate.toDdMmYyyy()} • Tồn: ${list[i].quantity} ${medicine.baseUnit}',
                                    style: LgText.subhead(lg),
                                  ),
                                ],
                              ),
                            ),
                            if (isManager)
                              LgButton(
                                label: 'Điều chỉnh',
                                size: LgButtonSize.xs,
                                variant: LgButtonVariant.secondary,
                                onPressed: () {
                                  Navigator.pop(ctx);
                                  _showAdjustModal(context, medicine, list[i]);
                                },
                              ),
                          ],
                        ),
                      ),
                      if (i < list.length - 1)
                        Divider(height: 1, color: lg.hairline),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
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

  Future<void> _showAdjustModal(
    BuildContext context,
    MedicineStockSummaryModel medicine,
    BatchDetailModel batch,
  ) async {
    final vm = context.read<MedicinesViewModel>();
    String movementType = 'ADJUST';
    final qtyCtrl = TextEditingController(text: '0');
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    await showLgModal(
      context: context,
      title: 'Điều chỉnh / Thu hồi lô ${batch.batchNumber}',
      subtitle: '${medicine.medicineName} • Tồn hiện tại: ${batch.quantity}',
      icon: Icons.tune_rounded,
      maxWidth: 440,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LgSegmentedControl<String>(
                expand: true,
                items: const [
                  ('ADJUST', 'Kiểm kê (ADJUST)'),
                  ('RECALL', 'Thu hồi (RECALL)'),
                ],
                value: movementType,
                onChanged: (v) {
                  setLocal(() {
                    movementType = v;
                    if (v == 'RECALL') {
                      qtyCtrl.text = '-${batch.quantity}';
                    }
                  });
                },
              ),
              const SizedBox(height: 14),
              CustomTextField(
                controller: qtyCtrl,
                label: 'Số lượng thay đổi (+ tăng / - giảm)',
                keyboardType:
                    const TextInputType.numberWithOptions(signed: true),
                validator: (v) {
                  final n = int.tryParse(v?.trim() ?? '');
                  if (n == null || n == 0) return 'Nhập số nguyên khác 0';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              CustomTextField(
                controller: reasonCtrl,
                label: 'Lý do',
                hint: 'vd: Kiểm kê cuối tháng / Thu hồi lô lỗi',
                maxLines: 2,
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
          label: 'Xác nhận',
          variant: LgButtonVariant.accent,
          onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            final err = await vm.adjustOrRecall(
              batchId: batch.batchId,
              movementType: movementType,
              quantityChange: int.parse(qtyCtrl.text.trim()),
              reason: reasonCtrl.text.trim(),
            );
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) {
              context.showSnack(
                err ?? 'Đã cập nhật tồn kho lô ${batch.batchNumber}',
                isError: err != null,
              );
            }
          },
        ),
      ],
    );
  }

  Future<void> _showUnitConversionsModal(
    BuildContext context,
    MedicineStockSummaryModel medicine,
    bool isManager,
  ) async {
    final vm = context.read<MedicinesViewModel>();
    final lg = LgColors.of(context);
    final unitNameCtrl = TextEditingController();
    final factorCtrl = TextEditingController(text: '10');
    final convertQtyCtrl = TextEditingController(text: '1');
    String? convertResult;
    int? editingId;

    await showLgModal(
      context: context,
      title: 'Quy đổi đơn vị tính',
      subtitle: '${medicine.medicineName} (Đơn vị gốc: ${medicine.baseUnit})',
      icon: Icons.swap_horiz_rounded,
      maxWidth: 560,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => FutureBuilder<List<MedicineUnitModel>>(
          future: vm.loadUnitConversions(medicine.medicineId),
          builder: (ctx, snap) {
            final units = snap.data ?? const [];
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (snap.connectionState == ConnectionState.waiting)
                  const SizedBox(height: 80, child: LoadingWidget())
                else if (units.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      'Chưa có đơn vị quy đổi nào ngoài ${medicine.baseUnit}.',
                      style: LgText.callout(lg),
                    ),
                  )
                else
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      border: Border.all(color: lg.hairline),
                      borderRadius: LgRadius.cardAll,
                    ),
                    child: Column(
                      children: [
                        for (int i = 0; i < units.length; i++) ...[
                          ListTile(
                            dense: true,
                            title: Text(
                              units[i].unitName,
                              style: LgText.headline(lg),
                            ),
                            subtitle: Text(
                              '1 ${units[i].unitName} = ${units[i].conversionToBase} ${medicine.baseUnit}',
                              style: LgText.subhead(lg),
                            ),
                            trailing: isManager
                                ? Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        icon: Icon(Icons.edit_outlined,
                                            size: 16, color: lg.ink2),
                                        onPressed: () => setLocal(() {
                                          editingId = units[i].id;
                                          unitNameCtrl.text = units[i].unitName;
                                          factorCtrl.text =
                                              '${units[i].conversionToBase}';
                                        }),
                                      ),
                                      IconButton(
                                        icon: Icon(Icons.delete_outline_rounded,
                                            size: 16, color: lg.dangerText),
                                        onPressed: () async {
                                          await vm.deleteUnitConversion(
                                              units[i].id);
                                          setLocal(() {});
                                        },
                                      ),
                                    ],
                                  )
                                : null,
                          ),
                          if (i < units.length - 1)
                            Divider(height: 1, color: lg.hairline),
                        ],
                      ],
                    ),
                  ),
                if (isManager) ...[
                  Text(
                    editingId == null
                        ? 'Thêm đơn vị mới'
                        : 'Cập nhật đơn vị quy đổi',
                    style: LgText.headline(lg),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: CustomTextField(
                          controller: unitNameCtrl,
                          label: 'Tên đơn vị',
                          hint: 'Vỉ / Hộp',
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: CustomTextField(
                          controller: factorCtrl,
                          label: 'Hệ số',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 10),
                      LgButton(
                        label: editingId == null ? 'Thêm' : 'Lưu',
                        onPressed: () async {
                          final name = unitNameCtrl.text.trim();
                          final factor =
                              int.tryParse(factorCtrl.text.trim()) ?? 0;
                          if (name.isEmpty || factor <= 0) return;
                          final err = await vm.saveUnitConversion(
                            id: editingId,
                            medicineId: medicine.medicineId,
                            unitName: name,
                            factor: factor,
                          );
                          if (err != null && context.mounted) {
                            context.showSnack(err, isError: true);
                            return;
                          }
                          unitNameCtrl.clear();
                          factorCtrl.text = '10';
                          editingId = null;
                          setLocal(() {});
                        },
                      ),
                    ],
                  ),
                ],
                if (units.isNotEmpty) ...[
                  Divider(height: 24, color: lg.hairline),
                  Text('Công cụ tính quy đổi nhanh', style: LgText.headline(lg)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: CustomTextField(
                          controller: convertQtyCtrl,
                          label: 'Số lượng (${units.first.unitName})',
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 10),
                      LgButton(
                        label: 'Quy đổi',
                        variant: LgButtonVariant.secondary,
                        onPressed: () async {
                          final q = num.tryParse(convertQtyCtrl.text.trim()) ?? 1;
                          try {
                            final r = await vm.convertUnit(
                              medicineId: medicine.medicineId,
                              unitName: units.first.unitName,
                              quantity: q,
                            );
                            setLocal(() {
                              convertResult =
                                  '$q ${r.unitName} = ${r.baseQuantity} ${r.baseUnit}';
                            });
                          } catch (e) {
                            if (context.mounted) {
                              context.showSnack('Lỗi quy đổi: $e', isError: true);
                            }
                          }
                        },
                      ),
                    ],
                  ),
                  if (convertResult != null) ...[
                    const SizedBox(height: 8),
                    LgBadge(
                      label: convertResult!,
                      tone: LgTone.info,
                      dot: false,
                    ),
                  ],
                ],
              ],
            );
          },
        ),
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

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final vm = context.watch<MedicinesViewModel>();
    final isManager = context.watch<AuthViewModel>().isManager;
    final pad = LgSpacing.pagePad(context);

    if (vm.isLoading && vm.stocks.isEmpty && vm.categories.isEmpty) {
      return const LoadingWidget(message: 'Đang tải kho & danh mục thuốc...');
    }

    if (vm.errorMessage != null && vm.stocks.isEmpty) {
      return EmptyStateWidget(
        icon: Icons.cloud_off_rounded,
        title: 'Không tải được dữ liệu kho thuốc',
        subtitle: vm.errorMessage,
        action: LgButton(
          label: 'Thử lại',
          icon: Icons.refresh_rounded,
          onPressed: vm.loadInitial,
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
                  (0, 'Thuốc & Tồn kho (${vm.stocks.length})'),
                  (1, 'Danh mục (${vm.categories.length})'),
                  (2, 'Thẻ kho (${vm.movements.length})'),
                ],
                value: _tab,
                onChanged: (v) => setState(() => _tab = v),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LgButton(
                    label: 'Làm mới',
                    icon: Icons.refresh_rounded,
                    variant: LgButtonVariant.secondary,
                    onPressed: vm.loadInitial,
                  ),
                  if (isManager && _tab == 0) ...[
                    const SizedBox(width: 8),
                    LgButton(
                      label: 'Thêm thuốc',
                      icon: Icons.add_rounded,
                      onPressed: () => _showMedicineFormModal(context),
                    ),
                  ] else if (isManager && _tab == 1) ...[
                    const SizedBox(width: 8),
                    LgButton(
                      label: 'Thêm danh mục',
                      icon: Icons.add_rounded,
                      onPressed: () => _showCategoryModal(context),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: switch (_tab) {
              0 => _buildMedicinesTab(context, vm, lg, isManager),
              1 => _buildCategoriesTab(context, vm, lg, isManager),
              _ => _buildMovementsTab(context, vm, lg),
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMedicinesTab(
    BuildContext context,
    MedicinesViewModel vm,
    LgColors lg,
    bool isManager,
  ) {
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
                width: 260,
                child: CustomTextField(
                  controller: _searchCtrl,
                  label: 'Tìm thuốc',
                  hint: 'Nhập tên thuốc...',
                  prefixIcon: Icons.search_rounded,
                  onChanged: _onSearchChanged,
                ),
              ),
              SizedBox(
                width: 200,
                child: DropdownButtonFormField<int?>(
                  initialValue: vm.selectedCategoryId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Danh mục'),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Tất cả danh mục'),
                    ),
                    ...vm.categories.map(
                      (c) => DropdownMenuItem<int?>(
                        value: c.id,
                        child: Text(c.name, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) => vm.search(
                    categoryId: v,
                    clearCategory: v == null,
                  ),
                ),
              ),
              SizedBox(
                width: 170,
                child: DropdownButtonFormField<String>(
                  initialValue: vm.statusFilter ?? '',
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Trạng thái'),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Tất cả')),
                    DropdownMenuItem(value: 'ACTIVE', child: Text('Đang bán')),
                    DropdownMenuItem(value: 'INACTIVE', child: Text('Ngừng bán')),
                  ],
                  onChanged: (v) => vm.search(
                    status: v,
                    clearStatus: v == null || v.isEmpty,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: LgCard(
            padded: false,
            child: SingleChildScrollView(
              child: LgDataTable<MedicineStockSummaryModel>(
                minWidth: 820,
                rows: vm.stocks,
                emptyWidget: const Padding(
                  padding: EdgeInsets.all(32),
                  child: EmptyStateWidget(
                    icon: Icons.medication_outlined,
                    title: 'Không tìm thấy thuốc nào',
                  ),
                ),
                columns: [
                  LgTableColumn(
                    header: 'Thuốc',
                    flex: 3,
                    cell: (_, m) => Row(
                      children: [
                        LgMedicineImage(imageUrl: m.imageUrl, size: 40),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                m.medicineName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LgText.headline(lg),
                              ),
                              Text(
                                '${m.categoryName ?? 'Chưa phân loại'} • ĐVT: ${m.baseUnit}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: LgText.caption(lg),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  LgTableColumn(
                    header: 'Giá Bán',
                    width: 110,
                    align: TextAlign.end,
                    cell: (_, m) => Text(
                      m.salePrice.toVnd(),
                      style: LgText.tabular(lg, weight: FontWeight.w500),
                    ),
                  ),
                  LgTableColumn(
                    header: 'Khả Dụng',
                    width: 100,
                    align: TextAlign.end,
                    cell: (_, m) => Text(
                      '${m.availableQuantity}',
                      style: LgText.tabular(
                        lg,
                        weight: FontWeight.w600,
                        color: m.availableQuantity < 50
                            ? lg.warningText
                            : lg.ink,
                      ),
                    ),
                  ),
                  LgTableColumn(
                    header: 'Hết Hạn',
                    width: 90,
                    align: TextAlign.end,
                    cell: (_, m) => Text(
                      '${m.expiredQuantity}',
                      style: LgText.tabular(
                        lg,
                        color: m.expiredQuantity > 0 ? lg.dangerText : lg.ink3,
                      ),
                    ),
                  ),
                  LgTableColumn(
                    header: 'Trạng Thái',
                    width: 120,
                    cell: (_, m) => LgBadge(
                      label: m.status == 'ACTIVE' ? 'Đang bán' : 'Ngừng bán',
                      tone: m.status == 'ACTIVE'
                          ? LgTone.success
                          : LgTone.neutral,
                    ),
                  ),
                  LgTableColumn(
                    header: 'Thao Tác',
                    width: isManager ? 180 : 100,
                    align: TextAlign.end,
                    cell: (_, m) => Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Xem lô & điều chỉnh kho',
                          icon: Icon(Icons.layers_outlined,
                              size: 17, color: lg.ink2),
                          visualDensity: VisualDensity.compact,
                          onPressed: () =>
                              _showBatchesModal(context, m, isManager),
                        ),
                        IconButton(
                          tooltip: 'Quy đổi đơn vị',
                          icon: Icon(Icons.swap_horiz_rounded,
                              size: 17, color: lg.ink2),
                          visualDensity: VisualDensity.compact,
                          onPressed: () =>
                              _showUnitConversionsModal(context, m, isManager),
                        ),
                        if (isManager) ...[
                          IconButton(
                            tooltip: 'Sửa thông tin thuốc',
                            icon: Icon(Icons.edit_outlined,
                                size: 17, color: lg.ink2),
                            visualDensity: VisualDensity.compact,
                            onPressed: () =>
                                _showMedicineFormModal(context, existing: m),
                          ),
                          IconButton(
                            tooltip: m.status == 'ACTIVE'
                                ? 'Ngừng kinh doanh'
                                : 'Mở bán lại',
                            icon: Icon(
                              m.status == 'ACTIVE'
                                  ? Icons.toggle_on_rounded
                                  : Icons.toggle_off_outlined,
                              size: 20,
                              color: m.status == 'ACTIVE'
                                  ? lg.successText
                                  : lg.ink3,
                            ),
                            visualDensity: VisualDensity.compact,
                            onPressed: () async {
                              final err =
                                  await vm.toggleMedicineStatus(m.medicineId);
                              if (context.mounted) {
                                context.showSnack(
                                  err ?? 'Đã cập nhật trạng thái thuốc',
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
        ),
      ],
    );
  }

  Widget _buildCategoriesTab(
    BuildContext context,
    MedicinesViewModel vm,
    LgColors lg,
    bool isManager,
  ) {
    return LgCard(
      padded: false,
      child: SingleChildScrollView(
        child: LgDataTable<MedicineCategoryModel>(
          minWidth: 520,
          rows: vm.categories,
          emptyWidget: const Padding(
            padding: EdgeInsets.all(32),
            child: EmptyStateWidget(
              icon: Icons.category_outlined,
              title: 'Chưa có danh mục thuốc nào',
            ),
          ),
          columns: [
            LgTableColumn(
              header: 'ID',
              width: 72,
              cell: (_, c) =>
                  Text('#${c.id}', style: LgText.tabular(lg, color: lg.ink2)),
            ),
            LgTableColumn(
              header: 'Tên Danh Mục',
              flex: 2,
              cell: (_, c) => Text(c.name, style: LgText.headline(lg)),
            ),
            LgTableColumn(
              header: 'Slug',
              flex: 2,
              cell: (_, c) => LgBadge(label: c.slug, dot: false),
            ),
            if (isManager)
              LgTableColumn(
                header: 'Thao Tác',
                width: 110,
                align: TextAlign.end,
                cell: (_, c) => Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: 'Sửa danh mục',
                      icon: Icon(Icons.edit_outlined, size: 17, color: lg.ink2),
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _showCategoryModal(context, existing: c),
                    ),
                    IconButton(
                      tooltip: 'Xóa danh mục',
                      icon: Icon(Icons.delete_outline_rounded,
                          size: 17, color: lg.dangerText),
                      visualDensity: VisualDensity.compact,
                      onPressed: () async {
                        final ok = await showLgConfirmDialog(
                          context: context,
                          title: 'Xóa danh mục "${c.name}"',
                          message:
                              'Hành động này không thể hoàn tác. Bạn chắc chắn muốn xóa?',
                          confirmLabel: 'Xóa',
                          destructive: true,
                        );
                        if (!ok || !context.mounted) return;
                        final err = await vm.deleteCategory(c.id);
                        if (context.mounted) {
                          context.showSnack(
                            err ?? 'Đã xóa danh mục ${c.name}',
                            isError: err != null,
                          );
                        }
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

  Widget _buildMovementsTab(
    BuildContext context,
    MedicinesViewModel vm,
    LgColors lg,
  ) {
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
                width: 220,
                child: DropdownButtonFormField<int?>(
                  initialValue: vm.movementMedicineId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Lọc theo thuốc'),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('Tất cả thuốc'),
                    ),
                    ...vm.stocks.map(
                      (m) => DropdownMenuItem<int?>(
                        value: m.medicineId,
                        child: Text(
                          m.medicineName,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: (v) => vm.loadMovements(
                    medicineId: v,
                    clearMedicine: v == null,
                  ),
                ),
              ),
              SizedBox(
                width: 180,
                child: DropdownButtonFormField<String>(
                  initialValue: vm.movementType ?? '',
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Loại giao dịch'),
                  items: const [
                    DropdownMenuItem(value: '', child: Text('Tất cả')),
                    DropdownMenuItem(value: 'IMPORT', child: Text('IMPORT')),
                    DropdownMenuItem(value: 'SALE', child: Text('SALE')),
                    DropdownMenuItem(value: 'ADJUST', child: Text('ADJUST')),
                    DropdownMenuItem(value: 'RECALL', child: Text('RECALL')),
                  ],
                  onChanged: (v) => vm.loadMovements(
                    movementType: v,
                    clearType: v == null || v.isEmpty,
                  ),
                ),
              ),
              LgButton(
                label: vm.movementFromDate == null
                    ? 'Lọc ngày'
                    : '${vm.movementFromDate!.toDdMmYyyy()} - ${vm.movementToDate?.toDdMmYyyy() ?? '...'}',
                icon: Icons.date_range_outlined,
                variant: LgButtonVariant.secondary,
                onPressed: () async {
                  final picked = await showDateRangePicker(
                    context: context,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now().add(const Duration(days: 1)),
                  );
                  if (picked != null) {
                    vm.loadMovements(
                      fromDate: picked.start,
                      toDate: picked.end,
                    );
                  }
                },
              ),
              if (vm.movementMedicineId != null ||
                  vm.movementType != null ||
                  vm.movementFromDate != null)
                LgButton(
                  label: 'Xóa lọc',
                  variant: LgButtonVariant.ghost,
                  onPressed: () => vm.loadMovements(
                    clearMedicine: true,
                    clearType: true,
                    clearDates: true,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: vm.isMovementsLoading
              ? const LoadingWidget()
              : LgCard(
                  padded: false,
                  child: SingleChildScrollView(
                    child: LgDataTable<StockMovementModel>(
                      minWidth: 740,
                      rows: vm.movements,
                      emptyWidget: const Padding(
                        padding: EdgeInsets.all(32),
                        child: EmptyStateWidget(
                          icon: Icons.history_rounded,
                          title: 'Chưa có biến động thẻ kho',
                        ),
                      ),
                      columns: [
                        LgTableColumn(
                          header: 'Thời Gian',
                          width: 145,
                          cell: (_, m) => Text(
                            m.createdAt.toDateTimeShort(),
                            style: LgText.callout(lg),
                          ),
                        ),
                        LgTableColumn(
                          header: 'Thuốc / Lô',
                          flex: 2,
                          cell: (_, m) => Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(m.medicineName, style: LgText.headline(lg)),
                              Text('Lô ${m.batchNumber}',
                                  style: LgText.caption(lg)),
                            ],
                          ),
                        ),
                        LgTableColumn(
                          header: 'Loại',
                          width: 110,
                          cell: (_, m) => LgBadge(
                            label: m.movementType,
                            tone: m.movementType == 'IMPORT'
                                ? LgTone.success
                                : m.movementType == 'RECALL'
                                    ? LgTone.danger
                                    : m.movementType == 'SALE'
                                        ? LgTone.info
                                        : LgTone.warning,
                          ),
                        ),
                        LgTableColumn(
                          header: 'Thay Đổi',
                          width: 110,
                          align: TextAlign.end,
                          cell: (_, m) => Text(
                            '${m.quantityChange > 0 ? '+' : ''}${m.quantityChange}',
                            style: LgText.tabular(
                              lg,
                              weight: FontWeight.w600,
                              color: m.quantityChange >= 0
                                  ? lg.successText
                                  : lg.dangerText,
                            ),
                          ),
                        ),
                        LgTableColumn(
                          header: 'Tham Chiếu',
                          width: 120,
                          align: TextAlign.end,
                          cell: (_, m) => Text(
                            m.referenceId != null ? '#${m.referenceId}' : '-',
                            style: LgText.tabular(lg, color: lg.ink2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ],
    );
  }
}
