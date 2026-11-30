import '../../../core/presentation/action_model.dart';
import '../../../core/domain/app_failure.dart';
import '../domain/account_repository.dart';
import '../domain/provider_offer.dart';

class OfferEditorViewModel extends ActionModel {
  OfferEditorViewModel(this._repository, {this.existing});
  final AccountRepository _repository;
  final ProviderOffer? existing;
  OfferOptions? options;
  OfferPhoto? _photo;
  OfferPhoto? get photo => _photo;
  String? _uploadedId;
  void selectPhoto(OfferPhoto photo) {
    _photo = photo;
    _uploadedId = null;
    notifyListeners();
  }

  Future<void> load() async {
    await run(() async {
      options = await _repository.offerOptions();
      return true;
    });
  }

  Future<bool?> save(OfferDraft draft) => run(() async {
    if (draft.title.trim().length < 2 ||
        draft.address.trim().isEmpty ||
        draft.portions < 1 ||
        (!draft.donation && draft.priceMinor <= 0)) {
      throw const AppFailure('راجع الاسم والعنوان والكمية والسعر.');
    }
    if (draft.portions < (existing?.committed ?? 0)) {
      throw const AppFailure('لا يمكن تقليل الكمية عن الوجبات المحجوزة.');
    }
    if (!draft.expiresAt.isAfter(DateTime.now()) ||
        !draft.expiresAt.isAfter(draft.preparedAt)) {
      throw const AppFailure(
        'انتهاء الصلاحية يجب أن يكون في المستقبل وبعد وقت التحضير.',
      );
    }
    if (_photo != null && _uploadedId == null) {
      _uploadedId = await _repository.uploadPhoto(_photo!);
    }
    await _repository.saveOffer(draft, id: existing?.id, photoId: _uploadedId);
    return true;
  });
}
