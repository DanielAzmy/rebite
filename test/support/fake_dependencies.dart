import 'package:rebite/app/app_dependencies.dart';
import 'package:rebite/features/admin/domain/admin_repository.dart';
import 'package:rebite/features/home/data/mock_home_repository.dart';
import 'package:rebite/core/domain/account.dart';
import 'package:rebite/core/domain/app_failure.dart';
import 'package:rebite/features/auth/domain/auth_repository.dart';
import 'package:rebite/features/home/domain/customer_repository.dart';
import 'package:rebite/features/account/domain/account_repository.dart';

class FakeAuthRepository implements AuthRepository {
  bool fail = false;
  int uploads = 0;
  RegistrationRequest? submitted;
  @override
  Account? currentAccount;
  @override
  Future<Account> login(String email, String password) async {
    if (fail) throw const AppFailure('Invalid credentials');
    return currentAccount = Account(
      id: 'user',
      name: 'Test',
      email: email,
      role: 'customer',
      status: 'active',
    );
  }

  @override
  Future<void> logout() async {
    currentAccount = null;
  }

  @override
  Future<RegistrationOptions> registrationOptions() async =>
      const RegistrationOptions('v1', {
        'cities': [RegistrationChoice('cairo', 'Cairo')],
      });
  @override
  Future<RegistrationUpload> upload(
    RegistrationFile file,
    String purpose, {
    String? draft,
  }) async {
    uploads++;
    return RegistrationUpload(purpose, draft ?? 'draft');
  }

  @override
  Future<bool> register(RegistrationRequest request) async {
    submitted = request;
    if (fail) throw const AppFailure('Try again');
    return true;
  }
}

class UnusedCustomerRepository implements CustomerRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Unexpected customer repository call');
}

class UnusedAccountRepository implements AccountRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Unexpected account repository call');
}

AppDependencies fakeDependencies({FakeAuthRepository? auth}) => AppDependencies(
  preview: const MockHomeRepository(),
  auth: auth ?? FakeAuthRepository(),
  admin: UnusedAdminRepository(),
  customer: UnusedCustomerRepository(),
  account: UnusedAccountRepository(),
);

class UnusedAdminRepository implements AdminRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('Unexpected admin call');
}
