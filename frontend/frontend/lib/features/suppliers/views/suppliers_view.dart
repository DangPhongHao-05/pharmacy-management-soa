import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/lg_tokens.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../models/supplier_model.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/lg/lg_widgets.dart';
import '../../auth/viewmodels/auth_viewmodel.dart';
import '../viewmodels/suppliers_viewmodel.dart';

class SuppliersView extends StatefulWidget {
  final bool standalone;

  const SuppliersView({super.key, this.standalone = false});

  @override
  State<SuppliersView> createState() => _SuppliersViewState();
}

class _SuppliersViewState extends State<SuppliersView> {
  final _searchCtrl = TextEditingController();
  String _searchText = '';

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<SuppliersViewModel>().loadSuppliers();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _showSupplierModal(
    BuildContext context, {
    SupplierModel? existing,
  }) async {
    final vm = context.read<SuppliersViewModel>();
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
    final formKey = GlobalKey<FormState>();

    await showLgModal(
      context: context,
      title: existing == null ? 'Thêm nhà cung cấp' : 'Cập nhật nhà cung cấp',
      icon: Icons.local_shipping_outlined,
      maxWidth: 460,
      builder: (ctx) => Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomTextField(
              controller: nameCtrl,
              label: 'Tên nhà cung cấp *',
              hint: 'vd: Công ty Dược phẩm Hậu Giang',
              validator: Validators.requiredField,
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: phoneCtrl,
              label: 'Số điện thoại',
              hint: 'vd: 0292 3891 433',
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            CustomTextField(
              controller: addressCtrl,
              label: 'Địa chỉ',
              maxLines: 2,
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
          label: existing == null ? 'Thêm NCC' : 'Lưu thay đổi',
          variant: LgButtonVariant.accent,
          onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            final err = await vm.saveSupplier(
              id: existing?.id,
              name: nameCtrl.text.trim(),
              phone: phoneCtrl.text.trim(),
              address: addressCtrl.text.trim(),
            );
            if (ctx.mounted) Navigator.pop(ctx);
            if (context.mounted) {
              context.showSnack(
                err ??
                    (existing == null
                        ? 'Đã thêm nhà cung cấp'
                        : 'Đã cập nhật nhà cung cấp'),
                isError: err != null,
              );
            }
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final vm = context.watch<SuppliersViewModel>();
    final isManager = context.watch<AuthViewModel>().isManager;
    final pad = LgSpacing.pagePad(context);

    final q = _searchText.trim().toLowerCase();
    final filtered = q.isEmpty
        ? vm.suppliers
        : vm.suppliers.where((s) {
            return s.name.toLowerCase().contains(q) ||
                (s.phone ?? '').toLowerCase().contains(q) ||
                (s.address ?? '').toLowerCase().contains(q);
          }).toList();

    final content = vm.isLoading && vm.suppliers.isEmpty
        ? const LoadingWidget(message: 'Đang tải danh sách nhà cung cấp...')
        : vm.errorMessage != null && vm.suppliers.isEmpty
            ? EmptyStateWidget(
                icon: Icons.cloud_off_rounded,
                title: 'Không tải được nhà cung cấp',
                subtitle: vm.errorMessage,
                action: LgButton(
                  label: 'Thử lại',
                  icon: Icons.refresh_rounded,
                  onPressed: vm.loadSuppliers,
                ),
              )
            : Padding(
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
                            label: 'Tìm nhà cung cấp',
                            hint: 'Tên, số điện thoại, địa chỉ...',
                            prefixIcon: Icons.search_rounded,
                            onChanged: (v) => setState(() => _searchText = v),
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${filtered.length} nhà cung cấp',
                              style: LgText.caption(lg),
                            ),
                            const SizedBox(width: 12),
                            LgButton(
                              label: 'Làm mới',
                              icon: Icons.refresh_rounded,
                              variant: LgButtonVariant.secondary,
                              onPressed: vm.loadSuppliers,
                            ),
                            if (isManager) ...[
                              const SizedBox(width: 8),
                              LgButton(
                                label: 'Thêm nhà cung cấp',
                                icon: Icons.add_rounded,
                                onPressed: () => _showSupplierModal(context),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: LgCard(
                        padded: false,
                        child: SingleChildScrollView(
                          child: LgDataTable<SupplierModel>(
                            minWidth: 680,
                            rows: filtered,
                            emptyWidget: const Padding(
                              padding: EdgeInsets.all(32),
                              child: EmptyStateWidget(
                                icon: Icons.local_shipping_outlined,
                                title: 'Chưa có nhà cung cấp nào',
                              ),
                            ),
                            columns: [
                              LgTableColumn(
                                header: 'ID',
                                width: 68,
                                cell: (_, s) => Text(
                                  '#${s.id}',
                                  style: LgText.tabular(lg, color: lg.ink2),
                                ),
                              ),
                              LgTableColumn(
                                header: 'Tên Nhà Cung Cấp',
                                flex: 2,
                                cell: (_, s) =>
                                    Text(s.name, style: LgText.headline(lg)),
                              ),
                              LgTableColumn(
                                header: 'Số Điện Thoại',
                                width: 140,
                                cell: (_, s) => Text(
                                  (s.phone != null && s.phone!.isNotEmpty)
                                      ? s.phone!
                                      : '-',
                                  style: LgText.tabular(lg, color: lg.ink2),
                                ),
                              ),
                              LgTableColumn(
                                header: 'Địa Chỉ',
                                flex: 3,
                                cell: (_, s) => Text(
                                  (s.address != null && s.address!.isNotEmpty)
                                      ? s.address!
                                      : '-',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: LgText.callout(lg),
                                ),
                              ),
                              if (isManager)
                                LgTableColumn(
                                  header: 'Thao Tác',
                                  width: 100,
                                  align: TextAlign.end,
                                  cell: (_, s) => Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: 'Sửa',
                                        icon: Icon(Icons.edit_outlined,
                                            size: 17, color: lg.ink2),
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () => _showSupplierModal(
                                          context,
                                          existing: s,
                                        ),
                                      ),
                                      IconButton(
                                        tooltip: 'Xóa',
                                        icon: Icon(Icons.delete_outline_rounded,
                                            size: 17, color: lg.dangerText),
                                        visualDensity: VisualDensity.compact,
                                        onPressed: () async {
                                          final ok = await showLgConfirmDialog(
                                            context: context,
                                            title: 'Xóa nhà cung cấp',
                                            message:
                                                'Bạn có chắc muốn xóa "${s.name}"?',
                                            confirmLabel: 'Xóa',
                                            destructive: true,
                                          );
                                          if (!ok || !context.mounted) return;
                                          final err =
                                              await vm.deleteSupplier(s.id);
                                          if (context.mounted) {
                                            context.showSnack(
                                              err ?? 'Đã xóa nhà cung cấp',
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
                      ),
                    ),
                  ],
                ),
              );

    if (!widget.standalone) return content;
    return Scaffold(
      appBar: AppBar(title: const Text('Nhà cung cấp')),
      body: content,
    );
  }
}
