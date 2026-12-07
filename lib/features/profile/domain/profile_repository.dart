import 'dart:typed_data';

class Profile {
  const Profile(
    this.name,
    this.email,
    this.city,
    this.address,
    this.description,
    this.photo,
  );
  final String name, email, city, address, description;
  final Uint8List? photo;
}

abstract interface class ProfileRepository {
  Future<Profile> load();
  Future<void> save(
    String name,
    String city,
    String address,
    String description,
  );
  Future<void> uploadPhoto(String name, List<int> bytes);
  Future<void> removePhoto();
  Future<void> changePassword(String currentPassword, String newPassword);
}
