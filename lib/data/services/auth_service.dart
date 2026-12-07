import 'package:firebase_auth/firebase_auth.dart';

/// 화면과 Cubit이 firebase_auth 타입에 직접 묶이지 않도록 필요한 정보만 꺼낸다.
class AuthUser {
  final String uid;
  final String? email;
  final String? displayName;

  const AuthUser({required this.uid, this.email, this.displayName});
}

class AuthService {
  final FirebaseAuth _auth;

  AuthService([FirebaseAuth? auth]) : _auth = auth ?? FirebaseAuth.instance;

  Stream<AuthUser?> get userChanges => _auth.authStateChanges().map(_toUser);

  static AuthUser? _toUser(User? user) => user == null
      ? null
      : AuthUser(
          uid: user.uid,
          email: user.email,
          displayName: user.displayName,
        );

  /// Google 계정 팝업 로그인 (Web 전용 앱이라 signInWithPopup 사용).
  /// 사용자가 팝업을 닫으면 false를 돌려준다.
  Future<bool> signInWithGoogle() async {
    final provider = GoogleAuthProvider()
      ..setCustomParameters({'prompt': 'select_account'});
    try {
      await _auth.signInWithPopup(provider);
      return true;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'popup-closed-by-user' ||
          e.code == 'cancelled-popup-request') {
        return false;
      }
      rethrow;
    }
  }

  Future<void> signOut() => _auth.signOut();
}
