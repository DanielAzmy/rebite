import '../../../core/domain/account.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/domain_mapping.dart';
import '../domain/auth_repository.dart';

class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._api);
  final ApiClient _api;
  @override
  Account? get currentAccount =>
      _api.user == null ? null : accountFromJson(_api.user!);
  @override
  Future<Account> login(String email, String password) => domainCall(() async {
    await _api.login(email, password);
    return currentAccount!;
  });
  @override
  Future<void> logout() => domainCall(_api.logout);
  @override
  Future<RegistrationOptions> registrationOptions() => domainCall(() async {
    final data = await _api.request(
      'GET',
      '/registration/options',
      authenticated: false,
    );
    return RegistrationOptions(data['terms_version'] as String, {
      for (final key in [
        'cities',
        'business_types',
        'organization_types',
        'beneficiary_groups',
      ])
        key: [
          for (final item in data[key] as List)
            RegistrationChoice(item['id'] as String, item['name'] as String),
        ],
    });
  });
  @override
  Future<RegistrationUpload> upload(
    RegistrationFile file,
    String purpose, {
    String? draft,
  }) => domainCall(() async {
    final data = await _api.upload(
      file.bytes,
      file.name,
      purpose,
      draft: draft,
    );
    return RegistrationUpload(
      data['file_id'] as String,
      data['draft_token'] as String,
    );
  });
  @override
  Future<bool> register(RegistrationRequest request) => domainCall(() async {
    final account = request.account;
    final profile = request.profile;
    final data = await _api.request(
      'POST',
      '/auth/register',
      authenticated: false,
      body: {
        'full_name': account.name,
        'email': account.email,
        'phone': account.phone,
        'password': account.password,
        'role': account.role,
        'city_id': request.city,
        'accepted_terms_version': request.termsVersion,
        if (profile != null)
          'profile': {
            'name': profile.name,
            'type': profile.type,
            'address': profile.address,
            'description': profile.description,
            'phone': profile.phone,
            'registration_number': profile.registrationNumber,
            'beneficiary_group': profile.beneficiary,
            'city_id': request.city,
            'logo_file_id': request.logoId,
            'registration_document_file_id': request.documentId,
            'draft_token': request.draft,
          },
      },
    );
    return data['status'] == 'active';
  });
}
