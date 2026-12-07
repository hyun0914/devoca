import 'package:equatable/equatable.dart';

class WordProgress extends Equatable {
  final String english;
  final int timesPracticed;
  final int timesCorrect;
  /// 4일 이상 간격을 두고 정답을 맞춘 횟수.
  /// 마스터 기준: intervalCorrects >= 3
  final int intervalCorrects;
  final DateTime? lastSeen;
  final DateTime? lastCorrect;

  const WordProgress({
    required this.english,
    this.timesPracticed = 0,
    this.timesCorrect = 0,
    this.intervalCorrects = 0,
    this.lastSeen,
    this.lastCorrect,
  });

  static const int masterThreshold = 3;
  static const int intervalDays = 4;

  bool get isMastered => intervalCorrects >= masterThreshold;
  bool get isInProgress => timesCorrect > 0 && !isMastered;
  bool get isUnstarted => timesCorrect == 0;

  /// 다음 인터벌까지 남은 일수. 0이면 지금 도전 가능.
  int daysUntilNextInterval() {
    if (lastCorrect == null) return 0;
    final diff = DateTime.now().difference(lastCorrect!).inDays;
    final remaining = intervalDays - diff;
    return remaining > 0 ? remaining : 0;
  }

  bool get isIntervalReady => daysUntilNextInterval() == 0;

  Map<String, dynamic> toJson() => {
        'english': english,
        'timesPracticed': timesPracticed,
        'timesCorrect': timesCorrect,
        'intervalCorrects': intervalCorrects,
        'lastSeen': lastSeen?.toIso8601String(),
        'lastCorrect': lastCorrect?.toIso8601String(),
      };

  factory WordProgress.fromJson(Map<String, dynamic> json) => WordProgress(
        english: json['english'] as String,
        timesPracticed: (json['timesPracticed'] as num?)?.toInt() ?? 0,
        timesCorrect: (json['timesCorrect'] as num?)?.toInt() ?? 0,
        intervalCorrects: (json['intervalCorrects'] as num?)?.toInt() ?? 0,
        lastSeen: json['lastSeen'] != null
            ? DateTime.tryParse(json['lastSeen'] as String)
            : null,
        lastCorrect: json['lastCorrect'] != null
            ? DateTime.tryParse(json['lastCorrect'] as String)
            : null,
      );

  @override
  List<Object?> get props =>
      [english, timesPracticed, timesCorrect, intervalCorrects, lastSeen, lastCorrect];
}

bool isSameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

/// 두 기기(로컬·클라우드)의 단어 진도를 합친다.
/// 같은 단어는 더 많이 연습한 쪽, 같으면 더 최근에 본 쪽을 남긴다.
Map<String, WordProgress> mergeProgress(
  Map<String, WordProgress> a,
  Map<String, WordProgress> b,
) {
  final merged = Map<String, WordProgress>.from(a);
  b.forEach((english, theirs) {
    final mine = merged[english];
    merged[english] = mine == null ? theirs : _pickNewer(mine, theirs);
  });
  return merged;
}

WordProgress _pickNewer(WordProgress x, WordProgress y) {
  if (x.timesPracticed != y.timesPracticed) {
    return x.timesPracticed > y.timesPracticed ? x : y;
  }
  final xs = x.lastSeen, ys = y.lastSeen;
  if (xs == null) return y;
  if (ys == null) return x;
  return ys.isAfter(xs) ? y : x;
}

// ── 연속 학습일 ───────────────────────────────────────────────────────────────

/// 'yyyy-MM-dd' (기기 현지 날짜 기준)
String dateKey(DateTime d) =>
    '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime _previousDay(DateTime d) => DateTime(d.year, d.month, d.day - 1);

/// 현재 이어지고 있는 연속 학습일.
/// 오늘 아직 안 했어도 어제까지 했으면 끊기지 않은 것으로 본다.
int streakOf(Set<String> studyDays, DateTime now) {
  var day = DateTime(now.year, now.month, now.day);
  if (!studyDays.contains(dateKey(day))) {
    day = _previousDay(day);
    if (!studyDays.contains(dateKey(day))) return 0;
  }
  var count = 0;
  while (studyDays.contains(dateKey(day))) {
    count++;
    day = _previousDay(day);
  }
  return count;
}

/// 지금까지 가장 길었던 연속 학습일.
int longestStreakOf(Set<String> studyDays) {
  final days = studyDays
      .map(DateTime.tryParse)
      .whereType<DateTime>()
      .toList()
    ..sort();
  var best = 0;
  var run = 0;
  DateTime? prev;
  for (final d in days) {
    final continues = prev != null &&
        DateTime(prev.year, prev.month, prev.day + 1) == d;
    run = continues ? run + 1 : 1;
    if (run > best) best = run;
    prev = d;
  }
  return best;
}
