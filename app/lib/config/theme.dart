import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/persistence/color_mode.dart';
import 'package:localsend_app/provider/device_info_provider.dart';
import 'package:localsend_app/util/native/platform_check.dart';
import 'package:localsend_app/util/ui/dynamic_colors.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:yaru/yaru.dart' as yaru;

final _borderRadius = BorderRadius.circular(5);
final _md3ExBorderRadius = BorderRadius.circular(8);

ThemeData getTheme(ColorMode colorMode, Color customColor, Brightness brightness, DynamicColors? dynamicColors, bool md3Extended) {
  if (colorMode == ColorMode.yaru) {
    return _getYaruTheme(brightness, md3Extended);
  }

  final colorScheme = _determineColorScheme(colorMode, customColor, brightness, dynamicColors);
  final borderRadius = md3Extended ? _md3ExBorderRadius : _borderRadius;

  final lightInputBorder = OutlineInputBorder(
    borderSide: BorderSide(color: colorScheme.secondaryContainer),
    borderRadius: borderRadius,
  );

  final darkInputBorder = OutlineInputBorder(
    borderSide: BorderSide(color: colorScheme.secondaryContainer),
    borderRadius: borderRadius,
  );

  // https://github.com/localsend/localsend/issues/52
  final String? fontFamily;
  if (checkPlatform([TargetPlatform.windows])) {
    fontFamily = switch (LocaleSettings.currentLocale) {
      AppLocale.ja => 'Yu Gothic UI',
      AppLocale.ko => 'Malgun Gothic',
      AppLocale.zhCn => 'Microsoft YaHei UI',
      AppLocale.zhHk || AppLocale.zhTw => 'Microsoft JhengHei UI',
      _ => 'Segoe UI Variable Display',
    };
  } else if (checkPlatform([TargetPlatform.linux])) {
    fontFamily = switch (LocaleSettings.currentLocale) {
      AppLocale.ja => 'Noto Sans CJK JP',
      AppLocale.ko => 'Noto Sans CJK KR',
      AppLocale.zhCn => 'Noto Sans CJK SC',
      AppLocale.zhHk || AppLocale.zhTw => 'Noto Sans CJK TC',
      _ => 'Noto Sans',
    };
  } else {
    fontFamily = null;
  }

  if (md3Extended) {
    return _buildMd3ExtendedTheme(
      colorScheme: colorScheme,
      fontFamily: fontFamily,
      borderRadius: borderRadius,
      lightInputBorder: lightInputBorder,
      darkInputBorder: darkInputBorder,
    );
  }

  return ThemeData(
    colorScheme: colorScheme,
    useMaterial3: true,
    // same density on all platforms so desktop matches mobile (defaults to compact on desktop)
    visualDensity: VisualDensity.standard,
    navigationBarTheme: colorScheme.brightness == Brightness.dark
        ? NavigationBarThemeData(
            iconTheme: WidgetStateProperty.all(const IconThemeData(color: Colors.white)),
          )
        : null,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colorScheme.secondaryContainer,
      border: colorScheme.brightness == Brightness.light ? lightInputBorder : darkInputBorder,
      focusedBorder: colorScheme.brightness == Brightness.light ? lightInputBorder : darkInputBorder,
      enabledBorder: colorScheme.brightness == Brightness.light ? lightInputBorder : darkInputBorder,
      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 10),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        foregroundColor: colorScheme.brightness == Brightness.dark ? Colors.white : null,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    ),
    fontFamily: fontFamily,
  );
}

