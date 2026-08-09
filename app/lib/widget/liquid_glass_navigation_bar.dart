import 'dart:ui';

import 'package:flutter/material.dart';

/// 液态玻璃风格的悬浮导航栏
/// 参考：https://liquidglass.qmdeve.com/zh/
/// 仅在开启「悬浮底栏」时启用液态玻璃模糊效果
class LiquidGlassNavigationBar extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<_LiquidGlassDestination> destinations;

  /// 是否启用液态玻璃效果（由「悬浮底栏」开关控制）
  final bool enableLiquidGlass;

  const LiquidGlassNavigationBar({
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.destinations,
    this.enableLiquidGlass = true,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;

    if (!enableLiquidGlass) {
      // 未开启液态玻璃：回退到普通 Material NavigationBar
      return NavigationBar(
        selectedIndex: selectedIndex,
        onDestinationSelected: onDestinationSelected,
        destinations: destinations
            .map(
              (d) => NavigationDestination(icon: Icon(d.icon), label: d.label),
            )
            .toList(),
      );
    }

    // 液态玻璃：悬浮 + 高斯模糊 + 折射边缘
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          // 核心：高斯模糊，模拟玻璃透明度
          filter: ImageFilter.blur(
            sigmaX: 20,
            sigmaY: 20,
            tileMode: TileMode.clamp,
          ),
          child: Container(
            height: 68,
            decoration: BoxDecoration(
              // 液态玻璃：半透明背景 + 渐变（模拟折射和色差）
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  isDark
                      ? colorScheme.surfaceContainerHigh.withValues(alpha: 0.55)
                      : colorScheme.surface.withValues(alpha: 0.65),
                  isDark
                      ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.45)
                      : colorScheme.surfaceContainerLow.withValues(alpha: 0.55),
                ],
                stops: const [0.0, 1.0],
              ),
              // 液态玻璃高光边缘
              border: Border.all(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.12)
                    : Colors.white.withValues(alpha: 0.5),
                width: 1,
              ),
              borderRadius: BorderRadius.circular(24),
              // 液态玻璃外阴影
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.25)
                      : Colors.black.withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                  spreadRadius: 0,
                ),
                BoxShadow(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.04)
                      : colorScheme.primary.withValues(alpha: 0.05),
                  blurRadius: 12,
                  offset: const Offset(0, 2),
                  spreadRadius: 0,
                ),
              ],
            ),
            child: Stack(
              children: [
                // 顶部高光描边（液态玻璃边缘折射效果）
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 1,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          Colors.white.withValues(alpha: 0.0),
                          Colors.white.withValues(alpha: isDark ? 0.2 : 0.6),
                          Colors.white.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (int i = 0; i < destinations.length; i++)
                      _buildNavItem(
                        context: context,
                        dest: destinations[i],
                        index: i,
                        isSelected: i == selectedIndex,
                        isDark: isDark,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required BuildContext context,
    required _LiquidGlassDestination dest,
    required int index,
    required bool isSelected,
    required bool isDark,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        onTap: () => onDestinationSelected(index),
        borderRadius: BorderRadius.circular(18),
        splashFactory: InkSparkle.splashFactory,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
          padding: const EdgeInsets.symmetric(vertical: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: isSelected
                ? colorScheme.secondaryContainer.withValues(alpha: isDark ? 0.7 : 0.85)
                : Colors.transparent,
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: colorScheme.secondaryContainer.withValues(alpha: 0.25),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: ScaleTransition(scale: anim, child: child),
                ),
                child: Icon(
                  dest.icon,
                  key: ValueKey('icon_${index}_$isSelected'),
                  size: isSelected ? 26 : 24,
                  color: isSelected
                      ? colorScheme.onSecondaryContainer
                      : (isDark ? Colors.white70 : colorScheme.onSurfaceVariant),
                  weight: isSelected ? 700 : 400,
                ),
              ),
              const SizedBox(height: 2),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 200),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected
                      ? colorScheme.onSurface
                      : (isDark ? Colors.white60 : colorScheme.onSurfaceVariant),
                  letterSpacing: isSelected ? 0.1 : 0,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                child: Text(dest.label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiquidGlassDestination {
  final IconData icon;
  final String label;

  const _LiquidGlassDestination({
    required this.icon,
    required this.label,
  });
}

/// 便捷构造器：把 HomeTab 转成液态玻璃的 destination
List<_LiquidGlassDestination> buildLiquidGlassDestinations(List<({IconData icon, String label})> items) {
  return items.map((e) => _LiquidGlassDestination(icon: e.icon, label: e.label)).toList();
}
