import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebite/core/domain/account.dart';
import 'package:rebite/features/account/domain/account_repository.dart';
import 'package:rebite/features/account/domain/provider_offer.dart';
import 'package:rebite/features/account/presentation/offer_editor.dart';
import 'package:rebite/features/account/presentation/offer_editor_view_model.dart';
import 'package:rebite/features/account/presentation/provider_dashboard.dart';
import 'package:rebite/core/domain/app_failure.dart';

class ProviderFake implements AccountRepository {
  OfferDraft? saved;
  int uploads = 0;
  bool fail = false;
  @override
  Future<OfferOptions> offerOptions() async => const OfferOptions(
    [OfferChoice('meals', 'Meals')],
    [OfferChoice('cairo', 'Cairo')],
  );
  @override
  Future<String> uploadPhoto(OfferPhoto photo) async {
    uploads++;
    return 'photo';
  }

  @override
  Future<void> saveOffer(
    OfferDraft draft, {
    String? id,
    String? photoId,
  }) async {
    if (fail) throw const AppFailure('Try again');
    saved = draft;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

OfferDraft draft({int portions = 5, DateTime? expires}) => OfferDraft(
  title: 'Meal',
  description: '',
  donation: false,
  portions: portions,
  priceMinor: 1250,
  category: 'meals',
  city: 'cairo',
  preparedAt: DateTime.now(),
  expiresAt: expires ?? DateTime.now().add(const Duration(hours: 3)),
  address: 'Cairo',
);
void main() {
  test(
    'editor rejects expired meals and reducing committed inventory before API writes',
    () async {
      final repo = ProviderFake();
      final model = OfferEditorViewModel(
        repo,
        existing: ProviderOffer('id', 'published', 2, draft()),
      );
      expect(await model.save(draft(portions: 2)), isNull);
      expect(repo.saved, isNull);
      expect(
        await model.save(
          draft(expires: DateTime.now().subtract(const Duration(hours: 1))),
        ),
        isNull,
      );
      expect(await model.save(draft()), true);
      model.dispose();
    },
  );
  test('photo upload is reused after failed offer submission', () async {
    final repo = ProviderFake()..fail = true;
    final model = OfferEditorViewModel(repo);
    model.selectPhoto(OfferPhoto('meal.png', Uint8List.fromList([1])));
    expect(await model.save(draft()), isNull);
    repo.fail = false;
    expect(await model.save(draft()), true);
    expect(repo.uploads, 1);
    model.dispose();
  });
  testWidgets('editor validates title and saves edited price in minor units', (
    tester,
  ) async {
    final repo = ProviderFake();
    await tester.pumpWidget(
      MaterialApp(
        home: OfferEditor(
          repository: repo,
          existing: ProviderOffer('id', 'published', 5, draft()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'اسم الوجبة'),
      '',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('حفظ التعديلات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ التعديلات'));
    await tester.pumpAndSettle();
    expect(repo.saved, isNull);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'اسم الوجبة'),
      'New meal',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'سعر الوجبة بالجنيه'),
      '17.25',
    );
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('حفظ التعديلات'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('حفظ التعديلات'));
    await tester.pumpAndSettle();
    expect(repo.saved!.priceMinor, 1725);
  });
  testWidgets('provider sees counts, create action and pause action', (
    tester,
  ) async {
    var add = false;
    bool? published;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProviderDashboard(
            overview: AccountOverview(
              const Account(
                id: 'p',
                name: 'Provider',
                email: 'p@test.local',
                role: 'provider',
                status: 'active',
              ),
              [],
              [],
              offers: [ProviderOffer('id', 'published', 5, draft())],
            ),
            busy: false,
            onEdit: (_) => add = true,
            onToggle: (_, value) => published = value,
            onTransition: (_, _) {},
            onRefresh: () async {},
          ),
        ),
      ),
    );
    await tester.tap(find.text('إضافة وجبة'));
    expect(add, true);
    await tester.ensureVisible(find.text('إيقاف مؤقت'));
    await tester.tap(find.text('إيقاف مؤقت'));
    expect(published, false);
  });
}
