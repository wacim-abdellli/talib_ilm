import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talib_ilm/app/theme/app_theme.dart';
import 'package:talib_ilm/core/services/home_widget_snapshot.dart';
import 'package:talib_ilm/features/more/presentation/widgets/theme_selector_sheet.dart';
import 'package:talib_ilm/shared/widgets/home_widget_theme_preview_card.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  Widget wrap(Widget child, {required ThemeData theme, double scale = 1.0}) {
    return MaterialApp(
      theme: theme,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: MediaQuery(
          data: MediaQueryData(
            size: const Size(360, 800),
            textScaler: TextScaler.linear(scale),
          ),
          child: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    );
  }

  for (final scale in <double>[1.0, 1.5, 2.0]) {
    testWidgets(
      'HomeWidgetThemePreviewCard renders cleanly at ${scale}x in light & dark',
      (tester) async {
        for (final theme in <ThemeData>[AppTheme.light(), AppTheme.dark()]) {
          for (final mode in WidgetThemeMode.values) {
            await tester.pumpWidget(
              wrap(
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: HomeWidgetThemePreviewCard(mode: mode),
                ),
                theme: theme,
                scale: scale,
              ),
            );
            await tester.pumpAndSettle();

            expect(find.text('صلاة الظهر'), findsOneWidget);
            expect(find.text('مكة المكرمة'), findsOneWidget);
            expect(tester.takeException(), isNull);
          }
        }
      },
    );
  }

  testWidgets(
    'ThemeSelectorSheet shows live widget preview and switches modes without overflow at 2.0x',
    (tester) async {
      await tester.pumpWidget(
        wrap(
          const ThemeSelectorSheet(),
          theme: AppTheme.light(),
          scale: 2.0,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(HomeWidgetThemePreviewCard), findsOneWidget);
      expect(find.text('يتبع وضع هاتفك تلقائياً (فاتح حالياً)'), findsOneWidget);

      await tester.ensureVisible(find.text('داكن'));
      await tester.tap(find.text('داكن'));
      await tester.pumpAndSettle();
      expect(find.text('ثابت على المظهر الداكن مهما تغيّر وضع الهاتف'), findsOneWidget);

      await tester.ensureVisible(find.text('فاتح'));
      await tester.tap(find.text('فاتح'));
      await tester.pumpAndSettle();
      expect(find.text('ثابت على المظهر الفاتح مهما تغيّر وضع الهاتف'), findsOneWidget);

      expect(tester.takeException(), isNull);
    },
  );
}
