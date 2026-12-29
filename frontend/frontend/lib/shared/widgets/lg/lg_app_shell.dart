import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../app/theme/lg_tokens.dart';

class LgNavItem {
  final int id;
  final String label;
  final IconData icon;
  final int? badgeCount;
  final bool showInBottomTab;
  final String? bottomLabel;

  const LgNavItem({
    required this.id,
    required this.label,
    required this.icon,
    this.badgeCount,
    this.showInBottomTab = false,
    this.bottomLabel,
  });
}

class LgNavSection {
  final String? title;
  final List<LgNavItem> items;

  const LgNavSection({this.title, required this.items});
}

class LgAppShell extends StatefulWidget {
  final Widget brand;
  final Widget? brandCollapsed;
  final VoidCallback? onBrandTap;
  final List<LgNavSection> sections;
  final List<LgNavItem>? footerNavItems;
  final int selectedId;
  final ValueChanged<int> onSelect;
  final Widget? sidebarFooter;
  final String title;
  final String? subtitle;
  final String? rootBreadcrumb;
  final List<Widget>? toolbarActions;
  final Widget body;
  final double maxContentWidth;
  final VoidCallback? onOpenCommandPalette;

  const LgAppShell({
    super.key,
    required this.brand,
    this.brandCollapsed,
    this.onBrandTap,
    required this.sections,
    this.footerNavItems,
    required this.selectedId,
    required this.onSelect,
    this.sidebarFooter,
    required this.title,
    this.subtitle,
    this.rootBreadcrumb,
    this.toolbarActions,
    required this.body,
    this.maxContentWidth = LgSpacing.maxContentWidth,
    this.onOpenCommandPalette,
  });

  @override
  State<LgAppShell> createState() => _LgAppShellState();
}

class _LgAppShellState extends State<LgAppShell> {
  bool _collapsed = false;
  bool _mobileOpen = false;

  void _toggleSidebar(bool isDesktop) {
    setState(() {
      if (isDesktop) {
        _collapsed = !_collapsed;
      } else {
        _mobileOpen = !_mobileOpen;
      }
    });
  }

  void _handleSelect(int id) {
    widget.onSelect(id);
    if (_mobileOpen) {
      setState(() => _mobileOpen = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= LgSpacing.desktopBreakpoint;
    final isPhone = width < LgSpacing.tabletBreakpoint;

    final tabItems = widget.sections
        .expand((s) => s.items)
        .where((i) => i.showInBottomTab)
        .take(4)
        .toList();

    final sidebarWidth = isDesktop && _collapsed
        ? LgSpacing.sidebarCollapsedW
        : LgSpacing.sidebarW;

    final sidebarWidget = _SidebarPanel(
      brand: (isDesktop && _collapsed)
          ? (widget.brandCollapsed ?? widget.brand)
          : widget.brand,
      onBrandTap: widget.onBrandTap,
      sections: widget.sections,
      footerNavItems: widget.footerNavItems,
      selectedId: widget.selectedId,
      collapsed: isDesktop && _collapsed,
      onSelect: _handleSelect,
      onCloseMobile:
          isDesktop ? null : () => setState(() => _mobileOpen = false),
      footer: widget.sidebarFooter,
    );

    final mainColumn = Column(
      children: [
        _ToolbarHeader(
          title: widget.title,
          subtitle: widget.subtitle,
          rootBreadcrumb: widget.rootBreadcrumb,
          onRootBreadcrumbTap: widget.onBrandTap,
          isDesktop: isDesktop,
          sidebarExpanded: isDesktop ? !_collapsed : _mobileOpen,
          onToggleSidebar: () => _toggleSidebar(isDesktop),
          actions: widget.toolbarActions,
        ),
        Expanded(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: widget.maxContentWidth),
              child: widget.body,
            ),
          ),
        ),
        if (isPhone && tabItems.isNotEmpty)
          _BottomTabBar(
            items: tabItems,
            selectedId: widget.selectedId,
            onSelect: _handleSelect,
            isMenuActive: _mobileOpen,
            onMenuTap: () => setState(() => _mobileOpen = true),
          ),
      ],
    );

