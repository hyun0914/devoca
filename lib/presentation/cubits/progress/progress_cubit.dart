import 'dart:math';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../data/word_data.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../../domain/models/progress_model.dart';

part 'progress_state.dart';

class ProgressCubit extends Cubit<ProgressState> {
  final ProgressRepository _repo;

  ProgressCubit(this._repo) : super(ProgressState.initial()) {
    _load();
  }

  static const _dailyCount = 5;

  String get _todayKey {
    final n = DateTime.now();
    return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
  }

  /// 로그인 후 클라우드 기록을 합친 뒤 다시 읽는다.
  Future<void> reload() => _load();

  Future<void> _load() async {
    // 단어 목록에서 빠진 단어의 기록은 통계에 섞이지 않도록 버린다
    final known = {for (final w in kWordList) w.english};
    final progress = (await _repo.loadAll())
      ..removeWhere((english, _) => !known.contains(english));
    final today = _todayKey;
    var todayWords = await _repo.loadDailyWords(today);
    if (todayWords == null || !todayWords.every(known.contains)) {
      todayWords = _computeTodayWords(progress);
      await _repo.saveDailyWords(today, todayWords);
    }
    final studyDays = await _repo.loadStudyDays();
    if (isClosed) return;
    emit(state.copyWith(
      progress: progress,
      isLoaded: true,
      todayWordEnglish: todayWords,
      // 불러오는 사이에 기록된 오늘 날짜가 사라지지 않게 합친다
      studyDays: {...studyDays, ...state.studyDays},
    ));
  }

  // 우선순위: 미학습 → 학습중(lastCorrect 오래된 순) → 마스터(랜덤)
  List<String> _computeTodayWords(Map<String, WordProgress> progress) {
    final seed = int.parse(_todayKey.replaceAll('-', ''));
    final rng = Random(seed);

    final unstarted = <MapEntry<String, DateTime?>>[];
    final inProgressReady = <MapEntry<String, DateTime>>[];   // 인터벌 도전 가능
    final inProgressWaiting = <MapEntry<String, DateTime>>[]; // 아직 대기 중
    final mastered = <String>[];

    for (final word in kWordList) {
      final p = progress[word.english];
      if (p == null || p.isUnstarted) {
        unstarted.add(MapEntry(word.english, p?.lastSeen));
      } else if (p.isInProgress) {
        if (p.isIntervalReady) {
          inProgressReady.add(MapEntry(word.english, p.lastCorrect!));
        } else {
          inProgressWaiting.add(MapEntry(word.english, p.lastCorrect!));
        }
      } else {
        mastered.add(word.english);
      }
    }

    unstarted.sort((a, b) {
      // 3글자 이하(len, DNS 등)는 다른 미학습 단어를 다 본 뒤에 추천
      final shortCompare =
          (_isShort(a.key) ? 1 : 0).compareTo(_isShort(b.key) ? 1 : 0);
      if (shortCompare != 0) return shortCompare;
      if (a.value == null && b.value == null) return 0;
      if (a.value == null) return -1;
      if (b.value == null) return 1;
      return a.value!.compareTo(b.value!);
    });
    // 인터벌 가능한 것: lastCorrect 오래된 순
    inProgressReady.sort((a, b) => a.value.compareTo(b.value));
    // 대기 중인 것: lastCorrect 최신 순 (가장 최근 배운 것 복습)
    inProgressWaiting.sort((a, b) => b.value.compareTo(a.value));
    final inProgress = [...inProgressReady, ...inProgressWaiting];
    mastered.shuffle(rng);

    return [
      ...unstarted.map((e) => e.key),
      ...inProgress.map((e) => e.key),
      ...mastered,
    ].take(_dailyCount).toList();
  }

  static bool _isShort(String english) => english.length <= 3;

  Future<void> recordPractice(String english, {required bool correct}) async {
    final current = state.progressFor(english);
    final now = DateTime.now();

    int newIntervalCorrects = current.intervalCorrects;
    if (correct) {
      // 마지막 정답으로부터 4일 이상 지났거나 처음 정답이면 인터벌 카운트 증가
      final daysSinceLast = current.lastCorrect == null
          ? WordProgress.intervalDays // 처음이면 무조건 카운트
          : now.difference(current.lastCorrect!).inDays;
      if (daysSinceLast >= WordProgress.intervalDays) {
        newIntervalCorrects += 1;
      }
    } else if (newIntervalCorrects > 0) {
      // 틀리면 한 단계 후퇴 — 마스터한 단어도 다시 학습 중으로 돌아간다
      newIntervalCorrects -= 1;
    }

    final updated = WordProgress(
      english: english,
      timesPracticed: current.timesPracticed + 1,
      timesCorrect: current.timesCorrect + (correct ? 1 : 0),
      intervalCorrects: newIntervalCorrects,
      lastSeen: now,
      lastCorrect: correct ? now : current.lastCorrect,
    );

    final newMap = Map<String, WordProgress>.from(state.progress)
      ..[english] = updated;
    emit(state.copyWith(progress: newMap));
    await _repo.saveAll(newMap);
    if (correct) await markStudiedToday();
  }

  /// 오늘을 학습한 날로 기록한다 (연속 학습일 계산용).
  Future<void> markStudiedToday() async {
    final today = dateKey(DateTime.now());
    if (state.studyDays.contains(today)) return;
    // 아직 불러오기 전에 호출돼도 저장된 날짜를 덮어쓰지 않도록 저장소 값과 합친다
    final days = {...await _repo.loadStudyDays(), ...state.studyDays, today};
    if (isClosed) return;
    emit(state.copyWith(studyDays: days));
    await _repo.saveStudyDays(days);
  }
}
