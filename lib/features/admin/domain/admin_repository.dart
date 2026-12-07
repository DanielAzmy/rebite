import '../../../core/domain/account.dart';

class AdminAccount {
  const AdminAccount(
    this.account,
    this.phone,
    this.organization,
    this.address,
    this.description,
  );
  final Account account;
  final String phone, organization, address, description;
  List<String> get actions => account.isAdmin
      ? []
      : switch (account.status) {
          'pending_review' => ['approve', 'reject'],
          'active' => ['suspend'],
          'suspended' || 'rejected' => ['reinstate'],
          _ => [],
        };
}

class ModeratedOffer {
  const ModeratedOffer({
    required this.id,
    required this.title,
    required this.provider,
    required this.status,
    required this.available,
    required this.price,
    required this.expires,
    required this.reason,
  });
  final String id, title, provider, status, reason;
  final int available;
  final num price;
  final DateTime expires;
  bool get expired => !expires.isAfter(DateTime.now());
}

class AdminComplaint {
  const AdminComplaint(
    this.id,
    this.subject,
    this.message,
    this.status,
    this.user,
    this.createdAt,
  );
  final String id, subject, message, status, user;
  final DateTime createdAt;
}

class ComplaintMessage {
  const ComplaintMessage(this.sender, this.body, this.at);
  final String sender, body;
  final DateTime at;
}

class AdminSnapshot {
  const AdminSnapshot({
    required this.accounts,
    required this.offers,
    required this.orders,
    required this.complaints,
    required this.sales,
    this.reviews = const [],
  });
  final List<AdminAccount> accounts;
  final List<ModeratedOffer> offers;
  final List<Order> orders;
  final List<AdminComplaint> complaints;
  final num sales;
  final List<AccountReview> reviews;
  int get pending =>
      accounts.where((a) => a.account.status == 'pending_review').length;
  int get activeOffers => offers
      .where((o) => o.status == 'published' && !o.expired && o.available > 0)
      .length;
  int get openComplaints => complaints
      .where((c) => ['open', 'in_progress'].contains(c.status))
      .length;
}

abstract interface class AdminRepository {
  Future<AdminSnapshot> load();
  Future<void> decide(String id, String action, String reason);
  Future<void> moderate(String id, bool visible, String reason);
  Future<void> setComplaintStatus(String id, String status);
  Future<List<ComplaintMessage>> messages(String complaintId);
  Future<void> reply(String complaintId, String body);
}

class AccountReview {
  const AccountReview(
    this.account,
    this.reviewer,
    this.action,
    this.reason,
    this.at,
  );
  final String account, reviewer, action, reason;
  final DateTime at;
}
