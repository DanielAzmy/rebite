import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:rebite/features/auth/presentation/login_view_model.dart';
import 'package:rebite/features/auth/presentation/registration_view_model.dart';
import 'package:rebite/features/auth/domain/auth_repository.dart';
import 'support/fake_dependencies.dart';

void main() {
  test(
    'login model exposes loading, domain errors and successful retry without HTTP',
    () async {
      final repository = FakeAuthRepository()..fail = true;
      final model = LoginViewModel(repository);
      final states = <bool>[];
      model.addListener(() => states.add(model.busy));
      expect(await model.login('test@example.com', 'password'), isNull);
      expect(model.error, 'Invalid credentials');
      expect(states, [true, false]);
      repository.fail = false;
      expect(
        (await model.login('test@example.com', 'password'))!.isCustomer,
        true,
      );
      expect(model.error, isNull);
      model.dispose();
    },
  );
  test(
    'registration model retains upload references across failed submission',
    () async {
      final repository = FakeAuthRepository();
      final model = RegistrationViewModel(repository);
      await model.loadOptions();
      repository.fail = true;
      const account = RegistrationAccount(
        name: 'Test',
        email: 'test@example.com',
        phone: '12345678',
        password: 'password',
        role: 'provider',
      );
      const logo = RegistrationFile('logo.png', [1, 2]);
      expect(
        await model.register(account: account, city: 'cairo', logo: logo),
        isNull,
      );
      repository.fail = false;
      expect(
        await model.register(account: account, city: 'cairo', logo: logo),
        true,
      );
      expect(repository.uploads, 1);
      expect(repository.submitted!.logoId, 'logo');
      expect(repository.submitted!.termsVersion, 'v1');
      model.dispose();
    },
  );
  test(
    'presentation and domain cannot import networking or concrete data repositories',
    () {
      for (final file
          in Directory('lib/features')
              .listSync(recursive: true)
              .whereType<File>()
              .where(
                (f) =>
                    f.path.endsWith('.dart') &&
                    (f.path.contains('/presentation/') ||
                        f.path.contains('/domain/')),
              )) {
        final imports = RegExp(
          r'''import\s+['"]([^'"]+)['"]''',
        ).allMatches(file.readAsStringSync()).map((m) => m[1]!);
        for (final path in imports) {
          expect(
            path.contains('/network/') ||
                path.contains('/data/') ||
                path.contains('package:http'),
            false,
            reason: file.path,
          );
        }
      }
    },
  );
}
