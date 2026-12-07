import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../cubits/auth/auth_cubit.dart';

/// AppBar 오른쪽 계정 버튼. 로그인 기능이 없으면(테스트 등) 보이지 않는다.
class AccountButton extends StatelessWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthCubit, AuthState>(
      listenWhen: (a, b) => b.error != null && a.error != b.error,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(state.error!)));
        context.read<AuthCubit>().clearError();
      },
      builder: (context, state) {
        switch (state.status) {
          case AuthStatus.unavailable:
            return const SizedBox.shrink();
          case AuthStatus.signedOut:
            return IconButton(
              icon: const Icon(Icons.account_circle_outlined),
              tooltip: 'Google로 로그인',
              onPressed: () => context.read<AuthCubit>().signIn(),
            );
          case AuthStatus.syncing:
            return const Padding(
              padding: EdgeInsets.all(14),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          case AuthStatus.signedIn:
            return PopupMenuButton<String>(
              icon: const Icon(Icons.cloud_done_outlined),
              tooltip: '계정',
              onSelected: (v) {
                if (v == 'logout') context.read<AuthCubit>().signOut();
              },
              itemBuilder: (_) => [
                PopupMenuItem<String>(
                  enabled: false,
                  child: Text(
                    '${state.email ?? '로그인됨'}\n기록이 클라우드에 저장되고 있어요',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem<String>(
                  value: 'logout',
                  child: Text('로그아웃'),
                ),
              ],
            );
        }
      },
    );
  }
}

/// 로그인하지 않은 사용자에게 동기화를 권하는 배너.
class SyncBanner extends StatelessWidget {
  const SyncBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AuthCubit, AuthState>(
      buildWhen: (a, b) => a.status != b.status,
      builder: (context, state) {
        if (state.status != AuthStatus.signedOut) {
          return const SizedBox.shrink();
        }
        final theme = Theme.of(context);
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Card(
            margin: EdgeInsets.zero,
            color: theme.colorScheme.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
              child: Row(
                children: [
                  Icon(Icons.cloud_upload_outlined,
                      color: theme.colorScheme.onSecondaryContainer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '로그인하면 학습 기록이 클라우드에 저장돼서\n다른 기기에서도 이어서 할 수 있어요',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.read<AuthCubit>().signIn(),
                    child: const Text('로그인'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
