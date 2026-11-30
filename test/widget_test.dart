import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:rebite/features/offers/presentation/offers_screen.dart';
import 'package:rebite/features/offers/data/sample_offer_repository.dart';

void main() {
  testWidgets(
    'discount filter shows only discounted meals and can be cleared',
    (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: OffersScreen(repository: SampleOfferRepository()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('أرز بالخضروات'), findsOneWidget);
      await tester.tap(find.text('وجبات مخفضة').first);
      await tester.pumpAndSettle();
      expect(find.text('أرز بالخضروات'), findsNothing);
      expect(find.text('فطائر مشكلة'), findsOneWidget);
      await tester.tap(find.text('الكل'));
      await tester.pumpAndSettle();
      expect(find.text('أرز بالخضروات'), findsOneWidget);
    },
  );
}
