import '../features/profile/data/api_profile_repository.dart';
import '../core/network/api_client.dart';
import '../features/auth/data/api_auth_repository.dart';
import '../features/home/data/api_home_repository.dart';
import '../features/account/data/api_account_repository.dart';
import 'app_dependencies.dart';
import '../features/admin/data/api_admin_repository.dart';
import '../features/home/data/mock_home_repository.dart';

AppDependencies createDependencies() {
  final api = ApiClient();
  return AppDependencies(
    preview: const MockHomeRepository(),
    profile: ApiProfileRepository(api),
    auth: ApiAuthRepository(api),
    admin: ApiAdminRepository(api),
    customer: ApiHomeRepository(api),
    account: ApiAccountRepository(api),
  );
}
