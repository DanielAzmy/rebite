import '../domain/account.dart';
import '../domain/app_failure.dart';
import 'api_client.dart';

Account accountFromJson(Map<String, dynamic> json) => Account(
  id: json['id'] as String? ?? '',
  name: json['full_name'] as String? ?? '',
  email: json['email'] as String? ?? '',
  role: json['role'] as String? ?? '',
  status: json['status'] as String? ?? '',
  city: json['city_id'] as String?,
);
Order orderFromJson(Map<String, dynamic> json) => Order(
  id: json['id'] as String,
  title: (json['offer_title'] ?? json['offer_id']) as String,
  status: json['status'] as String,
  quantity: json['quantity'] as int,
  total: (json['total_minor'] as num) / 100,
  fulfillment: json['fulfillment'] as String,
  address: json['delivery_address'] as String? ?? '',
  customerName: json['customer_name'] as String? ?? '',
  customerPhone: json['customer_phone'] as String? ?? '',
  paymentStatus: json['payment_status'] as String? ?? '',
);
Future<T> domainCall<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on ApiException catch (e) {
    throw AppFailure(e.message);
  }
}