/// Material Design 3 Extended 主题 - 更丰富的色彩层级、曲面色调、阴影和形状
ThemeData _buildMd3ExtendedTheme({
  required ColorScheme colorScheme,
  required String? fontFamily,
  required BorderRadius borderRadius,
  required OutlineInputBorder lightInputBorder,
  required OutlineInputBorder darkInputBorder,
}) {
  final isDark = colorScheme.brightness == Brightness.dark;

  // Md3 Extended 扩展色彩空间
  final surfaceContainerHighest = ElevationOverlay.applySurfaceTint(
    colorScheme.surface,
    colorScheme.surfaceTint,
    6,
  );
  final surfaceContainerHigh = ElevationOverlay.applySurfaceTint(
    colorScheme.surface,
    colorScheme.surfaceTint,
    4,
  );
  final surfaceContainer = ElevationOverlay.applySurfaceTint(
    colorScheme.surface,
    colorScheme.surfaceTint,
    2,
  );
  final surfaceContainerLow = ElevationOverlay.applySurfaceTint(
    colorScheme.surface,
    colorScheme.surfaceTint,
    1,
  );

  return ThemeData(
    colorScheme: colorScheme,
    useMaterial3: true,
    visualDensity: VisualDensity.standard,
    scaffoldBackgroundColor: isDark ? colorScheme.surface : surfaceContainerLow,
    fontFamily: fontFamily,

    // ===== 扩展形状系统 =====
    cardTheme: CardThemeData(
      elevation: 0,
      color: surfaceContainer,
      surfaceTintColor: colorScheme.surfaceTint,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      shadowColor: colorScheme.shadow.withValues(alpha: isDark ? 0.3 : 0.15),
    ),

    // ===== 扩展 AppBar =====
    appBarTheme: AppBarTheme(
      backgroundColor: isDark ? surfaceContainer : colorScheme.surface,
      surfaceTintColor: colorScheme.surfaceTint,
      foregroundColor: colorScheme.onSurface,
      elevation: 0,
      scrolledUnderElevation: 2,
      shadowColor: colorScheme.shadow.withValues(alpha: isDark ? 0.25 : 0.1),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(12)),
      ),
      centerTitle: true,
      titleTextStyle: TextStyle(
        color: colorScheme.onSurface,
        fontSize: 18,
        fontWeight: FontWeight.w600,
        fontFamily: fontFamily,
      ),
    ),

    // ===== 扩展 NavigationBar =====
    navigationBarTheme: NavigationBarThemeData(
      height: 72,
      backgroundColor: isDark ? surfaceContainerHigh.withValues(alpha: 0.9) : surfaceContainer.withValues(alpha: 0.9),
      surfaceTintColor: colorScheme.surfaceTint,
      indicatorColor: colorScheme.secondaryContainer,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return IconThemeData(color: colorScheme.onSecondaryContainer, size: 26);
        }
        return IconThemeData(
          color: isDark ? Colors.white70 : colorScheme.onSurfaceVariant,
          size: 24,
        );
      }),
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final base = TextStyle(fontFamily: fontFamily, fontSize: 12);
        if (states.contains(WidgetState.selected)) {
          return base.copyWith(fontWeight: FontWeight.w600, color: colorScheme.onSurface);
        }
        return base.copyWith(color: isDark ? Colors.white60 : colorScheme.onSurfaceVariant);
      }),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),

    // ===== 扩展 NavigationRail =====
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: surfaceContainer,
      surfaceTintColor: colorScheme.surfaceTint,
      indicatorColor: colorScheme.secondaryContainer,
      indicatorShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      selectedIconTheme: IconThemeData(color: colorScheme.onSecondaryContainer, size: 26),
      unselectedIconTheme: IconThemeData(
        color: isDark ? Colors.white60 : colorScheme.onSurfaceVariant,
        size: 24,
      ),
      selectedLabelTextStyle: TextStyle(
        fontWeight: FontWeight.w600,
        color: colorScheme.onSurface,
        fontFamily: fontFamily,
      ),
      unselectedLabelTextStyle: TextStyle(
        color: isDark ? Colors.white60 : colorScheme.onSurfaceVariant,
        fontFamily: fontFamily,
      ),
    ),

    // ===== 扩展输入框 =====
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surfaceContainerHigh,
      border: isDark ? darkInputBorder : lightInputBorder,
      focusedBorder: isDark ? darkInputBorder : lightInputBorder,
      enabledBorder: isDark ? darkInputBorder : lightInputBorder,
      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 14),
      hintStyle: TextStyle(color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6)),
      helperStyle: TextStyle(color: colorScheme.onSurfaceVariant),
    ),

    // ===== 扩展按钮 =====
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        foregroundColor: isDark ? Colors.white : colorScheme.onPrimaryContainer,
        backgroundColor: surfaceContainerHigh,
        surfaceTintColor: colorScheme.surfaceTint,
        elevation: 2,
        shadowColor: colorScheme.shadow.withValues(alpha: isDark ? 0.3 : 0.15),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        textStyle: TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w500, fontSize: 14),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        textStyle: TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w500, fontSize: 14),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        textStyle: TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w500),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        textStyle: TextStyle(fontFamily: fontFamily, fontWeight: FontWeight.w500),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        backgroundColor: surfaceContainerHigh,
        foregroundColor: colorScheme.onSurface,
        highlightColor: colorScheme.secondaryContainer.withValues(alpha: 0.4),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    ),

    // ===== 扩展 Chip =====
    chipTheme: ChipThemeData(
      backgroundColor: surfaceContainerHigh,
      selectedColor: colorScheme.secondaryContainer,
      labelStyle: TextStyle(color: colorScheme.onSurface, fontFamily: fontFamily),
      secondaryLabelStyle: TextStyle(color: colorScheme.onSecondaryContainer, fontFamily: fontFamily),
      checkmarkColor: colorScheme.onSecondaryContainer,
      deleteIconColor: colorScheme.onSurfaceVariant,
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
      ),
    ),

    // ===== 扩展 Divider =====
    dividerTheme: DividerThemeData(
      color: colorScheme.outlineVariant.withValues(alpha: isDark ? 0.3 : 0.5),
      thickness: 1,
      space: 24,
      indent: 16,
      endIndent: 16,
    ),

    // ===== 扩展 ListTile =====
    listTileTheme: ListTileThemeData(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      titleTextStyle: TextStyle(
        color: colorScheme.onSurface,
        fontFamily: fontFamily,
        fontSize: 15,
        fontWeight: FontWeight.w500,
      ),
      subtitleTextStyle: TextStyle(
        color: colorScheme.onSurfaceVariant,
        fontFamily: fontFamily,
        fontSize: 13,
      ),
      iconColor: colorScheme.onSurfaceVariant,
    ),

    // ===== 扩展 Switch =====
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return colorScheme.onPrimary;
        }
        return isDark ? colorScheme.outlineVariant : colorScheme.outline;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return colorScheme.primary;
        }
        return isDark ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.8) : colorScheme.surfaceContainerHighest;
      }),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return Colors.transparent;
        }
        return isDark ? colorScheme.outlineVariant.withValues(alpha: 0.8) : colorScheme.outline;
      }),
    ),

    // ===== 扩展 Checkbox =====
    checkboxTheme: CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return colorScheme.primary;
        }
        return Colors.transparent;
      }),
      checkColor: WidgetStateProperty.all(colorScheme.onPrimary),
      side: BorderSide(color: isDark ? colorScheme.outlineVariant : colorScheme.outline),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
    ),

    // ===== 扩展 Radio =====
    radioTheme: RadioThemeData(
      fillColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return colorScheme.primary;
        }
        return isDark ? colorScheme.outlineVariant : colorScheme.outline;
      }),
    ),

    // ===== 扩展 Slider =====
    sliderTheme: SliderThemeData(
      activeTrackColor: colorScheme.primary,
      inactiveTrackColor: colorScheme.secondaryContainer.withValues(alpha: isDark ? 0.4 : 0.6),
      thumbColor: colorScheme.primary,
      overlayColor: colorScheme.primary.withValues(alpha: 0.12),
      trackHeight: 4,
    ),

    // ===== 扩展 Dialog =====
    dialogTheme: DialogThemeData(
      backgroundColor: surfaceContainerHigh,
      surfaceTintColor: colorScheme.surfaceTint,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
      ),
      titleTextStyle: TextStyle(
        color: colorScheme.onSurface,
        fontFamily: fontFamily,
        fontSize: 20,
        fontWeight: FontWeight.w600,
      ),
      contentTextStyle: TextStyle(
        color: colorScheme.onSurfaceVariant,
        fontFamily: fontFamily,
        fontSize: 14,
      ),
      shadowColor: colorScheme.shadow.withValues(alpha: isDark ? 0.4 : 0.2),
      elevation: 6,
    ),

    // ===== 扩展 BottomSheet =====
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: surfaceContainerHigh,
      surfaceTintColor: colorScheme.surfaceTint,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      showDragHandle: true,
      dragHandleColor: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
      dragHandleSize: const Size(36, 4),
      elevation: 4,
      shadowColor: colorScheme.shadow.withValues(alpha: isDark ? 0.3 : 0.15),
    ),

    // ===== 扩展 SnackBar =====
    snackBarTheme: SnackBarThemeData(
      backgroundColor: isDark ? surfaceContainerHighest : colorScheme.inverseSurface,
      contentTextStyle: TextStyle(
        color: isDark ? colorScheme.onSurface : colorScheme.onInverseSurface,
        fontFamily: fontFamily,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      behavior: SnackBarBehavior.floating,
      elevation: 4,
      width: 480,
      actionTextColor: colorScheme.primaryContainer,
    ),

    // ===== 扩展 TabBar =====
    tabBarTheme: TabBarTheme(
      labelColor: colorScheme.onSurface,
      unselectedLabelColor: colorScheme.onSurfaceVariant,
      labelStyle: TextStyle(fontWeight: FontWeight.w600, fontFamily: fontFamily),
      unselectedLabelStyle: TextStyle(fontWeight: FontWeight.normal, fontFamily: fontFamily),
      indicatorColor: colorScheme.primary,
      indicatorSize: TabBarIndicatorSize.label,
      indicator: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: colorScheme.secondaryContainer,
      ),
      dividerColor: Colors.transparent,
      splashFactory: InkSparkle.splashFactory,
    ),

    // ===== 扩展 ProgressIndicator =====
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: colorScheme.primary,
      linearTrackColor: colorScheme.secondaryContainer.withValues(alpha: 0.4),
      circularTrackColor: colorScheme.secondaryContainer.withValues(alpha: 0.4),
      linearMinHeight: 4,
    ),

    // ===== 扩展 ExpansionTile =====
    expansionTileTheme: ExpansionTileThemeData(
      backgroundColor: surfaceContainer,
      collapsedBackgroundColor: surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      collapsedShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      iconColor: colorScheme.primary,
      collapsedIconColor: colorScheme.onSurfaceVariant,
      textColor: colorScheme.onSurface,
      collapsedTextColor: colorScheme.onSurfaceVariant,
      tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      childrenPadding: const EdgeInsets.only(bottom: 12),
    ),
  );
}

