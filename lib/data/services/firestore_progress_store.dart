import 'package:cloud_firestore/cloud_firestore.dart';
import '../repositories/progress_repository.dart';

/// users/{uid} 문서 하나에 학습 기록 전체를 저장한다.
/// 단어 321개 기준 수십 KB라 문서 크기 제한(1MB)에 여유가 있다.
class FirestoreProgressStore implements RemoteProgressStore {
  final DocumentReference<Map<String, dynamic>> _doc;

  FirestoreProgressStore(String uid, [FirebaseFirestore? db])
      : _doc = (db ?? FirebaseFirestore.instance).collection('users').doc(uid);

  @override
  Future<Map<String, dynamic>?> fetch() async => (await _doc.get()).data();

  @override
  Future<void> write(Map<String, dynamic> fields) => _doc.set(
        {...fields, 'updatedAt': FieldValue.serverTimestamp()},
        SetOptions(merge: true),
      );
}
