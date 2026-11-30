import 'package:flutter/material.dart';
import 'package:rebite/app/app_dependencies.dart';
import 'support/fake_dependencies.dart';
import 'package:rebite/features/auth/presentation/login_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebite/app/rebite_app.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'first launch advances through the illustrations to login and account types',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        ReBiteApp(previewHome: false, dependencies: fakeDependencies()),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('التالي'));
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('ابدأ الآن'));
      await tester.pumpAndSettle();
      expect(
        (await SharedPreferences.getInstance()).getBool('onboarding_completed'),
        true,
      );
      await tester.ensureVisible(find.text('إنشاء حساب جديد'));
      await tester.tap(find.text('إنشاء حساب جديد'));
      await tester.pumpAndSettle();
      expect(find.text('اختيار نوع الحساب'), findsOneWidget);
      await tester.ensureVisible(find.text('متابعة').first);
      await tester.tap(find.text('متابعة').first);
      await tester.pumpAndSettle();
      expect(find.text('إنشاء حساب العميل'), findsOneWidget);
    },
  );
  testWidgets(
    'returning visitor reaches login and empty submission shows errors',
    (tester) async {
      SharedPreferences.setMockInitialValues({'onboarding_completed': true});
      await tester.pumpWidget(
        ReBiteApp(previewHome: false, dependencies: fakeDependencies()),
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pumpAndSettle();
      final submit = find.widgetWithText(FilledButton, 'تسجيل الدخول');
      await tester.ensureVisible(submit);
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(find.text('أدخل بريدًا إلكترونيًا صحيحًا'), findsOneWidget);
    },
  );

  testWidgets(
    'recovery is explicitly unavailable until delivery is configured',
    (tester) async {
      await tester.pumpWidget(
        AppScope(
          dependencies: fakeDependencies(),
          child: const MaterialApp(home: LoginScreen()),
        ),
      );
      await tester.ensureVisible(find.text('نسيت كلمة السر؟'));
      await tester.tap(find.text('نسيت كلمة السر؟'));
      await tester.pump();
      expect(
        find.text('استعادة كلمة المرور غير متاحة حالياً.'),
        findsOneWidget,
      );
    },
  );
}
