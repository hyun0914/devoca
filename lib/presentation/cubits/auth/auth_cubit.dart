import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../../data/services/auth_service.dart';

part 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  final AuthService? _auth;
  final ProgressRepository _repo;
  final RemoteProgressStore Function(String uid) _storeFor;
  StreamSubscription<AuthUser?>? _sub;

  /// [auth]가 없으면(테스트 등) 로그인 기능을 숨기고 로컬 저장만 한다.
  AuthCubit({
    required AuthService? auth,
    required ProgressRepository repo,
    required RemoteProgressStore Function(String uid) storeFor,
  })  : _auth = auth,
        _repo = repo,
        _storeFor = storeFor,
        super(auth == null
            ? const AuthState(status: AuthStatus.unavailable)
            : const AuthState(status: AuthStatus.signedOut)) {
    _sub = auth?.userChanges.listen(_onUser);
  }

  Future<void> _onUser(AuthUser? user) async {
    if (user == null) {
      _repo.disconnect();
      emit(AuthState(
        status: AuthStatus.signedOut,
        syncVersion: state.syncVersion,
      ));
      return;
    }

    emit(AuthState(
      status: AuthStatus.syncing,
      email: user.email,
      syncVersion: state.syncVersion,
    ));
    try {
      await _repo.connect(_storeFor(user.uid));
      if (isClosed) return;
      emit(AuthState(
        status: AuthStatus.signedIn,
        email: user.email,
        syncVersion: state.syncVersion + 1,
      ));
    } catch (e) {
      if (isClosed) return;
      emit(AuthState(
        status: AuthStatus.signedIn,
        email: user.email,
        syncVersion: state.syncVersion,
        error: '기록 동기화에 실패했어요. 잠시 후 다시 로그인해 주세요.',
      ));
    }
  }

  Future<void> signIn() async {
    final auth = _auth;
    if (auth == null) return;
    try {
      await auth.signInWithGoogle();
    } catch (e) {
      emit(state.copyWith(error: '로그인에 실패했어요. ($e)'));
    }
  }

  Future<void> signOut() async {
    await _auth?.signOut();
  }

  void clearError() => emit(state.copyWith(error: null));

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
