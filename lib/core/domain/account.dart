class Account {
  const Account({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    this.city,
  });
  final String id, name, email, role, status;
  final String? city;
  bool get isActive => status == 'active';
  bool get isAdmin => role == 'admin';
  bool get isCustomer => (role == 'customer' || role == 'charity') && isActive;
}

class Order {
  const Order({
    required this.id,
    required this.title,
    required this.status,
    required this.quantity,
    required this.total,
    required this.fulfillment,
  });
  final String id, title, status, fulfillment;
  final int quantity;
  final num total;
  bool get canCancel => ['requested', 'accepted'].contains(status);
  List<String> get providerActions => switch (status) {
    'requested' => ['accept', 'reject'],
    'accepted' => ['mark_ready'],
    'ready' => fulfillment == 'delivery' ? ['dispatch'] : ['complete'],
    'out_for_delivery' => ['complete'],
    _ => [],
  };
}
