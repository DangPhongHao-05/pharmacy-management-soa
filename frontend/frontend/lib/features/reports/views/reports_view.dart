import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../app/theme/lg_tokens.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../models/inventory_alert_model.dart';
import '../../../shared/extensions/format_extensions.dart';
import '../../../shared/widgets/empty_state_widget.dart';
import '../../../shared/widgets/lg/lg_widgets.dart';
import '../viewmodels/reports_viewmodel.dart';

class ReportsView extends StatefulWidget {
  final bool standalone;

  const ReportsView({super.key, this.standalone = false});

  @override
  State<ReportsView> createState() => _ReportsViewState();
}

class _ReportsViewState extends State<ReportsView> {
  int _tab = 0; // 0 = Doanh thu, 1 = Tồn kho

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (!mounted) return;
      final vm = context.read<ReportsViewModel>();
      vm.loadReports();
      vm.loadInventoryReport();
    });
  }

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final vm = context.watch<ReportsViewModel>();
    final pad = LgSpacing.pagePad(context);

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
              LgSegmentedControl<int>(
                items: const [
                  (0, 'Doanh thu & Bán hàng'),
                  (1, 'Báo cáo tồn kho'),
                ],
                value: _tab,
                onChanged: (v) {
                  setState(() => _tab = v);
                  if (v == 1 && vm.inventoryReport == null) {
                    vm.loadInventoryReport();
                  }
                },
              ),
              LgButton(
                label: 'Làm mới',
                icon: Icons.refresh_rounded,
                variant: LgButtonVariant.secondary,
                onPressed: () {
                  vm.loadReports();
                  vm.loadInventoryReport();
                },
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _tab == 0
                ? _buildRevenueTab(context, vm, lg)
                : _buildInventoryTab(context, vm, lg),
          ),
        ],
      ),
    );

    if (!widget.standalone) return content;
    return Scaffold(
      appBar: AppBar(title: const Text('Thống kê & Báo cáo')),
      body: content,
    );
  }

  Widget _buildRevenueTab(
    BuildContext context,
    ReportsViewModel vm,
    LgColors lg,
  ) {
    final data = vm.summary;
    if (vm.isLoading && data == null) {
      return const LoadingWidget(message: 'Đang tổng hợp báo cáo...');
    }
    if (vm.errorMessage != null && data == null) {
      return EmptyStateWidget(
        icon: Icons.cloud_off_rounded,
        title: 'Không tải được dữ liệu báo cáo',
        subtitle: vm.errorMessage,
        action: LgButton(
          label: 'Thử lại',
          icon: Icons.refresh_rounded,
          onPressed: vm.loadReports,
        ),
      );
    }
    if (data == null) return const SizedBox.shrink();

    final maxVal = data.revenuePoints.fold<double>(
      1,
      (m, e) => math.max(m, math.max(e.revenue, e.importCost)),
    );
    final maxTop = data.topMedicines.fold<double>(
      1,
      (m, e) => math.max(m, e.revenue),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 900
            ? 3
            : constraints.maxWidth >= 480
                ? 2
                : 1;
        final gap = LgSpacing.appGap;
        final cardW = (constraints.maxWidth - (cols - 1) * gap) / cols;

        return ListView(
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                LgSegmentedControl<int>(
                  items: const [
                    (7, '7 ngày'),
                    (14, '14 ngày'),
                    (30, '30 ngày'),
                    (90, '90 ngày'),
                  ],
                  value: vm.days,
                  onChanged: vm.setDays,
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: vm.completedOnly,
                      onChanged: vm.setCompletedOnly,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Chỉ đơn đã thanh toán',
                      style: LgText.callout(lg, color: lg.ink),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                SizedBox(
                  width: cardW,
                  child: LgMetric(
                    label: 'Doanh thu hôm nay',
                    value: data.todayRevenue.toVnd(),
                    icon: Icons.payments_outlined,
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: LgMetric(
                    label: 'Doanh thu tháng này',
                    value: data.monthRevenue.toVnd(),
                    icon: Icons.calendar_month_outlined,
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: LgMetric(
                    label: 'Đơn bán hôm nay',
                    value: '${data.todayOrders}',
                    icon: Icons.receipt_long_outlined,
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: LgMetric(
                    label: 'Tổng danh mục thuốc',
                    value: '${data.totalMedicines}',
                    icon: Icons.medication_outlined,
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: LgMetric(
                    label: 'Lô sắp hết hạn',
                    value: '${data.expiringSoonCount}',
                    badgeTone: data.expiringSoonCount > 0
                        ? LgTone.warning
                        : LgTone.success,
                    badgeLabel:
                        data.expiringSoonCount > 0 ? 'Cần chú ý' : 'Ổn định',
                    icon: Icons.event_busy_outlined,
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: LgMetric(
                    label: 'Thuốc tồn kho thấp',
                    value: '${data.lowStockCount}',
                    badgeTone: data.lowStockCount > 0
                        ? LgTone.danger
                        : LgTone.success,
                    badgeLabel: data.lowStockCount > 0 ? 'Sắp hết' : 'Đủ hàng',
                    icon: Icons.inventory_2_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (constraints.maxWidth >= 960)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: _buildRevenueChartCard(data, maxVal, lg),
                  ),
                  SizedBox(width: gap),
                  Expanded(
                    flex: 1,
                    child: _buildTopMedicinesCard(data, maxTop, lg),
                  ),
                ],
              )
            else ...[
              _buildRevenueChartCard(data, maxVal, lg),
              SizedBox(height: gap),
              _buildTopMedicinesCard(data, maxTop, lg),
            ],
          ],
        );
      },
    );
  }

  Widget _buildRevenueChartCard(
    dynamic data,
    double maxVal,
    LgColors lg,
  ) {
    final points = data.revenuePoints as List;
    final step = points.length > 18
        ? 6
        : points.length > 10
            ? 3
            : 1;

    return LgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LgCardHeader(
            title: 'Doanh thu & Chi phí nhập kho',
            caption: 'Đơn vị: VNĐ',
            action: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _LegendDot(color: lg.chart[0], label: 'Doanh thu', lg: lg),
                const SizedBox(width: 12),
                _LegendDot(color: lg.chart[1], label: 'Nhập kho', lg: lg),
              ],
            ),
          ),
          SizedBox(
            height: 220,
            child: points.isEmpty
                ? Center(
                    child: Text('Chưa có dữ liệu', style: LgText.callout(lg)),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (int i = 0; i < points.length; i++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Expanded(
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Flexible(
                                        child: Tooltip(
                                          message:
                                              '${points[i].label}\nDoanh thu: ${(points[i].revenue as double).toVnd()}',
                                          child: Container(
                                            constraints: const BoxConstraints(
                                              maxWidth: 18,
                                            ),
                                            height: math.max(
                                              2,
                                              (points[i].revenue / maxVal) * 180,
                                            ),
                                            decoration: BoxDecoration(
                                              color: lg.chart[0],
                                              borderRadius:
                                                  const BorderRadius.vertical(
                                                top: Radius.circular(3),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      Flexible(
                                        child: Tooltip(
                                          message:
                                              '${points[i].label}\nNhập kho: ${(points[i].importCost as double).toVnd()}',
                                          child: Container(
                                            constraints: const BoxConstraints(
                                              maxWidth: 18,
                                            ),
                                            height: math.max(
                                              2,
                                              (points[i].importCost / maxVal) *
                                                  180,
                                            ),
                                            decoration: BoxDecoration(
                                              color: lg.chart[1],
                                              borderRadius:
                                                  const BorderRadius.vertical(
                                                top: Radius.circular(3),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 6),
                                SizedBox(
                                  height: 16,
                                  child: Text(
                                    i % step == 0 ? points[i].label : '',
                                    maxLines: 1,
                                    overflow: TextOverflow.clip,
                                    style: LgText.caption(lg),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopMedicinesCard(
    dynamic data,
    double maxTop,
    LgColors lg,
  ) {
    final top = data.topMedicines as List;
    return LgCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const LgCardHeader(
            title: 'Thuốc bán chạy',
            caption: 'Theo doanh thu trong 30 ngày',
          ),
          if (top.isEmpty)
            Text('Chưa có dữ liệu bán hàng.', style: LgText.callout(lg))
          else
            for (final item in top) ...[
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.medicineName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: LgText.callout(lg, color: lg.ink),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          (item.revenue as double).toVnd(),
                          style: LgText.tabular(lg,
                              fontSize: 13, color: lg.ink2),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: LgRadius.pillAll,
                      child: LinearProgressIndicator(
                        value: ((item.revenue as double) / maxTop).clamp(0, 1),
                        minHeight: 6,
                        backgroundColor: lg.ink.withValues(alpha: 0.08),
                        valueColor: AlwaysStoppedAnimation<Color>(lg.chart[0]),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Đã bán: ${item.soldQuantity} đơn vị cơ sở',
                      style: LgText.caption(lg),
                    ),
                  ],
                ),
              ),
            ],
        ],
      ),
    );
  }

  Widget _buildInventoryTab(
    BuildContext context,
    ReportsViewModel vm,
    LgColors lg,
  ) {
    if (vm.isInventoryLoading && vm.inventoryReport == null) {
      return const LoadingWidget(message: 'Đang tải báo cáo tồn kho...');
    }
    final inv = vm.inventoryReport;
    if (inv == null) {
      return EmptyStateWidget(
        icon: Icons.inventory_2_outlined,
        title: 'Chưa có dữ liệu báo cáo tồn kho',
        action: LgButton(
          label: 'Tải lại',
          onPressed: () => vm.loadInventoryReport(),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final cols = constraints.maxWidth >= 720 ? 3 : 1;
        final gap = LgSpacing.appGap;
        final cardW = (constraints.maxWidth - (cols - 1) * gap) / cols;

        return ListView(
          children: [
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                SizedBox(
                  width: 165,
                  child: DropdownButtonFormField<int>(
                    initialValue: vm.expiringDays,
                    isExpanded: true,
                    decoration:
                        const InputDecoration(labelText: 'Cảnh báo trước'),
                    items: const [
                      DropdownMenuItem(value: 30, child: Text('30 ngày')),
                      DropdownMenuItem(value: 60, child: Text('60 ngày')),
                      DropdownMenuItem(value: 90, child: Text('90 ngày')),
                      DropdownMenuItem(value: 180, child: Text('180 ngày')),
                    ],
                    onChanged: (v) {
                      if (v != null) vm.loadInventoryReport(expiringDays: v);
                    },
                  ),
                ),
                SizedBox(
                  width: 165,
                  child: DropdownButtonFormField<int>(
                    initialValue: vm.lowStockThreshold,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Ngưỡng tồn'),
                    items: const [
                      DropdownMenuItem(value: 20, child: Text('< 20 đơn vị')),
                      DropdownMenuItem(value: 50, child: Text('< 50 đơn vị')),
                      DropdownMenuItem(value: 100, child: Text('< 100 đơn vị')),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        vm.loadInventoryReport(lowStockThreshold: v);
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                SizedBox(
                  width: cardW,
                  child: LgMetric(
                    label: 'Tổng số thuốc',
                    value: '${inv.totalMedicines}',
                    icon: Icons.medication_outlined,
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: LgMetric(
                    label: 'Lô sắp hết hạn',
                    value: '${inv.expiringSoonCount}',
                    badgeLabel:
                        inv.expiringSoonCount > 0 ? 'Cần xử lý' : 'Ổn định',
                    badgeTone: inv.expiringSoonCount > 0
                        ? LgTone.warning
                        : LgTone.success,
                    icon: Icons.event_busy_outlined,
                  ),
                ),
                SizedBox(
                  width: cardW,
                  child: LgMetric(
                    label: 'Thuốc tồn kho thấp',
                    value: '${inv.lowStockCount}',
                    badgeLabel:
                        inv.lowStockCount > 0 ? 'Sắp hết' : 'Đủ hàng',
                    badgeTone:
                        inv.lowStockCount > 0 ? LgTone.danger : LgTone.success,
                    icon: Icons.inventory_2_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            LgCard(
              padded: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
                    child: LgCardHeader(
                      title: 'Danh sách lô sắp hết hạn',
                      caption: 'Từ API /api/report/inventory',
                      padding: EdgeInsets.zero,
                    ),
                  ),
                  LgDataTable<ExpiryAlertBatchModel>(
                    minWidth: 640,
                    rows: inv.expiringBatches,
                    emptyWidget: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Không có lô nào sắp hết hạn.',
                        textAlign: TextAlign.center,
                        style: LgText.callout(lg),
                      ),
                    ),
                    columns: [
                      LgTableColumn(
                        header: 'Thuốc',
                        flex: 2,
                        cell: (_, b) =>
                            Text(b.medicineName, style: LgText.headline(lg)),
                      ),
                      LgTableColumn(
                        header: 'Số Lô',
                        width: 110,
                        cell: (_, b) =>
                            Text(b.batchNumber, style: LgText.callout(lg)),
                      ),
                      LgTableColumn(
                        header: 'HSD',
                        width: 105,
                        cell: (_, b) => Text(
                          b.expiryDate.toDdMmYyyy(),
                          style: LgText.callout(lg),
                        ),
                      ),
                      LgTableColumn(
                        header: 'Tồn Kho',
                        width: 100,
                        align: TextAlign.end,
                        cell: (_, b) => Text(
                          '${b.quantity} ${b.baseUnit}',
                          style: LgText.tabular(lg),
                        ),
                      ),
                      LgTableColumn(
                        header: 'Trạng Thái',
                        width: 120,
                        cell: (_, b) => LgBadge(
                          label: b.daysUntilExpiry <= 0
                              ? 'Đã hết hạn'
                              : 'Còn ${b.daysUntilExpiry} ngày',
                          tone: b.daysUntilExpiry <= 0
                              ? LgTone.danger
                              : LgTone.warning,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            LgCard(
              padded: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(20, 16, 20, 12),
                    child: LgCardHeader(
                      title: 'Danh sách thuốc tồn kho thấp',
                      caption: 'Cần lên kế hoạch nhập hàng bổ sung',
                      padding: EdgeInsets.zero,
                    ),
                  ),
                  LgDataTable<LowStockAlertModel>(
                    minWidth: 520,
                    rows: inv.lowStockItems,
                    emptyWidget: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Tất cả thuốc đều đạt định mức tồn kho.',
                        textAlign: TextAlign.center,
                        style: LgText.callout(lg),
                      ),
                    ),
                    columns: [
                      LgTableColumn(
                        header: 'Thuốc',
                        flex: 2,
                        cell: (_, i) =>
                            Text(i.medicineName, style: LgText.headline(lg)),
                      ),
                      LgTableColumn(
                        header: 'Khả Dụng',
                        width: 110,
                        align: TextAlign.end,
                        cell: (_, i) => Text(
                          '${i.availableQuantity} ${i.baseUnit}',
                          style: LgText.tabular(
                            lg,
                            weight: FontWeight.w600,
                            color: lg.dangerText,
                          ),
                        ),
                      ),
                      LgTableColumn(
                        header: 'Ngưỡng',
                        width: 100,
                        align: TextAlign.end,
                        cell: (_, i) => Text(
                          '${i.threshold}',
                          style: LgText.tabular(lg, color: lg.ink2),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final String label;
  final LgColors lg;

  const _LegendDot({
    required this.color,
    required this.label,
    required this.lg,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: LgText.subhead(lg)),
      ],
    );
  }
}
