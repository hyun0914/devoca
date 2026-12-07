import 'package:devoca/data/repositories/progress_repository.dart';
import 'package:devoca/domain/models/progress_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeStore implements RemoteProgressStore {
  Map<String, dynamic>? data;
  final writes = <Map<String, dynamic>>[];

  _FakeStore([this.data]);

  @override
  Future<Map<String, dynamic>?> fetch() async => data;

  @override
  Future<void> write(Map<String, dynamic> fields) async {
    writes.add(fields);
    data = {...?data, ...fields};
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('mergeProgress', () {
    test('같은 단어는 더 많이 연습한 쪽을 남긴다', () {
      final a = {'commit': const WordProgress(english: 'commit', timesPracticed: 3)};
      final b = {'commit': const WordProgress(english: 'commit', timesPracticed: 5)};
      expect(mergeProgress(a, b)['commit']!.timesPracticed, 5);
      expect(mergeProgress(b, a)['commit']!.timesPracticed, 5);
    });

    test('연습 횟수가 같으면 더 최근에 본 쪽을 남긴다', () {
      final old = WordProgress(
          english: 'merge', timesPracticed: 2, lastSeen: DateTime(2026, 1, 1));
      final recent = WordProgress(
          english: 'merge',
          timesPracticed: 2,
          intervalCorrects: 1,
          lastSeen: DateTime(2026, 2, 1));
      expect(mergeProgress({'merge': old}, {'merge': recent})['merge'], recent);
      expect(mergeProgress({'merge': recent}, {'merge': old})['merge'], recent);
    });

    test('한쪽에만 있는 단어는 그대로 합친다', () {
      final merged = mergeProgress(
        {'commit': const WordProgress(english: 'commit', timesPracticed: 1)},
        {'rebase': const WordProgress(english: 'rebase', timesPracticed: 1)},
      );
      expect(merged.keys, containsAll(['commit', 'rebase']));
    });
  });

  group('ProgressRepository.connect', () {
    test('로컬과 클라우드 기록을 합쳐 양쪽에 저장한다', () async {
      final repo = ProgressRepository();
      await repo.saveAll(
          {'commit': const WordProgress(english: 'commit', timesPracticed: 1)});
      await repo.saveSolvedSqlIds({'where-age'});

      final store = _FakeStore({
        'progress': [
          const WordProgress(english: 'rebase', timesPracticed: 2).toJson(),
        ],
        'sqlSolved': ['select-all'],
      });
      await repo.connect(store);

      final local = await repo.loadAll();
      expect(local.keys, containsAll(['commit', 'rebase']));
      expect(await repo.loadSolvedSqlIds(), {'where-age', 'select-all'});

      final remoteWords = (store.data!['progress'] as List)
          .map((e) => (e as Map)['english'])
          .toSet();
      expect(remoteWords, {'commit', 'rebase'});
      expect((store.data!['sqlSolved'] as List).toSet(),
          {'where-age', 'select-all'});
    });

    test('연결된 뒤의 저장은 클라우드에도 반영되고, 연결을 끊으면 로컬에만 저장한다',
        () async {
      final repo = ProgressRepository();
      final store = _FakeStore();
      await repo.connect(store);
      final before = store.writes.length;

      await repo.saveSolvedSqlIds({'join-1'});
      await Future<void>.delayed(Duration.zero);
      expect(store.writes.length, before + 1);

      repo.disconnect();
      await repo.saveSolvedSqlIds({'join-1', 'join-2'});
      await Future<void>.delayed(Duration.zero);
      expect(store.writes.length, before + 1);
      expect(await repo.loadSolvedSqlIds(), {'join-1', 'join-2'});
    });
  });
}
