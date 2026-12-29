import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/theme/lg_tokens.dart';
import '../../../core/widgets/loading_widget.dart';
import '../../../models/report_analytics_model.dart';
import '../../../shared/extensions/context_extensions.dart';
import '../../../shared/extensions/format_extensions.dart';
import '../../../shared/utils/csv_export.dart';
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
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) context.read<ReportsViewModel>().loadActiveTab();
    });
  }

  (String label, LgTone tone) _tierBadge(String? tier, int daysLeft) {
    if (tier == 'EXPIRED' || daysLeft <= 0) {
      return ('Đã hết hạn', LgTone.danger);
    }
    if (tier == 'D1_30' || daysLeft <= 30) {
      return ('1–30 ngày', LgTone.danger);
    }
    if (tier == 'D31_60' || daysLeft <= 60) {
      return ('31–60 ngày', LgTone.warning);
    }
    return ('61–90 ngày', LgTone.info);
  }

  Future<void> _exportCsv(ReportsViewModel vm) async {
    final stamp = DateTime.now().toIsoDateOnly();
    String? msg;
    switch (vm.activeTab) {
      case ReportTab.sales:
        final data = vm.salesAnalytics;
        if (data == null) return;
        msg = await downloadCsvFile(
          'bao-cao-ban-hang-$stamp.csv',
          ['Tên thuốc', 'Số lượng (đơn vị gốc)', 'Doanh thu'],
          data.topMedicines
              .map((m) => [m.medicineName, m.soldQuantity, m.revenue])
              .toList(),
        );
        break;
      case ReportTab.profit:
        final data = vm.profitAnalytics;
        if (data == null) return;
        msg = await downloadCsvFile(
          'bao-cao-loi-nhuan-$stamp.csv',
          [
            'Thuốc',
            'SL cơ sở',
            'Doanh thu thuần',
            'Giá vốn (COGS)',
            'Lợi nhuận gộp',
            'Biên LN (%)',
          ],
          data.topProfitMedicines
              .map(
                (m) => [
                  m.medicineName,
                  m.soldQuantityBase,
                  m.revenue,
                  m.cogs,
                  m.grossProfit,
                  m.grossMarginPct,
                ],
              )
              .toList(),
        );
        break;
      case ReportTab.payments:
        final data = vm.salesAnalytics;
        if (data == null) return;
        msg = await downloadCsvFile(
          'bao-cao-thanh-toan-$stamp.csv',
          ['Phương thức', 'Số giao dịch', 'Số tiền', 'Tỷ trọng (%)'],
          data.paymentBreakdown
              .map((p) => [p.label, p.transactions, p.amount, p.sharePct])
              .toList(),
        );
        break;
      case ReportTab.inventory:
        final data = vm.inventoryAnalytics;
        if (data == null) return;
        msg = await downloadCsvFile(
          'bao-cao-ton-kho-hsd-$stamp.csv',
          [
            'Tên thuốc',
            'Số lô',
            'Tồn kho',
            'Hạn sử dụng',
            'Số ngày còn lại',
            'Mức cảnh báo',
          ],
          data.expiringBatches
              .map(
                (b) => [
                  b.medicineName,
                  b.batchNumber,
                  b.quantity,
                  b.expiryDate.toDdMmYyyy(),
                  b.daysUntilExpiry,
                  b.tier ?? b.alertLevel,
                ],
              )
              .toList(),
        );
        break;
      case ReportTab.procurement:
        final data = vm.procurementAnalytics;
        if (data == null) return;
        msg = await downloadCsvFile(
          'bao-cao-nhap-hang-$stamp.csv',
          ['Nhà cung cấp', 'Số phiếu nhập', 'Tổng tiền nhập', 'Tỷ trọng (%)'],
          data.supplierBreakdown
              .map(
                (s) => [
                  s.supplierName,
                  s.receiptCount,
                  s.totalAmount,
                  s.sharePct,
                ],
              )
              .toList(),
        );
        break;
      case ReportTab.staff:
        final data = vm.salesAnalytics;
        if (data == null) return;
        msg = await downloadCsvFile(
          'bao-cao-nhan-vien-$stamp.csv',
          [
            'Mã NV',
            'Số đơn',
            'Đơn hủy',
            'Giảm giá',
            'Doanh thu thuần',
            'AOV',
            'Cảnh báo',
          ],
          data.staffPerformance
              .map(
                (s) => [
                  s.userId,
                  s.orders,
                  s.cancelledOrders,
                  s.totalDiscount,
                  s.netRevenue,
                  s.averageOrderValue,
                  s.anomalyReasons.join('; '),
                ],
              )
              .toList(),
        );
        break;
    }
    if (mounted) {
      context.showSnack(msg);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final vm = context.watch<ReportsViewModel>();
    final pad = LgSpacing.pagePad(context);

    final content = ListView(
      padding: EdgeInsets.all(pad),
      children: [
        // Header row
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Thống kê & Báo cáo', style: LgText.largeTitle(lg)),
                const SizedBox(height: 2),
                Text(
                  'Phân tích doanh thu, khung giờ cao điểm, thanh toán, tồn kho/HSD, nhập hàng, nhân viên và hội viên Zalo',
                  style: LgText.callout(lg),
                ),
              ],
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                LgButton(
                  label: 'Xuất CSV',
                  icon: Icons.download_outlined,
                  variant: LgButtonVariant.secondary,
                  onPressed: vm.isLoading ? null : () => _exportCsv(vm),
                ),
                const SizedBox(width: 8),
                LgButton(
                  label: 'Làm mới',
                  icon: Icons.refresh_rounded,
                  variant: LgButtonVariant.secondary,
                  loading: vm.isLoading,
                  onPressed: vm.loadActiveTab,
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 6-tab bar
        LgSegmentedControl<ReportTab>(
          items: const [
            (ReportTab.sales, 'Bán hàng'),
            (ReportTab.profit, 'Lợi nhuận & Tài chính'),
            (ReportTab.payments, 'Thanh toán'),
            (ReportTab.inventory, 'Tồn kho & HSD'),
            (ReportTab.procurement, 'Nhập hàng & NCC'),
            (ReportTab.staff, 'Nhân viên & Hội viên'),
          ],
          value: vm.activeTab,
          onChanged: vm.setTab,
        ),
        const SizedBox(height: 14),

        // Filter bar
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 10,
          children: [
            if (vm.activeTab != ReportTab.inventory)
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 195,
                    child: DropdownButtonFormField<ReportPeriodPreset>(
                      key: ValueKey('preset-${vm.preset}'),
                      initialValue: vm.preset,
                      isExpanded: true,
                      decoration:
                          const InputDecoration(labelText: 'Kỳ báo cáo'),
                      items: const [
                        DropdownMenuItem(
                          value: ReportPeriodPreset.today,
                          child: Text('Hôm nay'),
                        ),
                        DropdownMenuItem(
                          value: ReportPeriodPreset.d7,
                          child: Text('7 ngày qua'),
                        ),
                        DropdownMenuItem(
                          value: ReportPeriodPreset.d30,
                          child: Text('30 ngày qua'),
                        ),
                        DropdownMenuItem(
                          value: ReportPeriodPreset.d90,
                          child: Text('90 ngày qua'),
                        ),
                        DropdownMenuItem(
                          value: ReportPeriodPreset.month,
                          child: Text('Tháng này'),
                        ),
                        DropdownMenuItem(
                          value: ReportPeriodPreset.custom,
                          child: Text('Tùy chọn ngày'),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) vm.setPreset(v);
                      },
                    ),
                  ),
                  if (vm.preset == ReportPeriodPreset.custom)
                    LgButton(
                      label:
                          '${vm.customFrom.toDdMmYyyy()} — ${vm.customTo.toDdMmYyyy()}',
                      icon: Icons.date_range_outlined,
                      variant: LgButtonVariant.secondary,
                      size: LgButtonSize.md,
                      onPressed: () async {
                        final picked = await showDateRangePicker(
                          context: context,
                          firstDate: DateTime(2020),
                          lastDate:
                              DateTime.now().add(const Duration(days: 1)),
                          initialDateRange: DateTimeRange(
                            start: vm.customFrom,
                            end: vm.customTo,
                          ),
                        );
                        if (picked != null) {
                          await vm.setCustomRange(picked.start, picked.end);
                        }
                      },
                    ),
                ],
              )
            else
              Wrap(
                spacing: 10,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  SizedBox(
                    width: 170,
                    child: DropdownButtonFormField<int>(
                      key: ValueKey('exp-${vm.expiringDays}'),
                      initialValue: vm.expiringDays,
                      isExpanded: true,
                      decoration:
                          const InputDecoration(labelText: 'Cảnh báo HSD'),
                      items: const [
                        DropdownMenuItem(value: 30, child: Text('30 ngày')),
                        DropdownMenuItem(value: 60, child: Text('60 ngày')),
                        DropdownMenuItem(value: 90, child: Text('90 ngày')),
                        DropdownMenuItem(value: 180, child: Text('180 ngày')),
                      ],
                      onChanged: (v) {
                        if (v != null) vm.setExpiringDays(v);
                      },
                    ),
                  ),
                  SizedBox(
                    width: 170,
                    child: DropdownButtonFormField<int>(
                      key: ValueKey('low-${vm.lowStockThreshold}'),
                      initialValue: vm.lowStockThreshold,
                      isExpanded: true,
                      decoration:
                          const InputDecoration(labelText: 'Ngưỡng tồn thấp'),
                      items: const [
                        DropdownMenuItem(value: 20, child: Text('< 20')),
                        DropdownMenuItem(value: 50, child: Text('< 50')),
                        DropdownMenuItem(value: 100, child: Text('< 100')),
                      ],
                      onChanged: (v) {
                        if (v != null) vm.setLowStockThreshold(v);
                      },
                    ),
                  ),
                ],
              ),
            if (vm.activeTab == ReportTab.sales ||
                vm.activeTab == ReportTab.profit ||
                vm.activeTab == ReportTab.payments ||
                vm.activeTab == ReportTab.staff)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: vm.completedOnly,
                    onChanged: vm.setCompletedOnly,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Chỉ tính đơn hoàn tất',
                    style: LgText.callout(lg, color: lg.ink),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 18),

        // Body content
        if (vm.isLoading)
          const SizedBox(
            height: 280,
            child: LoadingWidget(message: 'Đang tổng hợp báo cáo…'),
          )
        else if (vm.errorMessage != null)
          LgCard(
            child: EmptyStateWidget(
              icon: Icons.cloud_off_rounded,
              title: 'Không tải được dữ liệu báo cáo',
              subtitle: vm.errorMessage,
              action: LgButton(
                label: 'Thử lại',
                icon: Icons.refresh_rounded,
                onPressed: vm.loadActiveTab,
              ),
            ),
          )
        else
          switch (vm.activeTab) {
            ReportTab.sales => _buildSalesTab(vm, lg),
            ReportTab.profit => _buildProfitTab(vm, lg),
            ReportTab.payments => _buildPaymentsTab(vm, lg),
            ReportTab.inventory => _buildInventoryTab(vm, lg),
            ReportTab.procurement => _buildProcurementTab(vm, lg),
            ReportTab.staff => _buildStaffTab(vm, lg),
          },
      ],
    );

    if (!widget.standalone) return content;
    return Scaffold(
      appBar: AppBar(title: const Text('Thống kê & Báo cáo')),
      body: content,
    );
  }

  Widget _responsiveGrid({
    required List<Widget> children,
    int desktopCols = 4,
    int tabletCols = 2,
    double breakpointDesktop = 1024,
    double breakpointTablet = 520,
  }) {
    return LayoutBuilder(
      builder: (_, constraints) {
        final cols = constraints.maxWidth >= breakpointDesktop
            ? desktopCols
            : constraints.maxWidth >= breakpointTablet
                ? tabletCols
                : 1;
        const gap = LgSpacing.appGap;
        final itemW = (constraints.maxWidth - (cols - 1) * gap) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final c in children) SizedBox(width: itemW, child: c),
          ],
        );
      },
    );
  }

  Widget _buildSalesTab(ReportsViewModel vm, LgColors lg) {
    final data = vm.salesAnalytics;
    if (data == null) return const SizedBox.shrink();

    final revSeries = vm.revenueSeries;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _responsiveGrid(
          children: [
            LgMetric(
              label: 'Doanh thu thuần',
              value: data.netRevenue.toVnd(),
              badgeLabel: data.revenueGrowthPct != null
                  ? '${data.revenueGrowthPct! >= 0 ? '+' : ''}${data.revenueGrowthPct}%'
                  : null,
              badgeTone: (data.revenueGrowthPct ?? 0) >= 0
                  ? LgTone.success
                  : LgTone.danger,
              hint: 'Kỳ trước: ${data.previousNetRevenue.toVnd()}',
            ),
            LgMetric(
              label: 'Doanh thu trước giảm giá',
              value: data.grossRevenue.toVnd(),
              hint: 'Giảm giá: -${data.totalDiscount.toVnd()}',
            ),
            LgMetric(
              label: 'Giá trị đơn TB (AOV)',
              value: data.averageOrderValue.toVnd(),
              hint: 'Tỷ lệ đơn gắn SĐT: ${data.loyaltyOrderRatePct}%',
            ),
            LgMetric(
              label: 'Đơn hoàn tất / Chờ / Hủy',
              value:
                  '${data.completedOrders} / ${data.pendingOrders} / ${data.cancelledOrders}',
              hint: '${data.fromDate} → ${data.toDate}',
            ),
          ],
        ),
        const SizedBox(height: 16),
        _responsiveGrid(
          desktopCols: 2,
          tabletCols: 1,
          breakpointDesktop: 920,
          children: [
            LgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LgCardHeader(
                    title: 'Doanh thu theo ngày',
                    caption: '${revSeries.length} ngày gần nhất',
                  ),
                  LgBarChart(
                    data: revSeries.map((p) => p.revenue).toList(),
                    labels: revSeries.map((p) => p.label).toList(),
                    valueFormatter: (v) => formatShortVnd(v),
                  ),
                ],
              ),
            ),
            LgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const LgCardHeader(
                    title: 'Khung giờ cao điểm',
                    caption: 'Số lượng đơn hàng theo giờ (00h–23h)',
                  ),
                  LgBarChart(
                    data: data.hourlyDistribution
                        .map((h) => h.orders.toDouble())
                        .toList(),
                    labels: data.hourlyDistribution
                        .map((h) => h.hour % 3 == 0 ? h.label : '')
                        .toList(),
                    valueFormatter: (v) => '${v.round()} đơn',
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _responsiveGrid(
          desktopCols: 2,
          tabletCols: 1,
          breakpointDesktop: 920,
          children: [
            LgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const LgCardHeader(
                    title: 'Top 10 thuốc bán chạy',
                    caption: 'Xếp theo doanh thu trong kỳ',
                  ),
                  LgBarList(
                    items: data.topMedicines
                        .map(
                          (m) => LgBarListItem(
                            label: '${m.medicineName} (${m.soldQuantity})',
                            value: m.revenue,
                          ),
                        )
                        .toList(),
                    valueFormatter: (v) => v.toVnd(),
                  ),
                ],
              ),
            ),
            LgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const LgCardHeader(
                    title: 'Doanh thu theo nhóm thuốc',
                    caption: 'Tỷ trọng doanh thu từng danh mục',
                  ),
                  LgBarList(
                    items: data.categoryBreakdown
                        .map(
                          (c) => LgBarListItem(
                            label: '${c.categoryName} (${c.sharePct}%)',
                            value: c.revenue,
                          ),
                        )
                        .toList(),
                    valueFormatter: (v) => v.toVnd(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProfitTab(ReportsViewModel vm, LgColors lg) {
    final data = vm.profitAnalytics;
    if (data == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (data.estimatedCostLinesCount > 0) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: lg.surface2,
              borderRadius: LgRadius.controlAll,
              border: Border.all(color: lg.hairlineStrong),
            ),
            child: Text(
              'Lưu ý: Có ${data.estimatedCostLinesCount} dòng bán cũ chưa được snapshot giá vốn lúc bán nên đang tạm tính theo giá nhập gần nhất.',
              style: LgText.callout(lg),
            ),
          ),
          const SizedBox(height: 16),
        ],
        _responsiveGrid(
          children: [
            LgMetric(
              label: 'Doanh thu thuần',
              value: data.netRevenue.toVnd(),
              hint: '${data.fromDate} → ${data.toDate}',
            ),
            LgMetric(
              label: 'Giá vốn hàng bán (COGS)',
              value: data.cogs.toVnd(),
              hint: 'Chỉ tính phần hàng đã bán',
            ),
            LgMetric(
              label: 'Lợi nhuận gộp',
              value: data.grossProfit.toVnd(),
              badgeLabel: data.grossProfitGrowthPct != null
                  ? '${data.grossProfitGrowthPct! >= 0 ? '+' : ''}${data.grossProfitGrowthPct}%'
                  : null,
              badgeTone: (data.grossProfitGrowthPct ?? 0) >= 0
                  ? LgTone.success
                  : LgTone.danger,
              hint:
                  'Biên LN gộp: ${data.grossMarginPct}% · Kỳ trước: ${data.previousGrossProfit.toVnd()}',
            ),
            LgMetric(
              label: 'Dòng tiền thuần (Thu − Nhập)',
              value: data.netCashFlow.toVnd(),
              badgeLabel: data.netCashFlow >= 0 ? 'Dương' : 'Âm',
              badgeTone:
                  data.netCashFlow >= 0 ? LgTone.success : LgTone.danger,
              hint:
                  'Đã thu: ${data.paidRevenue.toVnd()} · Nhập: ${data.totalImportSpend.toVnd()}',
            ),
          ],
        ),
        const SizedBox(height: 16),
        _responsiveGrid(
          desktopCols: 3,
          tabletCols: 1,
          breakpointDesktop: 820,
          children: [
            LgMetric(
              label: 'Giá trị tồn kho (theo giá vốn)',
              value: data.inventoryValue.toVnd(),
              hint:
                  'Còn hạn: ${data.availableInventoryValue.toVnd()} · Hết hạn: ${data.expiredInventoryValue.toVnd()}',
            ),
            LgMetric(
              label: 'Giá trị thuốc sắp hết hạn',
              value: data.expiringInventoryValue.toVnd(),
              hint: 'Vốn có nguy cơ mất trong ${vm.expiringDays} ngày',
            ),
            LgMetric(
              label: 'Thiệt hại do hủy thuốc (RECALL)',
              value: data.recallLossValue.toVnd(),
              hint:
                  'Lợi nhuận sau thiệt hại hủy: ${data.profitAfterRecallLoss.toVnd()}',
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          '* Dòng tiền thuần = tiền bán đã thu (PAID) trừ tổng tiền phiếu nhập đã xác nhận (CONFIRMED) trong kỳ; chưa bao gồm chi phí vận hành (lương, mặt bằng, điện nước) và công nợ nhà cung cấp trả chậm.',
          style: LgText.caption(lg),
        ),
        const SizedBox(height: 16),
        _responsiveGrid(
          desktopCols: 2,
          tabletCols: 1,
          breakpointDesktop: 920,
          children: [
            LgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  LgCardHeader(
                    title: 'Doanh thu thuần theo ngày',
                    caption: '${data.dailySeries.length} ngày trong kỳ',
                  ),
                  LgBarChart(
                    data: data.dailySeries.map((p) => p.revenue).toList(),
                    labels: data.dailySeries.map((p) => p.label).toList(),
                    valueFormatter: (v) => formatShortVnd(v),
                  ),
                ],
              ),
            ),
            LgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const LgCardHeader(
                    title: 'Lợi nhuận gộp theo ngày',
                    caption: 'Doanh thu thuần − Giá vốn hàng đã bán',
                  ),
                  LgBarChart(
                    data: data.dailySeries
                        .map((p) => p.grossProfit < 0 ? 0.0 : p.grossProfit)
                        .toList(),
                    labels: data.dailySeries.map((p) => p.label).toList(),
                    valueFormatter: (v) => formatShortVnd(v),
                    barColor: lg.chart[4],
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _responsiveGrid(
          desktopCols: 2,
          tabletCols: 1,
          breakpointDesktop: 920,
          children: [
            LgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const LgCardHeader(
                    title: 'Top 10 thuốc lợi nhuận gộp cao nhất',
                    caption: 'Xếp theo lợi nhuận gộp (VND)',
                  ),
                  LgBarList(
                    items: data.topProfitMedicines
                        .map(
                          (m) => LgBarListItem(
                            label: '${m.medicineName} (${m.grossMarginPct}%)',
                            value: m.grossProfit,
                          ),
                        )
                        .toList(),
                    valueFormatter: (v) => v.toVnd(),
                  ),
                ],
              ),
            ),
            LgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const LgCardHeader(
                    title: 'Lợi nhuận gộp theo nhóm thuốc',
                    caption: 'Doanh thu − Giá vốn theo danh mục',
                  ),
                  LgBarList(
                    items: data.categoryProfit
                        .map(
                          (c) => LgBarListItem(
                            label: '${c.categoryName} (${c.grossMarginPct}%)',
                            value: c.grossProfit,
                          ),
                        )
                        .toList(),
                    valueFormatter: (v) => v.toVnd(),
                  ),
                ],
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                child: Text(
                  'Cảnh báo bán dưới giá vốn (${data.belowCostItems.length})',
                  style: LgText.title3(lg),
                ),
              ),
              LgDataTable<BelowCostSaleItemModel>(
                minWidth: 720,
                rows: data.belowCostItems,
                emptyWidget: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Không có giao dịch nào bán dưới giá vốn trong kỳ.',
                    textAlign: TextAlign.center,
                    style: LgText.callout(lg),
                  ),
                ),
                columns: [
                  LgTableColumn(
                    header: 'Hóa đơn',
                    width: 90,
                    cell: (_, it) => Text(
                      '#${it.saleId}',
                      style: LgText.tabular(lg, color: lg.ink2),
                    ),
                  ),
                  LgTableColumn(
                    header: 'Thuốc',
                    flex: 2,
                    cell: (_, it) =>
                        Text(it.medicineName, style: LgText.headline(lg)),
                  ),
                  LgTableColumn(
                    header: 'Giá bán thực / ĐV gốc',
                    width: 150,
                    align: TextAlign.end,
                    cell: (_, it) => Text(
                      it.effectiveUnitPrice.toVnd(),
                      style: LgText.tabular(lg),
                    ),
                  ),
                  LgTableColumn(
                    header: 'Giá vốn / ĐV gốc',
                    width: 140,
                    align: TextAlign.end,
                    cell: (_, it) => Text(
                      it.unitCost.toVnd(),
                      style: LgText.tabular(lg),
                    ),
                  ),
                  LgTableColumn(
                    header: 'SL cơ sở',
                    width: 85,
                    align: TextAlign.end,
                    cell: (_, it) => Text(
                      '${it.quantityBase}',
                      style: LgText.tabular(lg),
                    ),
                  ),
                  LgTableColumn(
                    header: 'Chênh lệch lỗ',
                    width: 130,
                    align: TextAlign.end,
                    cell: (_, it) => LgBadge(
                      label: '-${it.lossAmount.toVnd()}',
                      tone: LgTone.danger,
                      dot: false,
                      tabular: true,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentsTab(ReportsViewModel vm, LgColors lg) {
    final data = vm.salesAnalytics;
    if (data == null) return const SizedBox.shrink();

    final totalPaid =
        data.paymentBreakdown.fold<double>(0, (s, p) => s + p.amount);
    final totalTx =
        data.paymentBreakdown.fold<int>(0, (s, p) => s + p.transactions);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _responsiveGrid(
          desktopCols: 3,
          tabletCols: 1,
          breakpointDesktop: 760,
          children: [
            LgMetric(
              label: 'Tổng tiền đã thu',
              value: totalPaid.toVnd(),
              hint: '$totalTx giao dịch PAID',
            ),
            LgMetric(
              label: 'Đơn chưa thu đủ',
              value: '${data.unpaidOrdersCount}',
              hint: 'Cần thu: ${data.unpaidAmount.toVnd()}',
            ),
            LgMetric(
              label: 'Đơn bị hủy',
              value: '${data.cancelledOrders}',
              hint: '${data.fromDate} → ${data.toDate}',
            ),
          ],
        ),
        const SizedBox(height: 16),
        _responsiveGrid(
          desktopCols: 2,
          tabletCols: 1,
          breakpointDesktop: 920,
          children: [
            LgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const LgCardHeader(
                    title: 'Tỷ trọng phương thức thanh toán',
                    caption:
                        'Phân tách riêng Tiền mặt, Chuyển khoản, Thẻ, Ví và VietQR PayOS',
                  ),
                  if (data.paymentBreakdown.isEmpty)
                    const EmptyStateWidget(
                      icon: Icons.payments_outlined,
                      title: 'Chưa có giao dịch thanh toán',
                      subtitle: 'Thử chọn khoảng thời gian rộng hơn.',
                    )
                  else
                    LgBarList(
                      items: data.paymentBreakdown
                          .map(
                            (p) => LgBarListItem(
                              label: '${p.label} (${p.sharePct}%)',
                              value: p.amount,
                            ),
                          )
                          .toList(),
                      valueFormatter: (v) => v.toVnd(),
                    ),
                ],
              ),
            ),
            LgCard(
              padded: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                    child: Text('Chi tiết thanh toán', style: LgText.title3(lg)),
                  ),
                  LgDataTable<PaymentBreakdownItemModel>(
                    minWidth: 420,
                    rows: data.paymentBreakdown,
                    emptyWidget: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Không có dữ liệu.',
                        textAlign: TextAlign.center,
                        style: LgText.callout(lg),
                      ),
                    ),
                    columns: [
                      LgTableColumn(
                        header: 'Phương thức',
                        flex: 2,
                        cell: (_, p) =>
                            Text(p.label, style: LgText.headline(lg)),
                      ),
                      LgTableColumn(
                        header: 'Số GD',
                        width: 72,
                        align: TextAlign.end,
                        cell: (_, p) => Text(
                          '${p.transactions}',
                          style: LgText.tabular(lg),
                        ),
                      ),
                      LgTableColumn(
                        header: 'Tỷ trọng',
                        width: 82,
                        align: TextAlign.end,
                        cell: (_, p) => Text(
                          '${p.sharePct}%',
                          style: LgText.tabular(lg),
                        ),
                      ),
                      LgTableColumn(
                        header: 'Số tiền',
                        width: 120,
                        align: TextAlign.end,
                        cell: (_, p) => Text(
                          p.amount.toVnd(),
                          style: LgText.tabular(lg, weight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildInventoryTab(ReportsViewModel vm, LgColors lg) {
    final data = vm.inventoryAnalytics;
    if (data == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _responsiveGrid(
          children: [
            LgMetric(
              label: 'Đã hết hạn còn tồn',
              value: '${data.expiryBuckets.expired}',
              hint: 'Cần thu hồi / hủy ngay',
            ),
            LgMetric(
              label: 'Sắp hết hạn (1–30 ngày)',
              value: '${data.expiryBuckets.days1To30}',
              hint: 'Ưu tiên xuất FEFO',
            ),
            LgMetric(
              label: 'Cảnh báo cao (31–60 ngày)',
              value: '${data.expiryBuckets.days31To60}',
              hint: 'Theo dõi sát',
            ),
            LgMetric(
              label: 'Cần theo dõi (61–90 ngày)',
              value: '${data.expiryBuckets.days61To90}',
              hint:
                  'Hết hàng: ${data.outOfStockCount} · Tồn thấp: ${data.lowStockCount}',
            ),
          ],
        ),
        const SizedBox(height: 16),
        _responsiveGrid(
          children: [
            LgMetric(
              label: 'Tổng giá trị tồn kho',
              value: data.totalInventoryValue.toVnd(),
              hint: 'Còn hạn: ${data.availableInventoryValue.toVnd()}',
            ),
            LgMetric(
              label: 'Giá trị lô sắp hết hạn',
              value: data.expiringInventoryValue.toVnd(),
              hint: 'Cần ưu tiên xuất FEFO',
            ),
            LgMetric(
              label: 'Giá trị lô đã hết hạn',
              value: data.expiredInventoryValue.toVnd(),
              hint: 'Vốn tồn đọng hết hạn',
            ),
            LgMetric(
              label: 'Thiệt hại hủy (RECALL, 30 ngày)',
              value: data.movementSummary.recallLossValue.toVnd(),
              hint:
                  '${data.movementSummary.recallEvents} lượt · ${data.movementSummary.recallQuantity} ĐV gốc',
            ),
          ],
        ),
        const SizedBox(height: 16),
        _responsiveGrid(
          desktopCols: 2,
          tabletCols: 1,
          breakpointDesktop: 760,
          children: [
            LgMetric(
              label: 'Thu hồi / Hủy lô (30 ngày)',
              value: '${data.movementSummary.recallEvents} lượt',
              hint:
                  'Tổng SL đã hủy: ${data.movementSummary.recallQuantity} đơn vị gốc',
            ),
            LgMetric(
              label: 'Kiểm kê điều chỉnh (30 ngày)',
              value: '${data.movementSummary.adjustEvents} lượt',
              hint:
                  'Chênh lệch ròng: ${data.movementSummary.adjustNetQuantity > 0 ? '+' : ''}${data.movementSummary.adjustNetQuantity} đơn vị gốc',
            ),
          ],
        ),
        const SizedBox(height: 16),
        _responsiveGrid(
          desktopCols: 2,
          tabletCols: 1,
          breakpointDesktop: 920,
          children: [
            LgCard(
              padded: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                    child: Text(
                      'Gợi ý nhập hàng (dựa trên tốc độ bán 30 ngày)',
                      style: LgText.title3(lg),
                    ),
                  ),
                  LgDataTable<ReorderSuggestionItemModel>(
                    minWidth: 460,
                    rows: data.reorderSuggestions,
                    emptyWidget: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Chưa đủ dữ liệu bán để gợi ý nhập hàng.',
                        textAlign: TextAlign.center,
                        style: LgText.callout(lg),
                      ),
                    ),
                    columns: [
                      LgTableColumn(
                        header: 'Thuốc',
                        flex: 2,
                        cell: (_, r) =>
                            Text(r.medicineName, style: LgText.headline(lg)),
                      ),
                      LgTableColumn(
                        header: 'Tồn',
                        width: 100,
                        align: TextAlign.end,
                        cell: (_, r) => Text(
                          '${r.availableQuantity} ${r.baseUnit}',
                          style: LgText.tabular(lg),
                        ),
                      ),
                      LgTableColumn(
                        header: 'Bán TB/ngày',
                        width: 96,
                        align: TextAlign.end,
                        cell: (_, r) => Text(
                          '${r.avgDailySold}',
                          style: LgText.tabular(lg),
                        ),
                      ),
                      LgTableColumn(
                        header: 'Còn đủ bán',
                        width: 104,
                        align: TextAlign.end,
                        cell: (_, r) => LgBadge(
                          label: r.daysOfStockLeft != null
                              ? '${r.daysOfStockLeft} ngày'
                              : '—',
                          tone: r.status == 'CRITICAL'
                              ? LgTone.danger
                              : r.status == 'WARN'
                                  ? LgTone.warning
                                  : LgTone.success,
                          dot: false,
                          tabular: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            LgCard(
              padded: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                    child: Text(
                      'Thuốc không phát sinh bán (30 ngày)',
                      style: LgText.title3(lg),
                    ),
                  ),
                  LgDataTable<SlowMovingItemModel>(
                    minWidth: 380,
                    rows: data.slowMovingMedicines,
                    emptyWidget: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Không có mặt hàng tồn đọng.',
                        textAlign: TextAlign.center,
                        style: LgText.callout(lg),
                      ),
                    ),
                    columns: [
                      LgTableColumn(
                        header: 'Thuốc',
                        flex: 2,
                        cell: (_, s) =>
                            Text(s.medicineName, style: LgText.headline(lg)),
                      ),
                      LgTableColumn(
                        header: 'Tồn khả dụng',
                        width: 120,
                        align: TextAlign.end,
                        cell: (_, s) => Text(
                          '${s.availableQuantity} ${s.baseUnit}',
                          style: LgText.tabular(lg),
                        ),
                      ),
                      LgTableColumn(
                        header: 'Đã bán',
                        width: 72,
                        align: TextAlign.end,
                        cell: (_, _) => Text(
                          '0',
                          style: LgText.tabular(lg, color: lg.ink3),
                        ),
                      ),
                    ],
                  ),
                ],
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                child: Text(
                  'Chi tiết lô sắp / đã hết hạn (${data.expiringBatches.length})',
                  style: LgText.title3(lg),
                ),
              ),
              LgDataTable<TieredExpiryBatchModel>(
                minWidth: 660,
                rows: data.expiringBatches,
                emptyWidget: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Không có lô nào trong ngưỡng cảnh báo.',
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
                    header: 'Số lô',
                    width: 115,
                    cell: (_, b) => Text(
                      b.batchNumber,
                      style: LgText.callout(lg, color: lg.ink2),
                    ),
                  ),
                  LgTableColumn(
                    header: 'HSD',
                    width: 105,
                    cell: (_, b) => Text(
                      b.expiryDate.toDdMmYyyy(),
                      style: LgText.tabular(lg),
                    ),
                  ),
                  LgTableColumn(
                    header: 'Tồn kho',
                    width: 110,
                    align: TextAlign.end,
                    cell: (_, b) => Text(
                      '${b.quantity} ${b.baseUnit}',
                      style: LgText.tabular(lg),
                    ),
                  ),
                  LgTableColumn(
                    header: 'Mức cảnh báo',
                    width: 145,
                    align: TextAlign.end,
                    cell: (_, b) {
                      final (label, tone) =
                          _tierBadge(b.tier, b.daysUntilExpiry);
                      return LgBadge(
                        label: '$label (${b.daysUntilExpiry}d)',
                        tone: tone,
                        dot: false,
                        tabular: true,
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProcurementTab(ReportsViewModel vm, LgColors lg) {
    final data = vm.procurementAnalytics;
    if (data == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _responsiveGrid(
          desktopCols: 3,
          tabletCols: 1,
          breakpointDesktop: 760,
          children: [
            LgMetric(
              label: 'Tổng tiền nhập kho',
              value: data.totalImportValue.toVnd(),
              hint: '${data.fromDate} → ${data.toDate}',
            ),
            LgMetric(
              label: 'Phiếu đã xác nhận',
              value: '${data.confirmedReceipts}',
              hint: 'Đã cộng vào tồn kho',
            ),
            LgMetric(
              label: 'Phiếu nháp chờ duyệt',
              value: '${data.pendingReceipts}',
              hint: 'Cần Quản lý xác nhận',
            ),
          ],
        ),
        const SizedBox(height: 16),
        _responsiveGrid(
          desktopCols: 2,
          tabletCols: 1,
          breakpointDesktop: 920,
          children: [
            LgCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const LgCardHeader(
                    title: 'Tỷ trọng nhập theo nhà cung cấp',
                    caption: 'Các phiếu đã xác nhận trong kỳ',
                  ),
                  LgBarList(
                    items: data.supplierBreakdown
                        .map(
                          (s) => LgBarListItem(
                            label:
                                '${s.supplierName} (${s.receiptCount} phiếu · ${s.sharePct}%)',
                            value: s.totalAmount,
                          ),
                        )
                        .toList(),
                    valueFormatter: (v) => v.toVnd(),
                  ),
                ],
              ),
            ),
            LgCard(
              padded: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                    child: Text(
                      'Biến động giá nhập gần nhất',
                      style: LgText.title3(lg),
                    ),
                  ),
                  LgDataTable<ImportPriceChangeItemModel>(
                    minWidth: 460,
                    rows: data.priceChanges,
                    emptyWidget: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Chưa ghi nhận thay đổi giá nhập giữa các lần nhập.',
                        textAlign: TextAlign.center,
                        style: LgText.callout(lg),
                      ),
                    ),
                    columns: [
                      LgTableColumn(
                        header: 'Thuốc',
                        flex: 2,
                        cell: (_, pc) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(pc.medicineName, style: LgText.headline(lg)),
                            Text(
                              pc.latestDate.toDdMmYyyy(),
                              style: LgText.caption(lg),
                            ),
                          ],
                        ),
                      ),
                      LgTableColumn(
                        header: 'Giá cũ',
                        width: 100,
                        align: TextAlign.end,
                        cell: (_, pc) => Text(
                          pc.previousPrice.toVnd(),
                          style: LgText.tabular(lg),
                        ),
                      ),
                      LgTableColumn(
                        header: 'Giá mới',
                        width: 100,
                        align: TextAlign.end,
                        cell: (_, pc) => Text(
                          pc.latestPrice.toVnd(),
                          style: LgText.tabular(lg),
                        ),
                      ),
                      LgTableColumn(
                        header: 'Biến động',
                        width: 96,
                        align: TextAlign.end,
                        cell: (_, pc) => LgBadge(
                          label: '${pc.changePct > 0 ? '+' : ''}${pc.changePct}%',
                          tone:
                              pc.changePct > 0 ? LgTone.danger : LgTone.success,
                          dot: false,
                          tabular: true,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStaffTab(ReportsViewModel vm, LgColors lg) {
    final salesData = vm.salesAnalytics;
    final loyaltyData = vm.loyaltyAnalytics;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (salesData != null) ...[
          LgCard(
            padded: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: Text(
                    'Hiệu suất & cảnh báo bất thường theo nhân viên',
                    style: LgText.title3(lg),
                  ),
                ),
                LgDataTable<StaffPerformanceItemModel>(
                  minWidth: 760,
                  rows: salesData.staffPerformance,
                  emptyWidget: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Chưa có giao dịch nhân viên trong kỳ.',
                      textAlign: TextAlign.center,
                      style: LgText.callout(lg),
                    ),
                  ),
                  columns: [
                    LgTableColumn(
                      header: 'Nhân viên',
                      width: 110,
                      cell: (_, st) => Text(
                        'User #${st.userId}',
                        style: LgText.headline(lg),
                      ),
                    ),
                    LgTableColumn(
                      header: 'Đơn bán',
                      width: 82,
                      align: TextAlign.end,
                      cell: (_, st) => Text(
                        '${st.orders}',
                        style: LgText.tabular(lg),
                      ),
                    ),
                    LgTableColumn(
                      header: 'Đơn hủy',
                      width: 82,
                      align: TextAlign.end,
                      cell: (_, st) => Text(
                        '${st.cancelledOrders}',
                        style: LgText.tabular(lg),
                      ),
                    ),
                    LgTableColumn(
                      header: 'Giảm giá',
                      width: 115,
                      align: TextAlign.end,
                      cell: (_, st) => Text(
                        st.totalDiscount.toVnd(),
                        style: LgText.tabular(lg),
                      ),
                    ),
                    LgTableColumn(
                      header: 'Doanh thu thuần',
                      width: 135,
                      align: TextAlign.end,
                      cell: (_, st) => Text(
                        st.netRevenue.toVnd(),
                        style: LgText.tabular(lg, weight: FontWeight.w600),
                      ),
                    ),
                    LgTableColumn(
                      header: 'AOV',
                      width: 115,
                      align: TextAlign.end,
                      cell: (_, st) => Text(
                        st.averageOrderValue.toVnd(),
                        style: LgText.tabular(lg),
                      ),
                    ),
                    LgTableColumn(
                      header: 'Cảnh báo',
                      flex: 2,
                      cell: (_, st) => st.isAnomaly
                          ? Wrap(
                              spacing: 4,
                              runSpacing: 4,
                              children: [
                                for (final reason in st.anomalyReasons)
                                  LgBadge(
                                    label: reason,
                                    tone: LgTone.danger,
                                    dot: false,
                                  ),
                              ],
                            )
                          : const LgBadge(
                              label: 'Bình thường',
                              tone: LgTone.success,
                            ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],
        if (loyaltyData != null) ...[
          _responsiveGrid(
            desktopCols: 3,
            tabletCols: 1,
            breakpointDesktop: 760,
            children: [
              LgMetric(
                label: 'Tổng hội viên tích điểm',
                value: '${loyaltyData.totalCustomers}',
                hint: 'Đang lưu trong customers',
              ),
              LgMetric(
                label: 'Đã liên kết Zalo Bot',
                value:
                    '${loyaltyData.zaloLinkedCount} (${loyaltyData.zaloLinkedRatePct}%)',
                hint: 'Nhận thông báo điểm tự động',
              ),
              LgMetric(
                label: 'Tổng điểm đang lưu hành',
                value: '${loyaltyData.totalActivePoints} điểm',
                hint: salesData != null
                    ? 'Tỷ lệ đơn gắn SĐT: ${salesData.loyaltyOrderRatePct}%'
                    : null,
              ),
            ],
          ),
          const SizedBox(height: 16),
          LgCard(
            padded: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                  child: Text(
                    'Top 10 hội viên nhiều điểm nhất',
                    style: LgText.title3(lg),
                  ),
                ),
                LgDataTable<LoyaltyTopCustomerItemModel>(
                  minWidth: 540,
                  rows: loyaltyData.topCustomers,
                  emptyWidget: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Chưa có hội viên tích điểm.',
                      textAlign: TextAlign.center,
                      style: LgText.callout(lg),
                    ),
                  ),
                  columns: [
                    LgTableColumn(
                      header: 'Khách hàng',
                      flex: 2,
                      cell: (_, c) => Text(
                        (c.fullName != null && c.fullName!.isNotEmpty)
                            ? c.fullName!
                            : 'Chưa cập nhật tên',
                        style: LgText.headline(lg),
                      ),
                    ),
                    LgTableColumn(
                      header: 'Số điện thoại',
                      width: 140,
                      cell: (_, c) => Text(
                        c.phone,
                        style: LgText.tabular(lg, color: lg.ink2),
                      ),
                    ),
                    LgTableColumn(
                      header: 'Zalo Bot',
                      width: 135,
                      cell: (_, c) => LgBadge(
                        label: c.zaloLinked ? 'Đã liên kết' : 'Chưa liên kết',
                        tone: c.zaloLinked ? LgTone.success : LgTone.neutral,
                      ),
                    ),
                    LgTableColumn(
                      header: 'Tổng điểm',
                      width: 105,
                      align: TextAlign.end,
                      cell: (_, c) => Text(
                        '${c.totalPoints}',
                        style: LgText.tabular(
                          lg,
                          weight: FontWeight.w600,
                          color: lg.accentStrong,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
