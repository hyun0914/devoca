part of 'auth_cubit.dart';

enum AuthStatus { unavailable, signedOut, syncing, signedIn }

class AuthState extends Equatable {
  final AuthStatus status;
  final String? email;

  /// 클라우드 기록을 합칠 때마다 1씩 늘어난다. 바뀌면 화면의 진도를 다시 읽는다.
  final int syncVersion;
  final String? error;

  const AuthState({
    required this.status,
    this.email,
    this.syncVersion = 0,
    this.error,
  });

  bool get isAvailable => status != AuthStatus.unavailable;
  bool get isSignedIn =>
      status == AuthStatus.signedIn || status == AuthStatus.syncing;

  // error는 null로 지울 수 있어야 해서 sentinel을 쓴다
  static const _keep = Object();

  AuthState copyWith({Object? error = _keep}) => AuthState(
        status: status,
        email: email,
        syncVersion: syncVersion,
        error: identical(error, _keep) ? this.error : error as String?,
      );

  @override
  List<Object?> get props => [status, email, syncVersion, error];
}
