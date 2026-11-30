import '../../../core/domain/account.dart';
import '../../../core/presentation/action_model.dart';
import '../domain/auth_repository.dart';

class LoginViewModel extends ActionModel {
  LoginViewModel(this._repository);
  final AuthRepository _repository;
  Future<Account?> login(String email, String password) =>
      run(() => _repository.login(email, password));
}