Future<void> updateSystemOverlayStyle(BuildContext context) async {
  final brightness = Theme.of(context).brightness;
  await updateSystemOverlayStyleWithBrightness(brightness);
}

Future<void> updateSystemOverlayStyleWithBrightness(Brightness brightness) async {
  if (checkPlatform([TargetPlatform.android])) {
    // See https://github.com/flutter/flutter/issues/90098
    final darkMode = brightness == Brightness.dark;
    final androidSdkInt = RefenaScope.defaultRef.read(deviceInfoProvider).androidSdkInt ?? 0;
    final bool edgeToEdge = androidSdkInt >= 29;

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge); // ignore: unawaited_futures

    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: brightness == Brightness.light ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: edgeToEdge ? Colors.transparent : (darkMode ? Colors.black : Colors.white),
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness: darkMode ? Brightness.light : Brightness.dark,
      ),
    );
  } else {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarBrightness: brightness, // iOS
        statusBarColor: Colors.transparent, // Not relevant to this issue
      ),
    );
  }
}

extension ThemeDataExt on ThemeData {
  /// This is the actual [cardColor] being used.
  Color get cardColorWithElevation {
    return ElevationOverlay.applySurfaceTint(cardColor, colorScheme.surfaceTint, 1);
  }

  /// Md3 Extended: 获取容器颜色
  Color get surfaceContainer {
    return ElevationOverlay.applySurfaceTint(
      colorScheme.surface,
      colorScheme.surfaceTint,
      2,
    );
  }

