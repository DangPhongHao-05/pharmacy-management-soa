import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/lg_tokens.dart';
import '../../../shared/widgets/lg/lg_badge.dart';

class _CommandItem {
  final String id;
  final String group; // 'actions' | 'navigation'
  final String label;
  final String description;
  final IconData icon;
  final String? badge;
  final VoidCallback onSelect;

  const _CommandItem({
    required this.id,
    required this.group,
    required this.label,
    required this.description,
    required this.icon,
    this.badge,
    required this.onSelect,
  });
}

Future<void> showCommandPaletteDialog({
  required BuildContext context,
  required ValueChanged<int> onNavigateTab,
  required bool isDark,
  required VoidCallback onToggleTheme,
  required int alertCount,
  required bool isManager,
}) {
  return showDialog<void>(
    context: context,
    barrierColor: LgColors.of(context).scrim,
    builder: (ctx) => _CommandPaletteDialog(
      onNavigateTab: onNavigateTab,
      isDark: isDark,
      onToggleTheme: onToggleTheme,
      alertCount: alertCount,
      isManager: isManager,
    ),
  );
}

class _CommandPaletteDialog extends StatefulWidget {
  final ValueChanged<int> onNavigateTab;
  final bool isDark;
  final VoidCallback onToggleTheme;
  final int alertCount;
  final bool isManager;

  const _CommandPaletteDialog({
    required this.onNavigateTab,
    required this.isDark,
    required this.onToggleTheme,
    required this.alertCount,
    required this.isManager,
  });

  @override
  State<_CommandPaletteDialog> createState() => _CommandPaletteDialogState();
}

