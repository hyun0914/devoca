import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../domain/models/progress_model.dart';
import '../../domain/models/word_model.dart';
import '../cubits/progress/progress_cubit.dart';
import '../cubits/quiz/quiz_cubit.dart';
import '../cubits/word/word_cubit.dart';
import '../theme/app_theme.dart';
import '../widgets/account_widgets.dart';

/// 앱을 열면 가장 먼저 보이는 화면.
/// 오늘 할 일(추천 단어 5개)을 바로 시작할 수 있게 한다.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text.rich(
          TextSpan(
            style: mono(fontSize: 15, color: AppColors.muted),
            children: [
              const TextSpan(text: '~/'),
              TextSpan(
                text: 'devoca',
                style: mono(fontWeight: FontWeight.w700, color: AppColors.text),
              ),
              TextSpan(text: r' $ ', style: mono(color: AppColors.accent)),
              const TextSpan(text: 'today'),
            ],
          ),
        ),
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
            final hp = constraints.maxWidth > 600 ? 40.0 : 20.0;
            return ListView(
              padding: EdgeInsets.fromLTRB(hp, 4, hp, 24),
              children: [
                const _Greeting(),
                const SizedBox(height: 14),
                _StreakCard(state: state),
                const SizedBox(height: 14),
                const SyncBanner(),
                if (words.isNotEmpty) ...[
                  _DailyCard(words: words, state: state),
                  const SizedBox(height: 14),
                ],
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
  const _Greeting();

  static const _weekdays = ['MON', 'TUE', 'WED', 'THU', 'FRI', 'SAT', 'SUN'];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '// ${dateKey(now)} ${_weekdays[now.weekday - 1]}',
          style: mono(fontSize: 12, color: AppColors.muted),
        ),
        const SizedBox(height: 4),
        const Text(
          '오늘도 단어 다섯 개만 써볼까요?',
          style: TextStyle(
            fontSize: 22,
            height: 1.35,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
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
    final streak = state.currentStreak;
    final best = state.longestStreak;
    final today = state.studiedToday;

    final String message;
    if (today) {
      message =
          streak >= best ? '오늘도 완료! 지금이 최고 기록이에요' : '오늘도 완료! 최고 기록은 $best일이에요';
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
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('streak',
                      style: mono(fontSize: 12, color: AppColors.muted)),
                  Text.rich(
                    TextSpan(children: [
                      TextSpan(
                        text: '$streak',
                        // 오늘 아직 안 했으면 숫자를 흐리게
                        style: mono(
                          fontSize: 28,
                          fontWeight: FontWeight.w700,
                          color: today ? AppColors.accent : AppColors.muted,
                        ),
                      ),
                      TextSpan(
                        text: ' days',
                        style: mono(fontSize: 15, color: AppColors.text),
                      ),
                    ]),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    message,
                    style:
                        const TextStyle(fontSize: 12, color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            _StudyGrid(studyDays: state.studyDays),
          ],
        ),
      ),
    );
  }
}

/// 최근 4주 학습한 날을 칸으로 보여준다 (왼쪽 위가 가장 오래된 날, 오른쪽 아래가 오늘).
class _StudyGrid extends StatelessWidget {
  final Set<String> studyDays;

  const _StudyGrid({required this.studyDays});

