import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebite/app/rebite_app.dart';
import 'package:rebite/features/home/presentation/customer_home.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'skipping onboarding opens customer preview and search filters local meals',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(const ReBiteApp(previewHome: true));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تخطي'));
      await tester.pumpAndSettle();
      expect(find.byType(CustomerHome), findsOneWidget);
      await tester.tap(find.text('البحث'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'كرواسون');
      await tester.pumpAndSettle();
      expect(find.textContaining('صندوق مخبوزات'), findsOneWidget);
      expect(find.textContaining('وجبة كشري عائلي'), findsNothing);
      await tester.ensureVisible(find.byTooltip('إضافة إلى المفضلة'));
      await tester.tap(find.byTooltip('إضافة إلى المفضلة'));
      await tester.tap(find.text('المفضلة'));
      await tester.pumpAndSettle();
      expect(find.textContaining('صندوق مخبوزات'), findsOneWidget);
      await tester.ensureVisible(find.text('حجز الوجبة'));
      await tester.tap(find.text('حجز الوجبة'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('تأكيد الحجز التجريبي'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('طلباتي'));
      await tester.pumpAndSettle();
      expect(find.text('حجز تجريبي · الكمية 1'), findsOneWidget);
    },
  );
}
