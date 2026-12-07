import 'package:flutter/foundation.dart';
import '../features/auth/presentation/login_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../features/onboarding/presentation/welcome_screen.dart';

import 'brand.dart';
import 'app_dependencies.dart';
import 'composition_root.dart';

class ReBiteApp extends StatefulWidget {
  const ReBiteApp({
    super.key,
    this.dependencies,
    this.previewHome = const bool.fromEnvironment(
      'REBITE_PREVIEW_HOME',
      defaultValue: false,
    ),
  });
  final bool previewHome;
  final AppDependencies? dependencies;
  @override
  State<ReBiteApp> createState() => _ReBiteAppState();
}

class _ReBiteAppState extends State<ReBiteApp> {
  late final dependencies = widget.dependencies ?? createDependencies();

  @override
  Widget build(BuildContext context) => AppScope(
    dependencies: dependencies,
    child: MaterialApp(
      title: 'ReBite',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        fontFamily: 'Cairo',
        colorScheme: ColorScheme.fromSeed(
          seedColor: brandGreen,
          primary: brandGreen,
        ),
        scaffoldBackgroundColor: Colors.white,
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            backgroundColor: brandGreen,
            foregroundColor: Colors.white,
            minimumSize: const Size(0, 54),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 14,
          ),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(30)),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: const BorderSide(color: brandGreen, width: 2),
          ),
        ),
      ),
      home: kIsWeb && !widget.previewHome
          ? const LoginScreen()
          : WelcomeScreen(previewHome: widget.previewHome),
    ),
  );
}