  static const _weeks = 4;
  static const _cell = 14.0;
  static const _gap = 4.0;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    return Semantics(
      label: '최근 $_weeks주 학습 기록',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var w = 0; w < _weeks; w++)
            Padding(
              padding: EdgeInsets.only(bottom: w == _weeks - 1 ? 0 : _gap),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var d = 0; d < 7; d++)
                    Padding(
                      padding: EdgeInsets.only(left: d == 0 ? 0 : _gap),
                      child: _dayCell(
                        // 0 = 오늘, 27 = 4주 전. day가 0 이하여도 DateTime이 이전 달로 넘겨준다
                        today.subtractDays(_daysAgo(w, d)),
                        isToday: _daysAgo(w, d) == 0,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// w번째 줄(위에서부터), d번째 칸(왼쪽부터)이 오늘로부터 며칠 전인지.
  /// 줄은 요일이 아니라 오늘로 끝나는 7일 묶음이다.
  static int _daysAgo(int w, int d) => (_weeks - 1 - w) * 7 + (6 - d);

  Widget _dayCell(DateTime day, {required bool isToday}) {
    final studied = studyDays.contains(dateKey(day));
    return Container(
      width: _cell,
      height: _cell,
      decoration: BoxDecoration(
        color: studied
            ? AppColors.accent
            : AppColors.faint.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(3),
        border: isToday && !studied
            ? Border.all(color: AppColors.accent.withValues(alpha: 0.6))
            : null,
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
    final nextWord = next.isEmpty ? null : next.first;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Row(
              children: [
                const Text(
                  '오늘의 학습',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'today.md',
                    overflow: TextOverflow.ellipsis,
                    style: mono(fontSize: 12, color: AppColors.faint),
                  ),
                ),
                Text.rich(
                  TextSpan(
                    style: mono(fontSize: 12, color: AppColors.muted),
                    children: [
                      TextSpan(
                        text: '$done',
                        style: mono(
                            fontWeight: FontWeight.w700,
                            color: AppColors.accent),
                      ),
                      TextSpan(
                          text: allDone ? '/$total all done' : '/$total done'),
                    ],
                  ),
                ),
              ],
            ),
          ),
          LinearProgressIndicator(
            value: total > 0 ? done / total : 0,
            minHeight: 2,
          ),
          const SizedBox(height: 6),
          for (var i = 0; i < words.length; i++)
            _DailyWordTile(
              index: i + 1,
              word: words[i],
              spelledToday: state.isCorrectToday(words[i].english),
              isNext: words[i] == nextWord,
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: FilledButton(
              onPressed: () {
                if (nextWord != null) {
                  context.push('/word/${nextWord.english}/spelling?from=daily');
                } else {
                  context.read<QuizCubit>().startQuiz(focusWords: words);
                  context.go('/quiz');
                }
              },
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              child: Row(
                children: [
                  // 아직 못 맞힌 단어의 철자는 버튼에서도 보여주지 않는다
                  Flexible(
                    flex: 3,
                    child: Text(
                      nextWord != null ? r'$ spell next' : r'$ quiz today',
                      overflow: TextOverflow.ellipsis,
                      style: mono(fontSize: 15, fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Text(
                      nextWord != null ? '다음 단어 철자 쓰기' : '오늘의 퀴즈 풀기',
                      textAlign: TextAlign.right,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DailyWordTile extends StatelessWidget {
  final int index;
  final WordModel word;

  /// 오늘 철자를 맞혔는지
  final bool spelledToday;
  final bool isNext;

  const _DailyWordTile({
    required this.index,
    required this.word,
    required this.spelledToday,
    required this.isNext,
  });

  @override
  Widget build(BuildContext context) {
    // 카드를 먼저 보면 철자를 옮겨 쓰게 되므로, 아직 못 맞춘 단어는 바로 철자 연습으로 보낸다
    return Material(
      color: isNext ? AppColors.surfaceHigh : Colors.transparent,
      child: InkWell(
        onTap: () => context.push(spelledToday
            ? '/word/${word.english}'
            : '/word/${word.english}/spelling?from=daily'),
        child: SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                SizedBox(
                  width: 14,
                  child: Text(
                    '$index',
                    textAlign: TextAlign.right,
                    style: mono(fontSize: 12, color: AppColors.faint),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  spelledToday ? '[x]' : '[ ]',
                  style: mono(
                    fontSize: 14,
                    color: spelledToday ? AppColors.accent : AppColors.faint,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  // 영단어는 오늘 철자를 맞춘 뒤에만 보여준다
                  child: Text(
                    spelledToday ? word.english : word.koreanPronunciation,
                    overflow: TextOverflow.ellipsis,
                    style: spelledToday
                        ? mono(fontSize: 15, color: AppColors.muted)
                        : const TextStyle(fontSize: 15, color: AppColors.text),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    spelledToday ? word.koreanPronunciation : '철자 쓰기',
                    overflow: TextOverflow.ellipsis,
                    style:
                        const TextStyle(fontSize: 13, color: AppColors.muted),
                  ),
                ),
              ],
            ),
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
    return Row(
      children: [
        _Stat(label: '복습 가능', value: state.intervalReadyCount),
        const SizedBox(width: 8),
        _Stat(label: '학습 중', value: state.inProgressCount),
        const SizedBox(width: 8),
        _Stat(
          label: '마스터',
          value: state.masteredCount,
          color: AppColors.mastered,
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final int value;
  final Color color;

  const _Stat({
    required this.label,
    required this.value,
    this.color = AppColors.text,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(10);
    return Expanded(
      child: Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: () => context.go('/progress'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$value',
                  style: mono(
                      fontSize: 20, fontWeight: FontWeight.w700, color: color),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

extension on DateTime {
  DateTime subtractDays(int n) => DateTime(year, month, day - n);
}