  Color get surfaceContainerLow {
    return ElevationOverlay.applySurfaceTint(
      colorScheme.surface,
      colorScheme.surfaceTint,
      1,
    );
  }

  Color get surfaceContainerHigh {
    return ElevationOverlay.applySurfaceTint(
      colorScheme.surface,
      colorScheme.surfaceTint,
      4,
    );
  }

  Color get surfaceContainerHighest {
    return ElevationOverlay.applySurfaceTint(
      colorScheme.surface,
      colorScheme.surfaceTint,
      6,
    );
  }
}

extension ColorSchemeExt on ColorScheme {
  Color get warning {
    return Colors.orange;
  }

  Color? get secondaryContainerIfDark {
    return brightness == Brightness.dark ? secondaryContainer : null;
  }

  Color? get onSecondaryContainerIfDark {
    return brightness == Brightness.dark ? onSecondaryContainer : null;
  }
}

extension InputDecorationThemeExt on InputDecorationThemeData {
  BorderRadius get borderRadius => _borderRadius;
}

ColorScheme _determineColorScheme(ColorMode mode, Color customColor, Brightness brightness, DynamicColors? dynamicColors) {
  final defaultColorScheme = ColorScheme.fromSeed(
    seedColor: Colors.teal,
    brightness: brightness,
  );

  final colorScheme = switch (mode) {
    ColorMode.system => brightness == Brightness.light ? dynamicColors?.light : dynamicColors?.dark,
    ColorMode.localsend => null,
    ColorMode.oled => (dynamicColors?.dark ?? defaultColorScheme).copyWith(
      surface: Colors.black,
    ),
    ColorMode.yaru => throw 'Should reach here',
    ColorMode.custom => ColorScheme.fromSeed(
      seedColor: customColor,
      brightness: brightness,
    ),
  };

  return colorScheme ?? defaultColorScheme;
}

