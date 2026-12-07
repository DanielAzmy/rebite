import '../../../core/presentation/action_model.dart';
import '../../../core/domain/app_failure.dart';
import '../domain/admin_repository.dart';

class AdminViewModel extends ActionModel {
  AdminViewModel(this._repository);
  final AdminRepository _repository;
  AdminSnapshot? snapshot;
  Future<AdminSnapshot> load() async => snapshot = await _repository.load();
  Future<bool?> decide(AdminAccount account, String action, String reason) =>
      run(() async {
        if (!account.actions.contains(action)) {
          throw const AppFailure('هذا الإجراء غير متاح للحساب.');
        }
        if (['reject', 'suspend'].contains(action) && reason.trim().isEmpty) {
          throw const AppFailure('اكتب سبب القرار.');
        }
        await _repository.decide(account.account.id, action, reason.trim());
        return true;
      });
  Future<bool?> moderate(ModeratedOffer offer, bool visible, String reason) =>
      run(() async {
        if (visible && offer.expired) {
          throw const AppFailure('لا يمكن نشر وجبة منتهية الصلاحية.');
        }
        if (!visible && reason.trim().isEmpty) {
          throw const AppFailure('اكتب سبب إخفاء الوجبة.');
        }
        await _repository.moderate(offer.id, visible, reason.trim());
        return true;
      });
  Future<bool?> setStatus(AdminComplaint complaint, String status) =>
      run(() async {
        await _repository.setComplaintStatus(complaint.id, status);
        return true;
      });
  Future<List<ComplaintMessage>> messages(String id) =>
      _repository.messages(id);
  Future<bool?> reply(String id, String body) => run(() async {
    if (body.trim().isEmpty || body.trim().length > 5000) {
      throw const AppFailure('اكتب رسالة لا تتجاوز 5000 حرف.');
    }
    await _repository.reply(id, body.trim());
    return true;
  });
}
