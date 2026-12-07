import 'package:devoca/data/repositories/progress_repository.dart';
import 'package:devoca/domain/models/progress_model.dart';
import 'package:devoca/presentation/cubits/progress/progress_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final now = DateTime(2026, 3, 2, 21, 0); // 3월 1일 다음 날 (월말 경계 확인)
  String daysAgo(int n) => dateKey(DateTime(now.year, now.month, now.day - n));

  group('streakOf', () {
    test('아무것도 안 했으면 0', () {
      expect(streakOf({}, now), 0);
    });

    test('오늘까지 이어진 날을 센다', () {
      expect(streakOf({daysAgo(0), daysAgo(1), daysAgo(2)}, now), 3);
    });

    test('오늘 아직 안 했어도 어제까지 했으면 끊기지 않는다', () {
      expect(streakOf({daysAgo(1), daysAgo(2)}, now), 2);
    });

    test('어제와 오늘 모두 안 했으면 끊긴다', () {
      expect(streakOf({daysAgo(2), daysAgo(3)}, now), 0);
    });

    test('달이 바뀌어도 이어서 센다', () {
      // 3/2, 3/1, 2/28
      expect(streakOf({daysAgo(0), daysAgo(1), daysAgo(2)}, now), 3);
      expect(daysAgo(2), '2026-02-28');
    });
  });

  test('longestStreakOf는 가장 길었던 구간을 센다', () {
    expect(longestStreakOf({}), 0);
    expect(
      longestStreakOf({
        '2026-01-01', '2026-01-02', //
        '2026-01-05', '2026-01-06', '2026-01-07',
        '2026-01-10',
      }),
      3,
    );
  });

  group('ProgressCubit', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('철자를 맞히면 오늘이 학습한 날로 저장된다', () async {
      final cubit = ProgressCubit(ProgressRepository());
      await cubit.stream.firstWhere((s) => s.isLoaded);
      expect(cubit.state.studiedToday, isFalse);

      await cubit.recordPractice('commit', correct: true);
      expect(cubit.state.studiedToday, isTrue);
      expect(cubit.state.currentStreak, 1);
      expect(await ProgressRepository().loadStudyDays(),
          {dateKey(DateTime.now())});
    });

    test('틀리면 학습한 날로 치지 않는다', () async {
      final cubit = ProgressCubit(ProgressRepository());
      await cubit.stream.firstWhere((s) => s.isLoaded);

      await cubit.recordPractice('commit', correct: false);
      expect(cubit.state.studiedToday, isFalse);
    });

    test('불러오기 전에 기록해도 저장된 날짜를 지우지 않는다', () async {
      SharedPreferences.setMockInitialValues({
        'devoca_study_days': ['2026-01-01'],
      });
      final cubit = ProgressCubit(ProgressRepository());
      await cubit.markStudiedToday();
      expect(await ProgressRepository().loadStudyDays(),
          containsAll(['2026-01-01', dateKey(DateTime.now())]));
    });
  });
}