ThemeData _getYaruTheme(Brightness brightness, bool md3Extended) {
  final baseTheme = brightness == Brightness.light ? yaru.yaruLight : yaru.yaruDark;
  final colorScheme = baseTheme.colorScheme;
  final borderRadius = md3Extended ? _md3ExBorderRadius : _borderRadius;

  final lightInputBorder = OutlineInputBorder(
    borderSide: BorderSide(color: colorScheme.secondaryContainer),
    borderRadius: borderRadius,
  );

  final darkInputBorder = OutlineInputBorder(
    borderSide: BorderSide(color: colorScheme.secondaryContainer),
    borderRadius: borderRadius,
  );

  return baseTheme.copyWith(
    // same density on all platforms so desktop matches mobile (defaults to compact on desktop)
    visualDensity: VisualDensity.standard,
    navigationBarTheme: colorScheme.brightness == Brightness.dark
        ? NavigationBarThemeData(
            iconTheme: WidgetStateProperty.all(const IconThemeData(color: Colors.white)),
          )
        : null,
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colorScheme.secondaryContainer,
      border: colorScheme.brightness == Brightness.light ? lightInputBorder : darkInputBorder,
      focusedBorder: colorScheme.brightness == Brightness.light ? lightInputBorder : darkInputBorder,
      enabledBorder: colorScheme.brightness == Brightness.light ? lightInputBorder : darkInputBorder,
      contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 10),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        foregroundColor: colorScheme.brightness == Brightness.dark ? Colors.white : null,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
    ),
  );
}
