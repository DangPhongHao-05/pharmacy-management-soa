import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/custom_text_field.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../models/supplier_model.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../viewmodels/suppliers_viewmodel.dart';

class SuppliersView extends StatefulWidget {
  const SuppliersView({super.key});

  @override
  State<SuppliersView> createState() => _SuppliersViewState();
}

class _SuppliersViewState extends State<SuppliersView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<SuppliersViewModel>().loadSuppliers();
    });
  }

  void _showSupplierDialog(BuildContext context, {SupplierModel? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final addressCtrl = TextEditingController(text: existing?.address ?? '');
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Thêm nhà cung cấp' : 'Sửa nhà cung cấp'),
        content: Form(
          key: formKey,
          child: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CustomTextField(
                    controller: nameCtrl,
                    label: 'Tên nhà cung cấp',
                    validator: (v) =>
                        Validators.requiredField(v, label: 'Tên nhà cung cấp'),
                  ),
                  const SizedBox(height: 12),
                  CustomTextField(
                    controller: phoneCtrl,
                    label: 'Số điện thoại',
                    keyboardType: TextInputType.phone,
                    validator: Validators.phone,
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
              final err = await context.read<SuppliersViewModel>().saveSupplier(
                    id: existing?.id,
                    name: nameCtrl.text.trim(),
                    phone: phoneCtrl.text.trim(),
                    address: addressCtrl.text.trim(),
                  );
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                context.showSnack(
                  err ?? 'Đã lưu nhà cung cấp',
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
    final vm = context.watch<SuppliersViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Quản lý nhà cung cấp')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: vm.isLoading
              ? const LoadingWidget(message: 'Đang tải nhà cung cấp...')
              : vm.errorMessage != null
                  ? EmptyStateWidget(
                      icon: Icons.cloud_off_rounded,
                      title: 'Không kết nối được Core Service',
                      subtitle: vm.errorMessage,
                      action: ElevatedButton.icon(
                        onPressed: vm.loadSuppliers,
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Thử lại'),
                      ),
                    )
                  : vm.suppliers.isEmpty
                  ? const EmptyStateWidget(
                      icon: Icons.local_shipping_outlined,
                      title: 'Chưa có nhà cung cấp nào',
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
                      itemCount: vm.suppliers.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final s = vm.suppliers[index];
                        return Card(
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor:
                                  AppColors.secondary.withValues(alpha: 0.14),
                              child: const Icon(
                                Icons.business_outlined,
                                color: AppColors.secondary,
                              ),
                            ),
                            title: Text(
                              s.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w600),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(
                              '${s.phone ?? 'Chưa có SĐT'}\n${s.address ?? 'Chưa có địa chỉ'}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            isThreeLine: true,
                            trailing: PopupMenuButton<String>(
                              onSelected: (action) async {
                                if (action == 'edit') {
                                  _showSupplierDialog(context, existing: s);
                                } else if (action == 'delete') {
                                  final err = await vm.deleteSupplier(s.id);
                                  if (context.mounted) {
                                    context.showSnack(
                                      err ?? 'Đã xóa nhà cung cấp',
                                      isError: err != null,
                                    );
                                  }
                                }
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                    value: 'edit', child: Text('Sửa')),
                                PopupMenuItem(
                                    value: 'delete', child: Text('Xóa')),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showSupplierDialog(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Thêm NCC'),
      ),
    );
  }
}
