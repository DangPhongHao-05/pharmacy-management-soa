import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/extensions/format_extensions.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../viewmodels/reports_viewmodel.dart';

class ReportsView extends StatefulWidget {
  const ReportsView({super.key});

  @override
  State<ReportsView> createState() => _ReportsViewState();
}

class _ReportsViewState extends State<ReportsView> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<ReportsViewModel>().loadReports();
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ReportsViewModel>();
    final data = vm.summary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Thống kê & Báo cáo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: vm.loadReports,
          ),
        ],
      ),
      body: vm.isLoading
          ? const LoadingWidget(message: 'Đang tổng hợp báo cáo...')
          : vm.errorMessage != null || data == null
              ? EmptyStateWidget(
                  icon: Icons.cloud_off_rounded,
                  title: 'Không tải được dữ liệu báo cáo',
                  subtitle: vm.errorMessage,
                  action: ElevatedButton.icon(
                    onPressed: vm.loadReports,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('Thử lại'),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final contentWidth =
                        (constraints.maxWidth - 32).clamp(240.0, 1200.0);
                    final cols = constraints.maxWidth >= 900
                        ? 3
                        : constraints.maxWidth >= 340
                            ? 2
                            : 1;
                    final cardWidth = (contentWidth - (cols - 1) * 12) / cols;

                    final maxVal = data.revenuePoints.fold<double>(
                      1,
                      (m, e) => math.max(
                        m,
                        math.max(e.revenue, e.importCost),
                      ),
                    );
                    final showLabelsEvery =
                        data.revenuePoints.length > 14 ? 4 : data.revenuePoints.length > 7 ? 2 : 1;

                    return Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 1200),
                        child: ListView(
                          padding: const EdgeInsets.all(16),
                          children: [
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                for (final d in const [7, 14, 30])
                                  ChoiceChip(
                                    label: Text('$d ngày'),
                                    selected: vm.days == d,
                                    onSelected: (_) => vm.setDays(d),
                                  ),
                                const SizedBox(width: 8),
                                FilterChip(
                                  label: const Text('Chỉ đơn đã thanh toán'),
                                  selected: vm.completedOnly,
                                  onSelected: vm.setCompletedOnly,
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            Wrap(
                              spacing: 12,
                              runSpacing: 12,
                              children: [
                                _MetricCard(
                                  width: cardWidth,
                                  title: 'Doanh thu hôm nay',
                                  value: data.todayRevenue.toVnd(),
                                  icon: Icons.payments_outlined,
                                  color: AppColors.primary,
                                ),
                                _MetricCard(
                                  width: cardWidth,
                                  title: 'Doanh thu tháng',
                                  value: data.monthRevenue.toVnd(),
                                  icon: Icons.trending_up_rounded,
                                  color: AppColors.success,
                                ),
                                _MetricCard(
                                  width: cardWidth,
                                  title: 'Đơn bán hôm nay',
                                  value: '${data.todayOrders} đơn',
                                  icon: Icons.receipt_long_outlined,
                                  color: AppColors.secondary,
                                ),
                                _MetricCard(
                                  width: cardWidth,
                                  title: 'Tổng danh mục thuốc',
                                  value: '${data.totalMedicines} thuốc',
                                  icon: Icons.medication_outlined,
                                  color: AppColors.info,
                                ),
                                _MetricCard(
                                  width: cardWidth,
                                  title: 'Lô sắp hết hạn',
                                  value: '${data.expiringSoonCount} lô',
                                  icon: Icons.warning_amber_rounded,
                                  color: AppColors.warning,
                                ),
                                _MetricCard(
                                  width: cardWidth,
                                  title: 'Thuốc tồn thấp',
                                  value: '${data.lowStockCount} thuốc',
                                  icon: Icons.inventory_2_outlined,
                                  color: AppColors.error,
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Doanh thu & Nhập hàng ${vm.days} ngày gần nhất',
                                      style: context.textTheme.titleMedium
                                          ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    SizedBox(
                                      height: 190,
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: List.generate(
                                          data.revenuePoints.length,
                                          (index) {
                                            final pt =
                                                data.revenuePoints[index];
                                            final revH =
                                                (pt.revenue / maxVal) * 135;
                                            final impH =
                                                (pt.importCost / maxVal) * 135;
                                            final barWidth =
                                                data.revenuePoints.length > 14
                                                    ? 5.0
                                                    : 10.0;
                                            final showLabel =
                                                index % showLabelsEvery == 0 ||
                                                    index ==
                                                        data.revenuePoints
                                                                .length -
                                                            1;

                                            return Expanded(
                                              child: Tooltip(
                                                message:
                                                    '${pt.label}\nDoanh thu: ${pt.revenue.toVnd()}\nNhập kho: ${pt.importCost.toVnd()}',
                                                child: Column(
                                                  mainAxisAlignment:
                                                      MainAxisAlignment.end,
                                                  children: [
                                                    Row(
                                                      mainAxisAlignment:
                                                          MainAxisAlignment
                                                              .center,
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .end,
                                                      children: [
                                                        Container(
                                                          width: barWidth,
                                                          height: math.max(
                                                            4,
                                                            revH,
                                                          ),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: AppColors
                                                                .primary,
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                              4,
                                                            ),
                                                          ),
                                                        ),
                                                        SizedBox(
                                                          width: data.revenuePoints
                                                                      .length >
                                                                  14
                                                              ? 1.5
                                                              : 3,
                                                        ),
                                                        Container(
                                                          width: barWidth,
                                                          height: math.max(
                                                            4,
                                                            impH,
                                                          ),
                                                          decoration:
                                                              BoxDecoration(
                                                            color: AppColors
                                                                .secondary
                                                                .withValues(
                                                              alpha: 0.7,
                                                            ),
                                                            borderRadius:
                                                                BorderRadius
                                                                    .circular(
                                                              4,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                    const SizedBox(height: 8),
                                                    Text(
                                                      showLabel ? pt.label : '',
                                                      style: context
                                                          .textTheme.labelSmall,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.visible,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    const Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        _LegendDot(
                                          color: AppColors.primary,
                                          label: 'Doanh thu',
                                        ),
                                        SizedBox(width: 20),
                                        _LegendDot(
                                          color: AppColors.secondary,
                                          label: 'Nhập kho',
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Top thuốc bán chạy',
                                      style: context.textTheme.titleMedium
                                          ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const Divider(height: 20),
                                    if (data.topMedicines.isEmpty)
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 20,
                                        ),
                                        child: Center(
                                          child: Text(
                                            'Chưa có dữ liệu thuốc bán ra trong kỳ',
                                            style: context.textTheme.bodyMedium
                                                ?.copyWith(
                                              color: context.colors.onSurface
                                                  .withValues(alpha: 0.6),
                                            ),
                                          ),
                                        ),
                                      )
                                    else
                                      ...data.topMedicines.map(
                                        (m) => Padding(
                                          padding: const EdgeInsets.symmetric(
                                            vertical: 8,
                                          ),
                                          child: Row(
                                            children: [
                                              CircleAvatar(
                                                backgroundColor: AppColors
                                                    .primary
                                                    .withValues(alpha: 0.12),
                                                child: const Icon(
                                                  Icons.medication_outlined,
                                                  color: AppColors.primary,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      m.medicineName,
                                                      style: const TextStyle(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                    Text(
                                                      'Đã bán: ${m.soldQuantity} đơn vị',
                                                      style: context
                                                          .textTheme.bodySmall,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                m.revenue.toVnd(),
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color: AppColors.primary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  final double width;
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _MetricCard({
    required this.width,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 10),
              Text(
                title,
                style: context.textTheme.bodySmall?.copyWith(
                  color: context.colors.onSurface.withValues(alpha: 0.65),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  value,
                  style: context.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;

  const _LegendDot({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: context.textTheme.labelMedium),
      ],
    );
  }
}