class _CommandPaletteDialogState extends State<_CommandPaletteDialog> {
  final _searchCtrl = TextEditingController();
  final _focusNode = FocusNode();
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  List<_CommandItem> _buildItems() {
    return [
      _CommandItem(
        id: 'act-pos',
        group: 'actions',
        label: 'Tạo đơn bán hàng (POS)',
        description: 'Chọn lô FEFO, lập giỏ hàng và thu tiền / VietQR',
        icon: Icons.add_shopping_cart_outlined,
        onSelect: () => widget.onNavigateTab(1),
      ),
      _CommandItem(
        id: 'act-import',
        group: 'actions',
        label: 'Lập phiếu nhập kho',
        description: 'Tạo phiếu nhập theo nhà cung cấp và lô thuốc',
        icon: Icons.inventory_2_outlined,
        onSelect: () => widget.onNavigateTab(4),
      ),
      _CommandItem(
        id: 'act-alerts',
        group: 'actions',
        label: 'Xem cảnh báo kho',
        description: 'Kiểm tra lô sắp hết hạn và thuốc tồn kho thấp',
        icon: Icons.notifications_outlined,
        badge: widget.alertCount > 0 ? '${widget.alertCount}' : null,
        onSelect: () => widget.onNavigateTab(5),
      ),
      _CommandItem(
        id: 'act-theme',
        group: 'actions',
        label: widget.isDark
            ? 'Chuyển sang giao diện sáng'
            : 'Chuyển sang giao diện tối',
        description: 'Thay đổi chế độ màu toàn hệ thống',
        icon: widget.isDark
            ? Icons.light_mode_outlined
            : Icons.dark_mode_outlined,
        onSelect: widget.onToggleTheme,
      ),
      _CommandItem(
        id: 'nav-home',
        group: 'navigation',
        label: 'Tổng quan',
        description: 'Bảng điều khiển doanh thu và tình trạng tồn kho',
        icon: Icons.home_outlined,
        onSelect: () => widget.onNavigateTab(0),
      ),
      _CommandItem(
        id: 'nav-pos',
        group: 'navigation',
        label: 'Bán hàng (POS)',
        description: 'Quầy bán lẻ và lịch sử hóa đơn',
        icon: Icons.add_shopping_cart_outlined,
        onSelect: () => widget.onNavigateTab(1),
      ),
      _CommandItem(
        id: 'nav-customers',
        group: 'navigation',
        label: 'Khách hàng & Điểm',
        description: 'Hội viên, liên kết Zalo Bot, đổi và điều chỉnh điểm',
        icon: Icons.badge_outlined,
        onSelect: () => widget.onNavigateTab(2),
      ),
      _CommandItem(
        id: 'nav-medicines',
        group: 'navigation',
        label: 'Kho & Thuốc',
        description: 'Danh mục thuốc, lô hàng, quy đổi đơn vị và thẻ kho',
        icon: Icons.science_outlined,
        onSelect: () => widget.onNavigateTab(3),
      ),
      _CommandItem(
        id: 'nav-imports',
        group: 'navigation',
        label: 'Nhập kho',
        description: 'Quản lý phiếu nhập kho nháp và đã xác nhận',
        icon: Icons.inventory_2_outlined,
        onSelect: () => widget.onNavigateTab(4),
      ),
      _CommandItem(
        id: 'nav-alerts',
        group: 'navigation',
        label: 'Cảnh báo kho',
        description: 'Theo dõi hạn sử dụng và ngưỡng tồn tối thiểu',
        icon: Icons.notifications_outlined,
        onSelect: () => widget.onNavigateTab(5),
      ),
      _CommandItem(
        id: 'nav-suppliers',
        group: 'navigation',
        label: 'Nhà cung cấp',
        description: 'Danh bạ và thông tin liên hệ nhà cung cấp',
        icon: Icons.domain_outlined,
        onSelect: () => widget.onNavigateTab(6),
      ),
      if (widget.isManager) ...[
        _CommandItem(
          id: 'nav-employees',
          group: 'navigation',
          label: 'Nhân viên',
          description: 'Quản lý tài khoản và phân quyền nhân sự',
          icon: Icons.group_outlined,
          onSelect: () => widget.onNavigateTab(7),
        ),
        _CommandItem(
          id: 'nav-reports',
          group: 'navigation',
          label: 'Thống kê & Báo cáo',
          description: 'Doanh thu theo ngày, thuốc bán chạy và tồn kho',
          icon: Icons.analytics_outlined,
          onSelect: () => widget.onNavigateTab(8),
        ),
      ],
      _CommandItem(
        id: 'nav-profile',
        group: 'navigation',
        label: 'Hồ sơ cá nhân',
        description: 'Cập nhật tên, email và mật khẩu',
        icon: Icons.person_outline_rounded,
        onSelect: () => widget.onNavigateTab(9),
      ),
      _CommandItem(
        id: 'nav-settings',
        group: 'navigation',
        label: 'Cài đặt hệ thống',
        description: 'Giao diện, thông tin nhà thuốc và trạng thái dịch vụ SOA',
        icon: Icons.settings_outlined,
        onSelect: () => widget.onNavigateTab(10),
      ),
    ];
  }

  List<_CommandItem> _filterItems(List<_CommandItem> all) {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all.where((item) {
      return item.label.toLowerCase().includes(q) ||
          item.description.toLowerCase().includes(q) ||
          (item.badge?.toLowerCase().includes(q) ?? false);
    }).toList();
  }

  void _choose(_CommandItem item) {
    Navigator.of(context).pop();
    item.onSelect();
  }

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final filtered = _filterItems(_buildItems());
    final safeIdx =
        filtered.isEmpty ? -1 : _activeIndex.clamp(0, filtered.length - 1);

    final actionItems = filtered.where((e) => e.group == 'actions').toList();
    final navItems = filtered.where((e) => e.group == 'navigation').toList();

