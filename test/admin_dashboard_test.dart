import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebite/core/domain/account.dart';
import 'package:rebite/features/admin/domain/admin_repository.dart';
import 'package:rebite/features/admin/presentation/admin_dashboard.dart';
import 'package:rebite/features/admin/presentation/admin_view_model.dart';

class FakeAdminRepository implements AdminRepository {
  @override
  Future<void> reply(String id, String body) async {}
  int decisions = 0;
  String? lastAction, lastReason;
  final pending = const AdminAccount(
    Account(
      id: 'p',
      name: 'Test Kitchen',
      email: 'kitchen@test.local',
      role: 'provider',
      status: 'pending_review',
    ),
    '12345678',
    'Kitchen',
    'Cairo',
    'Meals',
  );
  @override
  Future<AdminSnapshot> load() async => AdminSnapshot(
    accounts: [pending],
    offers: [],
    orders: [],
    complaints: [],
    sales: 25,
  );
  @override
  Future<void> decide(String id, String action, String reason) async {
    decisions++;
    lastAction = action;
    lastReason = reason;
  }

  @override
  Future<void> moderate(String id, bool visible, String reason) async {}
  @override
  Future<void> setComplaintStatus(String id, String status) async {}
  @override
  Future<List<ComplaintMessage>> messages(String id) async => [];
}

void main() {
  test(
    'review model rejects missing reasons and protects admin accounts',
    () async {
      final repo = FakeAdminRepository();
      final model = AdminViewModel(repo);
      expect(await model.decide(repo.pending, 'reject', ' '), isNull);
      expect(repo.decisions, 0);
      expect(
        await model.decide(repo.pending, 'reject', 'Missing details'),
        true,
      );
      expect(repo.lastReason, 'Missing details');
      const admin = AdminAccount(
        Account(
          id: 'admin',
          name: 'Admin',
          email: 'admin@test.local',
          role: 'admin',
          status: 'active',
        ),
        '',
        '',
        '',
        '',
      );
      expect(await model.decide(admin, 'suspend', 'test'), isNull);
      expect(repo.decisions, 1);
      model.dispose();
    },
  );
  test('expired meals cannot be restored by the view model', () async {
    final model = AdminViewModel(FakeAdminRepository());
    final offer = ModeratedOffer(
      id: 'o',
      title: 'Meal',
      provider: 'Kitchen',
      status: 'hidden',
      available: 2,
      price: 5,
      expires: DateTime.now().subtract(const Duration(hours: 1)),
      reason: 'Review',
    );
    expect(await model.moderate(offer, true, ''), isNull);
    expect(model.error, isNotNull);
    model.dispose();
  });
  for (final width in [390.0, 1200.0]) {
    testWidgets(
      'admin dashboard filters accounts and confirms approval at width $width',
      (tester) async {
        tester.view.physicalSize = Size(width, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repo = FakeAdminRepository();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(body: AdminDashboard(repository: repo)),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('مبيعات مدفوعة'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.tap(find.text('مراجعة الحسابات'));
        await tester.pumpAndSettle();
        expect(find.text('Test Kitchen'), findsOneWidget);
        await tester.enterText(find.byType(TextField).first, 'not-found');
        await tester.pumpAndSettle();
        expect(find.text('لا توجد نتائج مطابقة'), findsOneWidget);
        await tester.enterText(find.byType(TextField).first, 'Kitchen');
        await tester.pumpAndSettle();
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('الموافقة'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('الموافقة'));
        await tester.pumpAndSettle();
        expect(repo.decisions, 0);
        await tester.tap(find.text('تأكيد'));
        await tester.pumpAndSettle();
        expect(repo.decisions, 1);
        expect(repo.lastAction, 'approve');
        expect(tester.takeException(), isNull);
      },
    );
  }
}
