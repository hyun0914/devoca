import 'package:devoca/data/word_data.dart';
import 'package:devoca/presentation/cubits/quiz/quiz_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

/// 현재 문제를 일부러 틀리거나 맞히고 다음 문제로 넘긴다.
void _answer(QuizCubit cubit, {required bool correct}) {
  final s = cubit.state;
  final index = correct
      ? s.correctChoiceIndex
      : List.generate(s.currentChoices.length, (i) => i)
          .firstWhere((i) => i != s.correctChoiceIndex);
  cubit.selectAnswer(index);
  cubit.nextQuestion();
}

void main() {
  final daily = kWordList.take(5).toList();

  test('틀린 단어만 모아서 다시 풀 수 있다', () {
    final cubit = QuizCubit()..startQuiz(focusWords: daily);
    _answer(cubit, correct: false);
    _answer(cubit, correct: true);
    _answer(cubit, correct: false);
    _answer(cubit, correct: true);
    _answer(cubit, correct: true);

    final wrong = cubit.state.wrongWords;
    expect(cubit.state.status, QuizStatus.complete);
    expect(wrong, hasLength(2));

    cubit.retryWrong();
    expect(cubit.state.questions.toSet(), wrong.toSet());
    expect(cubit.state.wrongWords, isEmpty);
  });

  test('틀린 것만 다시 푼 뒤에도 "다시 풀기"는 원래 범위로 돌아간다', () {
    final cubit = QuizCubit()..startQuiz(focusWords: daily);
    for (var i = 0; i < daily.length; i++) {
      _answer(cubit, correct: i != 0);
    }
    cubit.retryWrong();
    expect(cubit.state.questions, hasLength(1));

    cubit.restart();
    expect(cubit.state.questions.toSet(), daily.toSet());
  });

  test('전체 랜덤 퀴즈는 다시 풀어도 전체 범위 10문제다', () {
    final cubit = QuizCubit()..startQuiz();
    _answer(cubit, correct: false);
    for (var i = 1; i < 10; i++) {
      _answer(cubit, correct: true);
    }
    cubit.retryWrong();
    cubit.restart();
    expect(cubit.state.scopeWords, isNull);
    expect(cubit.state.questions, hasLength(10));
  });
}