    int runningIndex = -1;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.arrowDown): () {
          if (filtered.isNotEmpty) {
            setState(() => _activeIndex = (safeIdx + 1) % filtered.length);
          }
        },
        const SingleActivator(LogicalKeyboardKey.arrowUp): () {
          if (filtered.isNotEmpty) {
            setState(
              () => _activeIndex =
                  (safeIdx - 1 + filtered.length) % filtered.length,
            );
          }
        },
        const SingleActivator(LogicalKeyboardKey.enter): () {
          if (safeIdx >= 0 && safeIdx < filtered.length) {
            _choose(filtered[safeIdx]);
          }
        },
      },
      child: Dialog(
        alignment: Alignment.topCenter,
        insetPadding: const EdgeInsets.fromLTRB(16, 72, 16, 24),
        backgroundColor: lg.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: LgRadius.windowAll,
          side: BorderSide(color: lg.hairlineStrong, width: 1),
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520, maxHeight: 520),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Icon(Icons.search_rounded, size: 18, color: lg.ink3),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        focusNode: _focusNode,
                        onChanged: (_) => setState(() => _activeIndex = 0),
                        style: LgText.body(lg),
                        decoration: InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          fillColor: Colors.transparent,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                          hintText:
                              'Tìm chức năng, chuyển trang hoặc thao tác nhanh…',
                          hintStyle: LgText.body(lg, color: lg.ink3),
                        ),
                      ),
                    ),
                    if (_searchCtrl.text.isNotEmpty)
                      TextButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _activeIndex = 0);
                          _focusNode.requestFocus();
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          minimumSize: const Size(0, 26),
                        ),
                        child: Text('Xóa', style: LgText.caption(lg)),
                      ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: lg.canvasSubtle,
                        borderRadius: LgRadius.controlAll,
                        border: Border.all(color: lg.hairline),
                      ),
                      child: Text('Esc', style: LgText.caption(lg)),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: lg.hairline),
              Flexible(
                child: filtered.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 36,
                        ),
                        child: Text(
                          'Không tìm thấy kết quả phù hợp cho "${_searchCtrl.text}".',
                          textAlign: TextAlign.center,
                          style: LgText.callout(lg),
                        ),
                      )
                    : ListView(
                        shrinkWrap: true,
                        padding: const EdgeInsets.all(8),
                        children: [
                          if (actionItems.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
                              child: Text(
                                'THAO TÁC NHANH',
                                style: LgText.caption(
                                  lg,
                                  color: lg.ink3,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                            for (final item in actionItems)
                              Builder(
                                builder: (_) {
                                  runningIndex += 1;
                                  final idx = runningIndex;
                                  return _buildRow(
                                    item: item,
                                    active: idx == safeIdx,
                                    lg: lg,
                                    onHover: () =>
                                        setState(() => _activeIndex = idx),
                                  );
                                },
                              ),
                            const SizedBox(height: 8),
                          ],
                          if (navItems.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(10, 4, 10, 4),
                              child: Text(
                                'ĐIỀU HƯỚNG',
                                style: LgText.caption(
                                  lg,
                                  color: lg.ink3,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ),
                            for (final item in navItems)
                              Builder(
                                builder: (_) {
                                  runningIndex += 1;
                                  final idx = runningIndex;
                                  return _buildRow(
                                    item: item,
                                    active: idx == safeIdx,
                                    lg: lg,
                                    onHover: () =>
                                        setState(() => _activeIndex = idx),
                                  );
                                },
                              ),
                          ],
                        ],
                      ),
              ),
              Divider(height: 1, color: lg.hairline),
              Container(
                color: lg.canvasSubtle,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('↑↓ Di chuyển · ↵ Chọn', style: LgText.caption(lg)),
                    Text('Esc Đóng', style: LgText.caption(lg)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRow({
    required _CommandItem item,
    required bool active,
    required LgColors lg,
    required VoidCallback onHover,
  }) {
    return MouseRegion(
      onEnter: (_) => onHover(),
      child: InkWell(
        onTap: () => _choose(item),
        borderRadius: LgRadius.controlAll,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            color:
                active ? lg.accent.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: LgRadius.controlAll,
          ),
          child: Row(
            children: [
              Icon(
                item.icon,
                size: 17,
                color: active ? lg.accentStrong : lg.ink2,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LgText.body(lg, weight: FontWeight.w500),
                    ),
                    Text(
                      item.description,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LgText.caption(lg, color: lg.ink2),
                    ),
                  ],
                ),
              ),
              if (item.badge != null) ...[
                const SizedBox(width: 8),
                LgBadge(
                  label: item.badge!,
                  tone: LgTone.neutral,
                  dot: false,
                  tabular: true,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

extension _StringIncludes on String {
  bool includes(String pattern) => contains(pattern);
}
