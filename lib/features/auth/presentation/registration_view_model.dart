import '../../../core/presentation/action_model.dart';
import '../domain/auth_repository.dart';

class RegistrationViewModel extends ActionModel {
  RegistrationViewModel(this._repository);
  final AuthRepository _repository;
  RegistrationOptions? options;
  RegistrationUpload? _logo, _document;
  String? _draft;
  void clearLogo() {
    _logo = null;
  }

  void clearDocument() {
    _document = null;
  }

  Future<void> loadOptions() async {
    await run(() async {
      options = await _repository.registrationOptions();
      return true;
    });
  }

  Future<bool?> register({
    required RegistrationAccount account,
    required String city,
    OrganizationProfile? profile,
    RegistrationFile? logo,
    RegistrationFile? document,
  }) => run(() async {
    if (logo != null && _logo == null) {
      _logo = await _repository.upload(logo, 'logo', draft: _draft);
      _draft = _logo!.draft;
    }
    if (document != null && _document == null) {
      _document = await _repository.upload(
        document,
        'registration_document',
        draft: _draft,
      );
      _draft = _document!.draft;
    }
    return _repository.register(
      RegistrationRequest(
        account: account,
        city: city,
        termsVersion: options!.termsVersion,
        profile: profile,
        logoId: _logo?.id,
        documentId: _document?.id,
        draft: _draft,
      ),
    );
  });
}
