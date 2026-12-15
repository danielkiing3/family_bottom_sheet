import 'package:family_bottom_sheet/family_bottom_sheet.dart';
import 'package:family_bottom_sheet_example/catalog/catalog.dart';
import 'package:family_bottom_sheet_example/catalog/sheet_styles.dart';
import 'package:family_bottom_sheet_example/common/divider/small_divider.dart';
import 'package:family_bottom_sheet_example/demo_mode.dart';
import 'package:family_bottom_sheet_example/presentation/widgets/settings_menu_item.dart';
import 'package:family_bottom_sheet_example/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

final ValueNotifier<bool> _performanceOverlay = ValueNotifier(false);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      systemNavigationBarColor: Colors.transparent,
      statusBarBrightness: Brightness.dark,
      statusBarColor: Colors.transparent,
    ),
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ThemeModeNotifierProvider(
      themeModeNotifier: ThemeModeNotifier(),
      child: Builder(
        builder: (context) {
          return ValueListenableBuilder(
            valueListenable: ThemeModeNotifierProvider.of(context),
            builder: (context, themeMode, _) => ValueListenableBuilder(
              valueListenable: _performanceOverlay,
              builder: (context, showOverlay, _) => MaterialApp(
                title: 'Family Tray Animation',
                showPerformanceOverlay: showOverlay,
                debugShowCheckedModeBanner: !kDemoMode,
                themeMode: themeMode,
                theme: AppTheme.lightTheme,
                highContrastTheme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                highContrastDarkTheme: AppTheme.darkTheme,
                builder: (context, child) {
                  final app = FamilySheetTheme(
                    data: const FamilySheetThemeData(
                      presentation: FamilyPresentationStyle.adaptive(),
                      surfaceBuilder: familySurface,
                    ),
                    child: child!,
                  );
                  return kDemoMode ? DemoTouches(child: app) : app;
                },
                home: const HomeScreen(),
              ),
            ),
          );
        },
      ),
    );
  }
}

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Family Bottom Sheet'),
        actions: [
          IconButton(
            tooltip: 'Performance overlay',
            icon: Icon(IconsaxPlusLinear.chart_2, color: colors.iconDefault),
            onPressed: () =>
                _performanceOverlay.value = !_performanceOverlay.value,
          ),
          IconButton(
            icon: Icon(IconsaxPlusLinear.setting_2, color: colors.iconDefault),
            onPressed: () => ThemeModeNotifierProvider.of(context).toggleMode(),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(left: 24, right: 24, bottom: 48),
        children: [
          for (final section in demoSections) ...[
            _SectionTitle(section.title),
            for (final (index, demo) in section.demos.indexed) ...[
              if (index > 0) const SmallDivider(),
              SettingsMenuItem(
                title: demo.title,
                leadingIcon: demo.icon,
                trailingIcon: IconsaxPlusLinear.arrow_right_3,
                onTap: () => demo.open(context),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 4),
      child: Text(
        title.toUpperCase(),
        style: context.textStyles.labelSmall.copyWith(
          color: context.colors.textWeak,
        ),
      ),
    );
  }
}
