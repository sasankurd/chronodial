import 'package:chronodial/main.dart';
import 'package:chronodial/services/storage_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('ChronoDial boots to the Deep Work dial at 25:00', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.init();

    await tester.pumpWidget(ChronoDialApp(storage: storage));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('25:00'), findsOneWidget);
    expect(find.text('Deep Work'), findsOneWidget);
  });

  test('streak counts consecutive days ending today', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.init();
    final today = DateTime(2026, 12, 19, 10);
    await storage.recordFocus(1500, 'Code', at: today);
    await storage.recordFocus(1500, 'Code', at: DateTime(2026, 12, 18, 10));
    await storage.recordFocus(1500, 'Read', at: DateTime(2026, 12, 16, 10));

    expect(storage.currentStreak(today: today), 2);
    expect(storage.totalFocusSeconds, 4500);
  });
}
