part of 'quiz_cubit.dart';

enum QuizStatus { initial, inProgress, answered, complete }

class QuizState extends Equatable {
  final QuizStatus status;
  final List<WordModel> questions;
  final List<List<WordModel>> allChoices;
  final int currentIndex;
  final int? selectedChoiceIndex;
  final int score;
  /// "다시 풀기"에 쓸 원래 출제 범위. null이면 전체 단어에서 랜덤 출제.
  /// 틀린 것만 다시 풀 때도 바뀌지 않는다 — 이번 세션 문제는 [questions]를 본다.
  final List<WordModel>? scopeWords;
  /// 이번 세션에서 틀린 단어 (출제 순서대로)
  final List<WordModel> wrongWords;

  const QuizState({
    required this.status,
    required this.questions,
    required this.allChoices,
    required this.currentIndex,
    required this.selectedChoiceIndex,
    required this.score,
    this.scopeWords,
    this.wrongWords = const [],
  });

  factory QuizState.initial() => const QuizState(
        status: QuizStatus.initial,
        questions: [],
        allChoices: [],
        currentIndex: 0,
        selectedChoiceIndex: null,
        score: 0,
      );

  WordModel? get currentWord =>
      currentIndex < questions.length ? questions[currentIndex] : null;

  List<WordModel> get currentChoices =>
      currentIndex < allChoices.length ? allChoices[currentIndex] : [];

  bool get isAnswered => selectedChoiceIndex != null;

  bool get isCorrect =>
      selectedChoiceIndex != null &&
      currentChoices[selectedChoiceIndex!] == currentWord;

  int get correctChoiceIndex =>
      currentWord != null ? currentChoices.indexOf(currentWord!) : -1;

  int get totalQuestions => questions.length;

  QuizState copyWith({
    QuizStatus? status,
    List<WordModel>? questions,
    List<List<WordModel>>? allChoices,
    int? currentIndex,
    Object? selectedChoiceIndex = _quizSentinel,
    int? score,
    List<WordModel>? wrongWords,
  }) {
    return QuizState(
      status: status ?? this.status,
      questions: questions ?? this.questions,
      allChoices: allChoices ?? this.allChoices,
      currentIndex: currentIndex ?? this.currentIndex,
      selectedChoiceIndex: selectedChoiceIndex == _quizSentinel
          ? this.selectedChoiceIndex
          : selectedChoiceIndex as int?,
      score: score ?? this.score,
      // 세션 중에는 출제 범위를 바꾸지 않는다
      scopeWords: scopeWords,
      wrongWords: wrongWords ?? this.wrongWords,
    );
  }

  @override
  List<Object?> get props => [
        status,
        questions,
        allChoices,
        currentIndex,
        selectedChoiceIndex,
        score,
        scopeWords,
        wrongWords,
      ];
}

const Object _quizSentinel = Object();
