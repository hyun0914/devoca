import 'package:devoca/data/repositories/progress_repository.dart';
import 'package:devoca/domain/models/progress_model.dart';
import 'package:devoca/presentation/cubits/progress/progress_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('WordProgress 상태 구분', () {
    test('한 번도 맞히지 않았으면 미학습', () {
      const p = WordProgress(english: 'commit', timesPracticed: 2);
      expect(p.isUnstarted, isTrue);
      expect(p.isInProgress, isFalse);
      expect(p.isMastered, isFalse);
    });

    test('1번 이상 맞혔고 인터벌 3회 미만이면 학습 중', () {
      const p = WordProgress(
          english: 'commit', timesCorrect: 5, intervalCorrects: 2);
      expect(p.isUnstarted, isFalse);
      expect(p.isInProgress, isTrue);
      expect(p.isMastered, isFalse);
    });

    test('인터벌 정답 3회면 마스터', () {
      const p = WordProgress(
          english: 'commit', timesCorrect: 3, intervalCorrects: 3);
      expect(p.isMastered, isTrue);
      expect(p.isInProgress, isFalse);
    });
  });

  group('다음 인터벌까지 남은 일수', () {
    test('정답 기록이 없으면 바로 도전 가능', () {
      const p = WordProgress(english: 'commit');
      expect(p.daysUntilNextInterval(), 0);
      expect(p.isIntervalReady, isTrue);
    });

    test('오늘 맞혔으면 4일 남는다', () {
      final p = WordProgress(
        english: 'commit',
        timesCorrect: 1,
        intervalCorrects: 1,
        lastCorrect: DateTime.now(),
      );
      expect(p.daysUntilNextInterval(), WordProgress.intervalDays);
      expect(p.isIntervalReady, isFalse);
    });

    test('4일 이상 지났으면 도전 가능', () {
      final p = WordProgress(
        english: 'commit',
        timesCorrect: 1,
        intervalCorrects: 1,
        lastCorrect: DateTime.now().subtract(const Duration(days: 10)),
      );
      expect(p.daysUntilNextInterval(), 0);
      expect(p.isIntervalReady, isTrue);
    });
  });

  group('JSON 저장 형식', () {
    test('toJson → fromJson 왕복 시 값이 같다', () {
      final p = WordProgress(
        english: 'commit',
        timesPracticed: 4,
        timesCorrect: 3,
        intervalCorrects: 2,
        lastSeen: DateTime(2026, 12, 1, 9, 30),
        lastCorrect: DateTime(2026, 11, 27, 21, 5),
      );
      expect(WordProgress.fromJson(p.toJson()), p);
    });

    test('빠진 필드는 기본값, 잘못된 날짜는 null로 읽는다', () {
      final p = WordProgress.fromJson({
        'english': 'commit',
        'lastSeen': 'not-a-date',
      });
      expect(p.timesPracticed, 0);
      expect(p.timesCorrect, 0);
      expect(p.intervalCorrects, 0);
      expect(p.lastSeen, isNull);
      expect(p.lastCorrect, isNull);
    });
  });

  test('마지막 정답이 4일 이상 지났으면 정답 시 인터벌 횟수가 오른다', () async {
    final longAgo =
        DateTime.now().subtract(const Duration(days: 10)).toIso8601String();
    SharedPreferences.setMockInitialValues({
      'devoca_word_progress':
          '{"commit":{"english":"commit","timesPracticed":1,"timesCorrect":1,'
              '"intervalCorrects":1,"lastCorrect":"$longAgo"}}',
    });
    final cubit = ProgressCubit(ProgressRepository());
    await Future<void>.delayed(Duration.zero);

    await cubit.recordPractice('commit', correct: true);
    final p = cubit.state.progressFor('commit');
    expect(p.intervalCorrects, 2);
    expect(p.timesCorrect, 2);
    expect(p.isInProgress, isTrue);
  });
}
