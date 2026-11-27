import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Cache to store user data
  static Map<String, dynamic>? _userCache;
  static String? _cachedUid;

  /// Gets the user data from cache, or fetches it from Firestore if not cached.
  static Future<Map<String, dynamic>?> getUserData({String? userId}) async {
    final uid = userId ?? FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;

    if (_userCache != null && _cachedUid == uid) {
      return _userCache;
    }

    try {
      final snapshot = await _db.collection('users').doc(uid).get();
      if (snapshot.exists) {
        _userCache = snapshot.data() as Map<String, dynamic>;
        _cachedUid = uid;
        return _userCache;
      }
    } catch (e) {
      print('Error fetching user data: $e');
    }
    return null;
  }

  /// Clears the cache (e.g., on logout)
  static void clearCache() {
    _userCache = null;
    _cachedUid = null;
  }
}
