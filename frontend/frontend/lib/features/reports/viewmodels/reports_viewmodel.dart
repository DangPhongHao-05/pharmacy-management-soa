import 'package:flutter/foundation.dart';

import '../../../data/repositories/reporting_repository.dart';
import '../../../models/report_analytics_model.dart';
import '../../../models/report_model.dart';
import '../../../shared/extensions/format_extensions.dart';

enum ReportTab { sales, profit, payments, inventory, procurement, staff }

enum ReportPeriodPreset { today, d7, d30, d90, month, custom }

class ReportsViewModel extends ChangeNotifier {
  final ReportingRepository _repository;

  ReportTab _activeTab = ReportTab.sales;
  ReportPeriodPreset _preset = ReportPeriodPreset.d30;
  late DateTime _customFrom;
  late DateTime _customTo;
  bool _completedOnly = false;
  int _expiringDays = 90;
  int _lowStockThreshold = 50;

  SalesAnalyticsModel? _salesAnalytics;
  List<RevenuePointModel> _revenueSeries = [];
  ProfitAnalyticsModel? _profitAnalytics;
  InventoryAnalyticsModel? _inventoryAnalytics;
  ProcurementAnalyticsModel? _procurementAnalytics;
  LoyaltyAnalyticsModel? _loyaltyAnalytics;

  bool _isLoading = false;
  String? _errorMessage;

  ReportsViewModel(this._repository) {
    final now = DateTime.now();
    _customTo = DateTime(now.year, now.month, now.day);
    _customFrom = _customTo.subtract(const Duration(days: 29));
  }

  ReportTab get activeTab => _activeTab;
  ReportPeriodPreset get preset => _preset;
  DateTime get customFrom => _customFrom;
  DateTime get customTo => _customTo;
  bool get completedOnly => _completedOnly;
  int get expiringDays => _expiringDays;
  int get lowStockThreshold => _lowStockThreshold;

  SalesAnalyticsModel? get salesAnalytics => _salesAnalytics;
  List<RevenuePointModel> get revenueSeries => _revenueSeries;
  ProfitAnalyticsModel? get profitAnalytics => _profitAnalytics;
  InventoryAnalyticsModel? get inventoryAnalytics => _inventoryAnalytics;
  ProcurementAnalyticsModel? get procurementAnalytics => _procurementAnalytics;
  LoyaltyAnalyticsModel? get loyaltyAnalytics => _loyaltyAnalytics;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  ({String? fromDate, String? toDate, int days}) get _resolvedQuery {
    final today = DateTime.now();
    switch (_preset) {
      case ReportPeriodPreset.today:
        final iso = today.toIsoDateOnly();
        return (fromDate: iso, toDate: iso, days: 1);
      case ReportPeriodPreset.month:
        final monthStart = DateTime(today.year, today.month, 1);
        final diff = today.day < 1 ? 1 : today.day;
        return (
          fromDate: monthStart.toIsoDateOnly(),
          toDate: today.toIsoDateOnly(),
          days: diff,
        );
      case ReportPeriodPreset.custom:
        return (
          fromDate: _customFrom.toIsoDateOnly(),
          toDate: _customTo.toIsoDateOnly(),
          days: 30,
        );
      case ReportPeriodPreset.d7:
        return (fromDate: null, toDate: null, days: 7);
      case ReportPeriodPreset.d30:
        return (fromDate: null, toDate: null, days: 30);
      case ReportPeriodPreset.d90:
        return (fromDate: null, toDate: null, days: 90);
    }
  }

  Future<void> setTab(ReportTab tab) async {
    if (_activeTab == tab) return;
    _activeTab = tab;
    await loadActiveTab();
  }

  Future<void> setPreset(ReportPeriodPreset preset) async {
    if (_preset == preset) return;
    _preset = preset;
    await loadActiveTab();
  }

  Future<void> setCustomRange(DateTime from, DateTime to) async {
    _customFrom = from;
    _customTo = to;
    _preset = ReportPeriodPreset.custom;
    await loadActiveTab();
  }

  Future<void> setCompletedOnly(bool value) async {
    if (_completedOnly == value) return;
    _completedOnly = value;
    await loadActiveTab();
  }

  Future<void> setExpiringDays(int days) async {
    if (_expiringDays == days) return;
    _expiringDays = days;
    await loadActiveTab();
  }

  Future<void> setLowStockThreshold(int threshold) async {
    if (_lowStockThreshold == threshold) return;
    _lowStockThreshold = threshold;
    await loadActiveTab();
  }

  Future<void> loadActiveTab() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    final q = _resolvedQuery;
    try {
      switch (_activeTab) {
        case ReportTab.sales:
        case ReportTab.payments:
          final revDays = q.days.clamp(1, 90);
          final results = await Future.wait([
            _repository.getSalesAnalytics(
              days: q.days,
              fromDate: q.fromDate,
              toDate: q.toDate,
              completedOnly: _completedOnly,
            ),
            _repository.getRevenueSeries(
              days: revDays,
              completedOnly: _completedOnly,
            ),
          ]);
          _salesAnalytics = results[0] as SalesAnalyticsModel;
          _revenueSeries = results[1] as List<RevenuePointModel>;
          break;
        case ReportTab.profit:
          _profitAnalytics = await _repository.getProfitAnalytics(
            days: q.days,
            fromDate: q.fromDate,
            toDate: q.toDate,
            completedOnly: _completedOnly,
            expiringDays: _expiringDays,
          );
          break;
        case ReportTab.inventory:
          _inventoryAnalytics = await _repository.getInventoryAnalytics(
            expiringDays: _expiringDays,
            lowStockThreshold: _lowStockThreshold,
            salesWindowDays: 30,
          );
          break;
        case ReportTab.procurement:
          _procurementAnalytics = await _repository.getProcurementAnalytics(
            days: q.days,
            fromDate: q.fromDate,
            toDate: q.toDate,
          );
          break;
        case ReportTab.staff:
          final results = await Future.wait([
            _repository.getSalesAnalytics(
              days: q.days,
              fromDate: q.fromDate,
              toDate: q.toDate,
              completedOnly: _completedOnly,
            ),
            _repository.getLoyaltyAnalytics(),
          ]);
          _salesAnalytics = results[0] as SalesAnalyticsModel;
          _loyaltyAnalytics = results[1] as LoyaltyAnalyticsModel;
          break;
      }
    } catch (e) {
      _errorMessage = 'Không tải được dữ liệu báo cáo: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> checkHealth() async {
    try {
      final res = await _repository.getHealth();
      return res['status'] == 'ok';
    } catch (_) {
      return false;
    }
  }
}
