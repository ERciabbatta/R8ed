import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class UserService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Cache to store user data
  static Map<String, dynamic>? _userCache;

  /// Gets the user data from cache, or fetches it from Firestore if not cached.
  static Future<Map<String, dynamic>?> getUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;

    if (_userCache != null) {
      return _userCache;
    }

    try {
      final snapshot = await _db.collection('users').doc(user.uid).get();
      if (snapshot.exists) {
        _userCache = snapshot.data() as Map<String, dynamic>;
        return _userCache;
      }
    } catch (e) {
      // avoided: use logging framework in production
    }
    return null;
  }

  /// Clears the cache (e.g., on logout)
  static void clearCache() {
    _userCache = null;
  }
}
