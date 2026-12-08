import 'package:flutter/foundation.dart';
import 'package:pbp_django_auth/pbp_django_auth.dart';

/// Sesi Django bersama yang dapat memberi tahu halaman ketika akun berubah.
class SessionRequest extends CookieRequest with ChangeNotifier {
  void sessionChanged() => notifyListeners();
}
