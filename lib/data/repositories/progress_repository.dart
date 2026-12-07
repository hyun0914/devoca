import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/models/progress_model.dart';

/// 로그인한 사용자의 학습 기록을 보관하는 원격 저장소 (Firestore 문서 하나).
/// 테스트와 로그인 전에는 연결되지 않으며, 그때는 로컬에만 저장한다.
abstract class RemoteProgressStore {
  Future<Map<String, dynamic>?> fetch();
  Future<void> write(Map<String, dynamic> fields);
}

class ProgressRepository {
  static const _key = 'devoca_word_progress';
  static const _dailyKey = 'devoca_daily_words';
  static const _sqlSolvedKey = 'devoca_sql_solved';
  static const _studyDaysKey = 'devoca_study_days';

  RemoteProgressStore? _remote;

  bool get isConnected => _remote != null;

  // ── 클라우드 동기화 ──────────────────────────────────────────────────────

  /// 로그인 직후 호출: 원격 기록과 로컬 기록을 합쳐 양쪽에 저장한다.
  Future<void> connect(RemoteProgressStore remote) async {
    final data = await remote.fetch() ?? const <String, dynamic>{};

    final remoteProgress = <String, WordProgress>{};
    for (final item in (data['progress'] as List?) ?? const []) {
      final p = WordProgress.fromJson(Map<String, dynamic>.from(item as Map));
      remoteProgress[p.english] = p;
    }
    final progress = mergeProgress(await loadAll(), remoteProgress);

    final sqlSolved = {
      ...await loadSolvedSqlIds(),
      ...((data['sqlSolved'] as List?) ?? const []).cast<String>(),
    };

    final studyDays = {
      ...await loadStudyDays(),
      ...((data['studyDays'] as List?) ?? const []).cast<String>(),
    };

    await _saveProgressLocal(progress);
    await _saveSqlLocal(sqlSolved);
    await _saveStudyDaysLocal(studyDays);

    _remote = remote;
    await remote.write({
      'progress': _progressToList(progress),
      'sqlSolved': sqlSolved.toList(),
      'studyDays': studyDays.toList()..sort(),
    });
  }

  /// 로그아웃: 이후 저장은 로컬에만 한다. 로컬 기록은 그대로 둔다.
  void disconnect() => _remote = null;

  void _push(Map<String, dynamic> fields) {
    final remote = _remote;
    if (remote == null) return;
    // 오프라인이면 Firestore 쓰기가 늦게 끝나므로 기다리지 않는다
    unawaited(remote.write(fields).catchError((Object e) {
      debugPrint('[devoca] 클라우드 저장 실패: $e');
    }));
  }

  static List<Map<String, dynamic>> _progressToList(
          Map<String, WordProgress> progress) =>
      progress.values.map((p) => p.toJson()).toList();

  // ── 단어 진도 ────────────────────────────────────────────────────────────

  Future<Map<String, WordProgress>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return {};
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return map.map(
      (k, v) => MapEntry(k, WordProgress.fromJson(v as Map<String, dynamic>)),
    );
  }

  Future<void> saveAll(Map<String, WordProgress> progress) async {
    await _saveProgressLocal(progress);
    _push({'progress': _progressToList(progress)});
  }

  Future<void> _saveProgressLocal(Map<String, WordProgress> progress) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(
      progress.map((k, v) => MapEntry(k, v.toJson())),
    );
    await prefs.setString(_key, encoded);
  }

  // ── 오늘의 단어 (기기별로 따로 둔다) ─────────────────────────────────────

  Future<List<String>?> loadDailyWords(String dateKey) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_dailyKey);
    if (raw == null) return null;
    final map = jsonDecode(raw) as Map<String, dynamic>;
    if (!map.containsKey(dateKey)) return null;
    return (map[dateKey] as List).cast<String>();
  }

  Future<void> saveDailyWords(String dateKey, List<String> words) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_dailyKey, jsonEncode({dateKey: words}));
  }

  // ── SQL ──────────────────────────────────────────────────────────────────

  Future<Set<String>> loadSolvedSqlIds() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_sqlSolvedKey) ?? const []).toSet();
  }

  Future<void> saveSolvedSqlIds(Set<String> ids) async {
    await _saveSqlLocal(ids);
    _push({'sqlSolved': ids.toList()});
  }

  Future<void> _saveSqlLocal(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_sqlSolvedKey, ids.toList());
  }

  // ── 연속 학습일 ──────────────────────────────────────────────────────────

  Future<Set<String>> loadStudyDays() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_studyDaysKey) ?? const []).toSet();
  }

  Future<void> saveStudyDays(Set<String> days) async {
    await _saveStudyDaysLocal(days);
    _push({'studyDays': days.toList()..sort()});
  }

  Future<void> _saveStudyDaysLocal(Set<String> days) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_studyDaysKey, days.toList()..sort());
  }
}
