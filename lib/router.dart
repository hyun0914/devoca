import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'presentation/screens/today_screen.dart';
import 'presentation/screens/word_list_screen.dart';
import 'presentation/screens/word_card_screen.dart';
import 'presentation/screens/spelling_practice_screen.dart';
import 'presentation/screens/quiz_screen.dart';
import 'presentation/screens/progress_screen.dart';
import 'presentation/screens/sql_problem_list_screen.dart';
import 'presentation/screens/sql_problem_screen.dart';
import 'presentation/theme/app_theme.dart';

final appRouter = GoRouter(
  initialLocation: '/today',
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (context, state, shell) => _AppShell(shell: shell),
      branches: [
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/today',
            builder: (context, state) => const TodayScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/words',
            builder: (context, state) => const WordListScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/quiz',
            builder: (context, state) => const QuizScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/sql',
            builder: (context, state) => const SqlProblemListScreen(),
          ),
        ]),
        StatefulShellBranch(routes: [
          GoRoute(
            path: '/progress',
            builder: (context, state) => const ProgressScreen(),
          ),
        ]),
      ],
    ),
    GoRoute(
      path: '/sql/:id',
      builder: (context, state) => SqlProblemScreen(
        key: ValueKey(state.pathParameters['id']),
        problemId: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/word/:english',
      builder: (context, state) =>
          WordCardScreen(english: state.pathParameters['english']!),
      routes: [
        GoRoute(
          path: 'spelling',
          builder: (context, state) => SpellingPracticeScreen(
            english: state.pathParameters['english']!,
            fromDaily: state.uri.queryParameters['from'] == 'daily',
          ),
        ),
      ],
    ),
  ],
);

class _AppShell extends StatelessWidget {
  final StatefulNavigationShell shell;
  const _AppShell({required this.shell});

  /// 위 StatefulShellRoute의 branches 순서와 같아야 한다
  static const _labels = ['오늘', '단어', '퀴즈', 'SQL', '현황'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: SafeArea(
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            // 넓은 화면에서도 탭 바가 끝까지 늘어나지 않게
            constraints: const BoxConstraints(maxWidth: 600),
            child: Container(
              height: 64,
              margin: const EdgeInsets.fromLTRB(16, 4, 16, 14),
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: AppColors.border),
                boxShadow: const [
                  BoxShadow(
                    color: AppColors.shadow,
                    blurRadius: 24,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  for (var i = 0; i < _labels.length; i++)
                    Expanded(
                      child: _TabPill(
                        label: _labels[i],
                        selected: i == shell.currentIndex,
                        // 이미 선택된 탭을 다시 누르면 그 탭의 첫 화면으로 돌아간다
                        onTap: () => shell.goBranch(
                          i,
                          initialLocation: i == shell.currentIndex,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// 떠 있는 하단 탭 바의 탭 하나. 선택된 탭은 강조색 알약으로 채운다.
class _TabPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Material(
          color: selected ? AppColors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(25),
          child: InkWell(
            borderRadius: BorderRadius.circular(25),
            onTap: onTap,
            child: SizedBox(
              height: 50,
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? AppColors.onAccent : AppColors.muted,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
