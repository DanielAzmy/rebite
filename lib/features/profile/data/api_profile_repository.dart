import '../../../core/network/api_client.dart';
import '../../../core/network/domain_mapping.dart';
import '../domain/profile_repository.dart';

class ApiProfileRepository implements ProfileRepository {
  ApiProfileRepository(this._api);
  final ApiClient _api;
  @override
  Future<Profile> load() => domainCall(() async {
    final u = await _api.request('GET', '/me');
    _api.user = u;
    return Profile(
      u['full_name'] ?? '',
      u['email'] ?? '',
      u['city_id'] ?? '',
      u['address'] ?? u['profile']?['address'] ?? '',
      u['description'] ?? u['profile']?['description'] ?? '',
      u['photo_file_id'] == null
          ? null
          : await _api.imageBytes(u['photo_file_id']),
    );
  });
  @override
  Future<void> save(
    String name,
    String city,
    String address,
    String description,
  ) => domainCall(() async {
    _api.user = await _api.request(
      'PATCH',
      '/me',
      body: {
        'full_name': name.trim(),
        'city_id': city,
        'address': address.trim(),
        'description': description.trim(),
      },
    );
  });
  @override
  Future<void> uploadPhoto(String name, List<int> bytes) =>
      domainCall(() async {
        await _api.upload(bytes, name, 'profile_photo', profilePhoto: true);
      });
  @override
  Future<void> removePhoto() => domainCall(() async {
    await _api.request('DELETE', '/me/photo');
  });
  @override
  Future<void> changePassword(String currentPassword, String newPassword) =>
      domainCall(() async {
        await _api.request(
          'POST',
          '/me/password',
          body: {
            'current_password': currentPassword,
            'new_password': newPassword,
          },
        );
        await _api.logout();
      });
}
