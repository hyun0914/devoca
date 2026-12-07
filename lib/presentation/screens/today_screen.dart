import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../domain/models/word_model.dart';
import '../cubits/progress/progress_cubit.dart';
import '../cubits/quiz/quiz_cubit.dart';
import '../cubits/word/word_cubit.dart';
import '../widgets/account_widgets.dart';
import '../widgets/category_chip.dart';

/// 앱을 열면 가장 먼저 보이는 화면.
/// 오늘 할 일(추천 단어 5개)을 바로 시작할 수 있게 한다.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Devoca'),
        centerTitle: false,
        actions: const [AccountButton(), SizedBox(width: 8)],
      ),
      body: BlocBuilder<ProgressCubit, ProgressState>(
        builder: (context, state) {
          if (!state.isLoaded) {
            return const Center(child: CircularProgressIndicator());
          }

          final wordCubit = context.read<WordCubit>();
          final words = state.todayWordEnglish
              .map((e) => wordCubit.findByEnglish(e))
              .whereType<WordModel>()
              .toList();

          return LayoutBuilder(builder: (context, constraints) {
            final hp = constraints.maxWidth > 600 ? 40.0 : 16.0;
            return ListView(
              padding: EdgeInsets.fromLTRB(hp, 8, hp, 24),
              children: [
                _Greeting(),
                const SizedBox(height: 16),
                _StreakCard(state: state),
                const SizedBox(height: 16),
                const SyncBanner(),
                if (words.isNotEmpty) _DailyCard(words: words, state: state),
                const SizedBox(height: 16),
                _ReviewSummary(state: state),
              ],
            );
          });
        },
      ),
    );
  }
}

// ── 인사말 ────────────────────────────────────────────────────────────────────

class _Greeting extends StatelessWidget {
  static const _weekdays = ['월', '화', '수', '목', '금', '토', '일'];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${now.month}월 ${now.day}일 ${_weekdays[now.weekday - 1]}요일',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '오늘도 단어 다섯 개만 써볼까요?',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

// ── 연속 학습일 ───────────────────────────────────────────────────────────────

class _StreakCard extends StatelessWidget {
  final ProgressState state;

  const _StreakCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final streak = state.currentStreak;
    final best = state.longestStreak;
    final today = state.studiedToday;

    final String message;
    if (today) {
      message = streak >= best
          ? '오늘도 완료! 지금이 최고 기록이에요'
          : '오늘도 완료! 최고 기록은 $best일이에요';
    } else if (streak > 0) {
      message = '오늘 철자 하나만 맞히면 ${streak + 1}일로 이어져요';
    } else {
      message = '철자 하나를 맞히면 연속 학습이 시작돼요';
    }

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // 오늘 아직 안 했으면 불꽃을 흐리게
            Opacity(
              opacity: today ? 1 : 0.35,
              child: const Text('🔥', style: TextStyle(fontSize: 30)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$streak일 연속 학습',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── 오늘의 학습 카드 ──────────────────────────────────────────────────────────

class _DailyCard extends StatelessWidget {
  final List<WordModel> words;
  final ProgressState state;

  const _DailyCard({required this.words, required this.state});

  @override
  Widget build(BuildContext context) {
    final done = state.todayDoneCount;
    final total = words.length;
    final allDone = done == total;
    final next = words.where((w) => !state.isCorrectToday(w.english));

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3B4FBF), Color(0xFF5C6EE0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4355B9).withValues(alpha: 0.25),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Text('☀️', style: TextStyle(fontSize: 16)),
              const SizedBox(width: 6),
              const Text(
                '오늘의 학습',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const Spacer(),
              Text(
                allDone ? '완료 🎉' : '$done/$total',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: total > 0 ? done / total : 0,
              minHeight: 6,
              backgroundColor: Colors.white.withValues(alpha: 0.2),
              valueColor: AlwaysStoppedAnimation<Color>(
                allDone ? Colors.greenAccent : Colors.white,
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...words.map((w) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: _DailyWordTile(
                  word: w,
                  seen: state.isCorrectToday(w.english),
                ),
              )),
          const SizedBox(height: 6),
          FilledButton.icon(
            onPressed: () {
              if (next.isNotEmpty) {
                context.push(
                    '/word/${next.first.english}/spelling?from=daily');
              } else {
                context.read<QuizCubit>().startQuiz(focusWords: words);
                context.go('/quiz');
              }
            },
            icon: Icon(
              next.isNotEmpty ? Icons.edit_rounded : Icons.play_arrow_rounded,
              size: 18,
            ),
            label: Text(next.isNotEmpty ? '다음 단어 철자 쓰기' : '오늘의 퀴즈 풀기'),
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: const Color(0xFF3B4FBF),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyWordTile extends StatelessWidget {
  final WordModel word;
  final bool seen;

  const _DailyWordTile({required this.word, required this.seen});

  @override
  Widget build(BuildContext context) {
    // 카드를 먼저 보면 철자를 옮겨 쓰게 되므로, 아직 못 맞춘 단어는 바로 철자 연습으로 보낸다
    return Material(
      color: Colors.white.withValues(alpha: seen ? 0.22 : 0.10),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.push(seen
            ? '/word/${word.english}'
            : '/word/${word.english}/spelling?from=daily'),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                seen
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                color: seen
                    ? Colors.greenAccent
                    : Colors.white.withValues(alpha: 0.6),
                size: 18,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      // 영단어는 오늘 철자를 맞춘 뒤에만 보여준다
                      seen ? word.english : word.koreanPronunciation,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      seen ? word.koreanPronunciation : '철자 쓰기',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 12,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              CategoryChip(category: word.category, small: true),
            ],
          ),
        ),
      ),
    );
  }
}

// ── 복습 요약 ─────────────────────────────────────────────────────────────────

class _ReviewSummary extends StatelessWidget {
  final ProgressState state;

  const _ReviewSummary({required this.state});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => context.go('/progress'),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Row(
            children: [
              _Stat(label: '복습 가능', value: state.intervalReadyCount),
              _Stat(label: '학습 중', value: state.inProgressCount),
              _Stat(label: '마스터', value: state.masteredCount),
            ],
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final int value;

  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            '$value',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
