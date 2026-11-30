import 'package:flutter/foundation.dart';
import '../domain/app_failure.dart';

class ActionModel extends ChangeNotifier {
  bool busy = false;
  String? error;
  bool _disposed = false;
  Future<T?> run<T>(Future<T> Function() action) async {
    if (busy) return null;
    busy = true;
    error = null;
    notifyListeners();
    try {
      return await action();
    } on AppFailure catch (e) {
      error = e.message;
      return null;
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
