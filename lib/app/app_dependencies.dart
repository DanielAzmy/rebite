import '../features/profile/domain/profile_repository.dart';
import 'package:flutter/widgets.dart';
import '../features/admin/domain/admin_repository.dart';
import '../features/auth/domain/auth_repository.dart';
import '../features/home/domain/home_catalog.dart';
import '../features/home/domain/customer_repository.dart';
import '../features/account/domain/account_repository.dart';

class AppDependencies {
  const AppDependencies({
    required this.auth,
    required this.admin,
    required this.customer,
    required this.account,
    required this.preview,
    this.profile,
  });
  final ProfileRepository? profile;
  final HomeRepository preview;
  final AdminRepository admin;
  final AuthRepository auth;
  final CustomerRepository customer;
  final AccountRepository account;
}

class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.dependencies, required super.child});
  final AppDependencies dependencies;
  static AppDependencies of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.dependencies;
  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      dependencies != oldWidget.dependencies;
}
