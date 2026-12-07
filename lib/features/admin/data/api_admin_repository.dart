import '../../../core/network/api_client.dart';
import '../../../core/network/domain_mapping.dart';
import '../domain/admin_repository.dart';

class ApiAdminRepository implements AdminRepository {
  ApiAdminRepository(this._api);
  final ApiClient _api;
  @override
  Future<AdminSnapshot> load() => domainCall(() async {
    final data = await Future.wait([
      _api.request('GET', '/admin/accounts'),
      _api.request('GET', '/admin/offers'),
      _api.request('GET', '/orders'),
      _api.request('GET', '/complaints'),
      _api.request('GET', '/admin/metrics'),
      _api.request('GET', '/admin/reviews'),
    ]);
    final accounts = [
      for (final json in data[0]['items'] as List)
        AdminAccount(
          accountFromJson(Map<String, dynamic>.from(json)),
          json['phone'] as String? ?? '',
          json['profile']?['name'] as String? ?? '',
          json['profile']?['address'] as String? ?? '',
          json['profile']?['description'] as String? ?? '',
        ),
    ];
    final names = {
      for (final item in accounts)
        item.account.id: item.organization.isEmpty
            ? item.account.name
            : item.organization,
    };
    return AdminSnapshot(
      accounts: accounts,
      reviews: [
        for (final r in data[5]['items'] as List)
          AccountReview(
            r['account_name'] ?? r['user_id'],
            r['reviewer_name'] ?? r['reviewer_id'],
            r['action'],
            r['reason'] ?? '',
            DateTime.parse(r['at']).toLocal(),
          ),
      ],
      offers: [
        for (final json in data[1]['items'] as List)
          ModeratedOffer(
            id: json['id'] as String,
            title: json['title'] as String,
            provider:
                names[json['provider_id']] ?? json['provider_id'] as String,
            status: json['status'] as String,
            available: json['available_portions'] as int,
            price: (json['unit_price_minor'] as num) / 100,
            expires: DateTime.fromMillisecondsSinceEpoch(
              json['expires_at'] as int,
            ),
            reason: json['moderation_reason'] as String? ?? '',
          ),
      ],
      orders: [
        for (final json in data[2]['items'] as List)
          orderFromJson(Map<String, dynamic>.from(json)),
      ],
      complaints: [
        for (final json in data[3]['items'] as List)
          AdminComplaint(
            json['id'] as String,
            json['subject'] as String,
            json['message'] as String,
            json['status'] as String,
            names[json['user_id']] ?? json['user_id'] as String,
            DateTime.parse(json['created_at'] as String).toLocal(),
          ),
      ],
      sales: (data[4]['sales_minor'] as num) / 100,
    );
  });
  @override
  Future<void> decide(String id, String action, String reason) =>
      domainCall(() async {
        await _api.request(
          'POST',
          '/admin/accounts/$id/decisions',
          body: {'action': action, 'reason': reason},
        );
      });
  @override
  Future<void> moderate(String id, bool visible, String reason) =>
      domainCall(() async {
        await _api.request(
          'PATCH',
          '/admin/offers/$id',
          body: {'status': visible ? 'published' : 'hidden', 'reason': reason},
        );
      });
  @override
  Future<void> setComplaintStatus(String id, String status) => domainCall(
    () async {
      await _api.request('PATCH', '/complaints/$id', body: {'status': status});
    },
  );
  @override
  Future<List<ComplaintMessage>> messages(String complaintId) =>
      domainCall(() async {
        final data = await _api.request(
          'GET',
          '/complaints/$complaintId/messages',
        );
        return [
          for (final json in data['items'] as List)
            ComplaintMessage(
              json['sender_id'] as String,
              json['body'] as String,
              DateTime.parse(json['at'] as String).toLocal(),
            ),
        ];
      });
  @override
  Future<void> reply(String complaintId, String body) => domainCall(() async {
    await _api.request(
      'POST',
      '/complaints/$complaintId/messages',
      body: {'body': body.trim()},
    );
  });
}
