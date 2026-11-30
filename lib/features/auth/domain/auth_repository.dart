import '../../../core/domain/account.dart';

class RegistrationChoice {
  const RegistrationChoice(this.id, this.name);
  final String id, name;
}

class RegistrationOptions {
  const RegistrationOptions(this.termsVersion, this.choices);
  final String termsVersion;
  final Map<String, List<RegistrationChoice>> choices;
}

class RegistrationAccount {
  const RegistrationAccount({
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
    required this.role,
  });
  final String name, email, phone, password, role;
}

class OrganizationProfile {
  const OrganizationProfile({
    required this.name,
    required this.type,
    required this.address,
    required this.description,
    required this.phone,
    required this.registrationNumber,
    this.beneficiary,
  });
  final String name, type, address, description, phone, registrationNumber;
  final String? beneficiary;
}

class RegistrationFile {
  const RegistrationFile(this.name, this.bytes);
  final String name;
  final List<int> bytes;
}

class RegistrationUpload {
  const RegistrationUpload(this.id, this.draft);
  final String id, draft;
}

class RegistrationRequest {
  const RegistrationRequest({
    required this.account,
    required this.city,
    required this.termsVersion,
    this.profile,
    this.logoId,
    this.documentId,
    this.draft,
  });
  final RegistrationAccount account;
  final String city, termsVersion;
  final OrganizationProfile? profile;
  final String? logoId, documentId, draft;
}

abstract interface class AuthRepository {
  Account? get currentAccount;
  Future<Account> login(String email, String password);
  Future<void> logout();
  Future<RegistrationOptions> registrationOptions();
  Future<RegistrationUpload> upload(
    RegistrationFile file,
    String purpose, {
    String? draft,
  });
  Future<bool> register(RegistrationRequest request);
}
