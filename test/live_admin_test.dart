import 'package:flutter_test/flutter_test.dart';
import 'package:rebite/core/network/api_client.dart';
import 'package:rebite/features/admin/data/api_admin_repository.dart';

void main() {
  test(
    'admin repository loads real accounts, offers, orders and metrics',
    () async {
      final api = ApiClient(baseUrl: 'http://127.0.0.1:4000/api/v1');
      try {
        await api.login('admin@rebite.local', 'RebiteLocal!2026');
        final data = await ApiAdminRepository(api).load();
        expect(data.accounts.any((a) => a.account.isAdmin), true);
        expect(data.offers, isNotEmpty);
        expect(data.sales, greaterThanOrEqualTo(0));
        await api.logout();
      } finally {
        api.client.close();
      }
    },
    skip: !const bool.fromEnvironment('REBITE_LIVE_API'),
  );
}