    Widget scaffold = Scaffold(
      backgroundColor: isDark ? lg.canvas : lg.canvasSubtle,
      body: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            if (isDesktop)
              Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    width: sidebarWidth + LgSpacing.appInset * 2,
                    padding: const EdgeInsets.all(LgSpacing.appInset),
                    child: sidebarWidget,
                  ),
                  Expanded(child: mainColumn),
                ],
              )
            else
              mainColumn,
            if (!isDesktop && _mobileOpen) ...[
              Positioned.fill(
                child: GestureDetector(
                  onTap: () => setState(() => _mobileOpen = false),
                  child: Container(color: lg.scrim),
                ),
              ),
              Positioned(
                top: LgSpacing.appInset,
                bottom: LgSpacing.appInset,
                left: LgSpacing.appInset,
                width: (width - LgSpacing.appInset * 2).clamp(240.0, 280.0),
                child: sidebarWidget,
              ),
            ],
          ],
        ),
      ),
    );

    if (widget.onOpenCommandPalette != null) {
      scaffold = CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyK, control: true):
              widget.onOpenCommandPalette!,
          const SingleActivator(LogicalKeyboardKey.keyK, meta: true):
              widget.onOpenCommandPalette!,
        },
        child: Focus(
          autofocus: true,
          child: scaffold,
        ),
      );
    }

    return scaffold;
  }
}

class _SidebarPanel extends StatelessWidget {
  final Widget brand;
  final VoidCallback? onBrandTap;
  final List<LgNavSection> sections;
  final List<LgNavItem>? footerNavItems;
  final int selectedId;
  final bool collapsed;
  final ValueChanged<int> onSelect;
  final VoidCallback? onCloseMobile;
  final Widget? footer;

  const _SidebarPanel({
    required this.brand,
    this.onBrandTap,
    required this.sections,
    this.footerNavItems,
    required this.selectedId,
    required this.collapsed,
    required this.onSelect,
    this.onCloseMobile,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    Widget brandWidget = brand;
    if (onBrandTap != null) {
      brandWidget = InkWell(
        onTap: onBrandTap,
        borderRadius: LgRadius.controlAll,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: brand,
        ),
      );
    }

    return Container(
      decoration: BoxDecoration(
        color: isDark ? lg.surface2 : lg.surface,
        borderRadius: LgRadius.panelAll,
        border: Border.all(color: lg.hairline, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.45 : 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: LgSpacing.toolbarH,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: collapsed ? 8 : 12),
              child: Row(
                mainAxisAlignment: collapsed
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(child: brandWidget),
                  if (onCloseMobile != null)
                    IconButton(
                      tooltip: 'Đóng menu',
                      icon: Icon(Icons.close_rounded, size: 18, color: lg.ink2),
                      visualDensity: VisualDensity.compact,
                      onPressed: onCloseMobile,
                    ),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: lg.hairline),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              children: [
                for (final section in sections) ...[
                  if (section.title != null && !collapsed)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(10, 12, 10, 4),
                      child: Text(
                        section.title!.toUpperCase(),
                        style: TextStyle(
                          fontSize: 11,
                          height: 14 / 11,
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.44,
                          color: lg.ink3,
                        ),
                      ),
                    ),
                  if (section.title != null && collapsed)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 6,
                        horizontal: 8,
                      ),
                      child: Divider(height: 1, color: lg.hairline),
                    ),
                  for (final item in section.items)
                    _SidebarNavButton(
                      item: item,
                      selected: item.id == selectedId,
                      collapsed: collapsed,
                      onTap: () => onSelect(item.id),
                    ),
                ],
              ],
            ),
          ),
          if (footerNavItems != null && footerNavItems!.isNotEmpty) ...[
            Divider(height: 1, color: lg.hairline),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final item in footerNavItems!)
                    _SidebarNavButton(
                      item: item,
                      selected: item.id == selectedId,
                      collapsed: collapsed,
                      onTap: () => onSelect(item.id),
                    ),
                ],
              ),
            ),
          ],
          if (footer != null) ...[
            Divider(height: 1, color: lg.hairline),
            Padding(
              padding: const EdgeInsets.all(10),
              child: footer!,
            ),
          ],
        ],
      ),
    );
  }
}

class _SidebarNavButton extends StatelessWidget {
  final LgNavItem item;
  final bool selected;
  final bool collapsed;
  final VoidCallback onTap;

