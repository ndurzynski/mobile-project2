import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class MoodService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String dateKey(DateTime date) {
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '${date.year}-$month-$day';
  }

  DocumentReference<Map<String, dynamic>> _moodDoc(DateTime date) {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception('You need to be signed in.');
    }
    return _db
        .collection('users')
        .doc(user.uid)
        .collection('moods')
        .doc(dateKey(date));
  }

  Future<int?> loadMood(DateTime date) async {
    final snapshot = await _moodDoc(date).get();
    // No mood saved for this date yet: not an error, just an empty selector.
    if (!snapshot.exists) return null;
    final mood = snapshot.data()?['mood'];
    return mood is int ? mood : null;
  }

  Future<void> saveMood(DateTime date, int mood) {
    final now = DateTime.now();
    return _moodDoc(date).set({
      'mood': mood,
      'date': dateKey(date),
      'timeZoneName': now.timeZoneName,
      'timeZoneOffsetMinutes': now.timeZoneOffset.inMinutes,
      'savedAtLocal': now.toIso8601String(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