  const _SidebarNavButton({
    required this.item,
    required this.selected,
    required this.collapsed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final bg =
        selected ? lg.accent.withValues(alpha: 0.1) : Colors.transparent;
    final fg = selected ? lg.accentStrong : lg.ink2;
    final iconColor = selected ? lg.accentStrong : lg.ink3;

    final btn = Material(
      color: bg,
      borderRadius: LgRadius.controlAll,
      child: InkWell(
        onTap: onTap,
        borderRadius: LgRadius.controlAll,
        hoverColor: lg.ink.withValues(alpha: 0.05),
        child: Container(
          height: 36,
          padding: EdgeInsets.symmetric(horizontal: collapsed ? 0 : 10),
          child: Row(
            mainAxisAlignment:
                collapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: [
              Icon(item.icon, size: 19, color: iconColor),
              if (!collapsed) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      height: 20 / 14,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: fg,
                    ),
                  ),
                ),
                if (item.badgeCount != null && item.badgeCount! > 0)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: selected
                          ? lg.accent.withValues(alpha: 0.14)
                          : lg.ink.withValues(alpha: 0.06),
                      borderRadius: LgRadius.controlAll,
                    ),
                    child: Text(
                      '${item.badgeCount}',
                      style: LgText.tabular(
                        lg,
                        fontSize: 11,
                        weight: FontWeight.w600,
                        color: selected ? lg.accentStrong : lg.ink2,
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: collapsed ? Tooltip(message: item.label, child: btn) : btn,
    );
  }
}

class _ToolbarHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String? rootBreadcrumb;
  final VoidCallback? onRootBreadcrumbTap;
  final bool isDesktop;
  final bool sidebarExpanded;
  final VoidCallback onToggleSidebar;
  final List<Widget>? actions;

  const _ToolbarHeader({
    required this.title,
    this.subtitle,
    this.rootBreadcrumb,
    this.onRootBreadcrumbTap,
    required this.isDesktop,
    required this.sidebarExpanded,
    required this.onToggleSidebar,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    final showRootCrumb =
        rootBreadcrumb != null && MediaQuery.sizeOf(context).width >= 520;

    return Container(
      height: LgSpacing.toolbarH,
      padding: EdgeInsets.symmetric(horizontal: LgSpacing.pagePad(context)),
      decoration: BoxDecoration(
        color: lg.surface,
        border: Border(bottom: BorderSide(color: lg.hairline, width: 1)),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: sidebarExpanded
                ? 'Thu gọn thanh điều hướng'
                : 'Mở thanh điều hướng',
            icon: Icon(
              isDesktop ? Icons.view_sidebar_outlined : Icons.menu_rounded,
              size: 18,
              color: lg.ink2,
            ),
            constraints: const BoxConstraints.tightFor(width: 32, height: 32),
            padding: EdgeInsets.zero,
            style: IconButton.styleFrom(
              shape:
                  const RoundedRectangleBorder(borderRadius: LgRadius.controlAll),
            ),
            onPressed: onToggleSidebar,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              children: [
                if (showRootCrumb) ...[
                  InkWell(
                    onTap: onRootBreadcrumbTap,
                    borderRadius: LgRadius.controlAll,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 3,
                      ),
                      child: Text(
                        rootBreadcrumb!,
                        style: LgText.callout(
                          lg,
                          color: lg.ink2,
                          weight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 15, color: lg.ink3),
                ],
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: LgText.headline(lg),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (actions != null && actions!.isNotEmpty) ...[
            const SizedBox(width: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: actions!,
            ),
          ],
        ],
      ),
    );
  }
}

class _BottomTabBar extends StatelessWidget {
  final List<LgNavItem> items;
  final int selectedId;
  final ValueChanged<int> onSelect;
  final bool isMenuActive;
  final VoidCallback onMenuTap;

  const _BottomTabBar({
    required this.items,
    required this.selectedId,
    required this.onSelect,
    required this.isMenuActive,
    required this.onMenuTap,
  });

  @override
  Widget build(BuildContext context) {
    final lg = LgColors.of(context);
    return Container(
      decoration: BoxDecoration(
        color: lg.surface,
        border: Border(top: BorderSide(color: lg.hairline, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Row(
            children: [
              for (final item in items)
                Expanded(
                  child: _BottomTabButton(
                    icon: item.icon,
                    label: item.bottomLabel ?? item.label,
                    selected: !isMenuActive && item.id == selectedId,
                    badgeCount: item.badgeCount,
                    onTap: () => onSelect(item.id),
                    lg: lg,
                  ),
                ),
              Expanded(
                child: _BottomTabButton(
                  icon: Icons.menu_rounded,
                  label: 'Menu',
                  selected: isMenuActive,
                  onTap: onMenuTap,
                  lg: lg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomTabButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final int? badgeCount;
  final VoidCallback onTap;
  final LgColors lg;

  const _BottomTabButton({
    required this.icon,
    required this.label,
    required this.selected,
    this.badgeCount,
    required this.onTap,
    required this.lg,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? lg.accentStrong : lg.ink2;
    return InkWell(
      onTap: onTap,
      borderRadius: LgRadius.controlAll,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
        decoration: BoxDecoration(
          color:
              selected ? lg.accent.withValues(alpha: 0.1) : Colors.transparent,
          borderRadius: LgRadius.controlAll,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, size: 20, color: fg),
                if (badgeCount != null && badgeCount! > 0)
                  Positioned(
                    top: -4,
                    right: -8,
                    child: Container(
                      height: 15,
                      constraints: const BoxConstraints(minWidth: 15),
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: lg.accentFill,
                        borderRadius: LgRadius.pillAll,
                      ),
                      child: Text(
                        badgeCount! > 99 ? '99+' : '$badgeCount',
                        style: const TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          height: 1.0,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                height: 14 / 11,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
