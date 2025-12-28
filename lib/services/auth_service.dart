import 'package:flutter/material.dart';
import 'package:dailyfuel_fyp/models/user_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';

class AuthService extends ChangeNotifier {
  UserModel? _currentUser;
  bool _isLoading = false;
  String? _error;

  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  UserModel? get currentUser => _currentUser;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _currentUser != null;
  bool get isOrganization => _currentUser?.isOrganization ?? false;

  Future<void> signInWithEmailPassword(String email, String password) async {
    _setLoading(true);
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      final userDoc = await _firestore
          .collection('users')
          .doc(credential.user!.uid)
          .get();

      if (!userDoc.exists) {
        throw Exception("User profile not found.");
      }

      _currentUser =
          UserModel.fromMap(userDoc.data()!..['id'] = userDoc.id);

      _setError(null);
    } on FirebaseAuthException catch (e) {
      _setError(e.message ?? "Authentication failed.");
      _currentUser = null;
    } catch (e) {
      _setError("Failed to sign in: ${e.toString()}");
      _currentUser = null;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signUpWithEmailPassword(
      String email, String password, String name, bool isOrganization, [String? profileImageUrl]) async {
    _setLoading(true);
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final uid = credential.user!.uid;

      _currentUser = UserModel(
        id: uid,
        email: email,
        name: name,
        profileImageUrl: profileImageUrl,
        isOrganization: isOrganization,
        points: 0,
        joinedEvents: [],
        trackedHabits: [],
        pointHistory: [],
      );

      await _firestore
          .collection('users')
          .doc(uid)
          .set(_currentUser!.toMap());

      _setError(null);
    } on FirebaseAuthException catch (e) {
      _setError(e.message ?? "Registration failed.");
      _currentUser = null;
    } catch (e) {
      _setError("Failed to sign up: "+e.toString());
      _currentUser = null;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> resetPassword(String email) async {
    _setLoading(true);
    try {
      await _auth.sendPasswordResetEmail(email: email);
      _setError(null); // Always clear error
    } on FirebaseAuthException catch (e) {
      // If the error is 'user-not-found', do not reveal to the user
      if (e.code == 'user-not-found') {
        _setError(null); // Treat as success
      } else {
        _setError("Failed to send password reset email: "+(e.message ?? e.code));
      }
    } catch (e) {
      _setError("Failed to send password reset email: ${e.toString()}");
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    _setLoading(true);
    try {
      await _auth.signOut();
      await GoogleSignIn().signOut(); 
      _currentUser = null;
      _setError(null);
    } catch (e) {
      _setError("Failed to sign out: ${e.toString()}");
    } finally {
      _setLoading(false);
    }
  }

  // Refresh user data from Firestore
  Future<void> refreshUserData() async {
    if (_currentUser == null) return;
    
    try {
      final userDoc = await _firestore
          .collection('users')
          .doc(_currentUser!.id)
          .get();

      if (userDoc.exists) {
        _currentUser = UserModel.fromMap(userDoc.data()!..['id'] = userDoc.id);
        notifyListeners();
      }
    } catch (e) {
      _setError("Failed to refresh user data: ${e.toString()}");
    }
  }

  // --- Google Sign-In ---
  Future<void> signInWithGoogle() async {
    _setLoading(true);
    try {
      final GoogleSignInAccount? googleUser = await GoogleSignIn().signIn();

      if (googleUser == null) {
        _setLoading(false);
        return; // User cancelled Google sign in
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      final OAuthCredential credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final UserCredential userCredential = await _auth.signInWithCredential(credential);

      final userDoc = await _firestore.collection('users').doc(userCredential.user!.uid).get();

      if (userDoc.exists) {
        final data = userDoc.data()!;
        data['id'] = userCredential.user!.uid;
        _currentUser = UserModel.fromMap(data);
      } else {
        _currentUser = UserModel(
          id: userCredential.user!.uid,
          email: userCredential.user!.email ?? '',
          name: userCredential.user!.displayName ?? 'User',
          isOrganization: false,
          points: 0,
          joinedEvents: [],
          trackedHabits: [],
          pointHistory: [],
          profileImageUrl: userCredential.user!.photoURL,
        );
        await _firestore.collection('users').doc(userCredential.user!.uid).set(_currentUser!.toMap());
      }

      _setError(null);
    } catch (e) {
      _setError("Failed to sign in with Google: "+e.toString());
      _currentUser = null;
    } finally {
      _setLoading(false);
    }
  }

  // --- Facebook Sign-In ---
  Future<void> signInWithFacebook() async {
    _setLoading(true);
    try {
      final LoginResult result = await FacebookAuth.instance.login(
        permissions: ['email', 'public_profile'],
      );
      if (result.status == LoginStatus.success) {
        final AccessToken accessToken = result.accessToken!;
        final credential = FacebookAuthProvider.credential(accessToken.tokenString);
        final userCredential = await _auth.signInWithCredential(credential);
        final user = userCredential.user;
        if (user != null) {
          final userData = await FacebookAuth.instance.getUserData(fields: "name,email,picture.width(200)");
          final userDoc = await _firestore.collection('users').doc(user.uid).get();
          if (userDoc.exists) {
            _currentUser = UserModel.fromMap(userDoc.data()!..['id'] = user.uid);
          } else {
            _currentUser = UserModel(
              id: user.uid,
              email: user.email ?? userData['email'] ?? '',
              name: user.displayName ?? userData['name'] ?? 'User',
              isOrganization: false,
              points: 0,
              joinedEvents: [],
              trackedHabits: [],
              pointHistory: [],
              profileImageUrl: user.photoURL ?? userData['picture']?['data']?['url'],
            );
            await _firestore.collection('users').doc(user.uid).set(_currentUser!.toMap());
          }
        }
      } else {
        throw Exception('Facebook login failed: \'{result.status}\'');
      }
      _setError(null);
    } on FirebaseAuthException catch (e) {
      _setError(e.message ?? "Facebook authentication failed.");
      _currentUser = null;
    } catch (e) {
      _setError("Failed to sign in with Facebook: "+e.toString());
      _currentUser = null;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> checkAuthStatus() async {
    _setLoading(true);
    try {
      final user = _auth.currentUser;
      if (user != null) {
        final userDoc =
            await _firestore.collection('users').doc(user.uid).get();
        if (userDoc.exists) {
          _currentUser =
              UserModel.fromMap(userDoc.data()!..['id'] = user.uid);
        } else {
          _currentUser = null;
        }
      } else {
        _currentUser = null;
      }
      _setError(null);
    } catch (e) {
      _setError("Failed to check auth status: ${e.toString()}");
      _currentUser = null;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateUserProfile({
    String? name,
    String? profileImageUrl,
  }) async {
    if (_currentUser == null) return;

    _setLoading(true);
    try {
      final updates = <String, dynamic>{};
      if (name != null) updates['name'] = name;
      if (profileImageUrl != null) updates['profileImageUrl'] = profileImageUrl;

      await _firestore
          .collection('users')
          .doc(_currentUser!.id)
          .update(updates);

      _currentUser = _currentUser!.copyWith(
        name: name ?? _currentUser!.name,
        profileImageUrl: profileImageUrl ?? _currentUser!.profileImageUrl,
      );

      _setError(null);
    } catch (e) {
      _setError("Failed to update profile: ${e.toString()}");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  Future<void> updateUserPreferences({
    List<String>? interests,
    List<String>? goals,
    String? experienceLevel,
    String? preferredContentType,
    int? dailyGoalMinutes,
    bool? enableNotifications,
    bool? enableReminders,
    bool? enableProgressSharing,
  }) async {
    if (_currentUser == null) return;

    _setLoading(true);
    try {
      final updates = <String, dynamic>{};
      if (interests != null) updates['interests'] = interests;
      if (goals != null) updates['goals'] = goals;
      if (experienceLevel != null) updates['experienceLevel'] = experienceLevel;
      if (preferredContentType != null) updates['preferredContentType'] = preferredContentType;
      if (dailyGoalMinutes != null) updates['dailyGoalMinutes'] = dailyGoalMinutes;
      if (enableNotifications != null) updates['enableNotifications'] = enableNotifications;
      if (enableReminders != null) updates['enableReminders'] = enableReminders;
      if (enableProgressSharing != null) updates['enableProgressSharing'] = enableProgressSharing;

      await _firestore
          .collection('users')
          .doc(_currentUser!.id)
          .update(updates);

      _currentUser = _currentUser!.copyWith(
        interests: interests ?? _currentUser!.interests,
        goals: goals ?? _currentUser!.goals,
        experienceLevel: experienceLevel ?? _currentUser!.experienceLevel,
        preferredContentType: preferredContentType ?? _currentUser!.preferredContentType,
        dailyGoalMinutes: dailyGoalMinutes ?? _currentUser!.dailyGoalMinutes,
        enableNotifications: enableNotifications ?? _currentUser!.enableNotifications,
        enableReminders: enableReminders ?? _currentUser!.enableReminders,
        enableProgressSharing: enableProgressSharing ?? _currentUser!.enableProgressSharing,
      );

      _setError(null);
    } catch (e) {
      _setError("Failed to update preferences: ${e.toString()}");
    } finally {
      _setLoading(false);
      notifyListeners();
    }
  }

  void addPoints(int points, {String reason = 'Habit completed'}) {
    if (_currentUser == null) return;

    final newPoints = _currentUser!.points + points;
    final newHistory = List<PointHistoryEntry>.from(_currentUser!.pointHistory)
      ..add(PointHistoryEntry(points: points, reason: reason, date: DateTime.now()));

    _firestore.collection('users').doc(_currentUser!.id).update({
      'points': newPoints,
      'pointHistory': newHistory.map((e) => e.toMap()).toList(),
    }).then((_) {
      notifyListeners();
    });

    _currentUser = _currentUser!.copyWith(points: newPoints, pointHistory: newHistory);

    notifyListeners();
  }

  void addPointHistoryEntry(PointHistoryEntry entry) {
    if (_currentUser == null) return;
    final newHistory = List<PointHistoryEntry>.from(_currentUser!.pointHistory)..add(entry);
    _firestore.collection('users').doc(_currentUser!.id).update({
      'pointHistory': newHistory.map((e) => e.toMap()).toList(),
    }).then((_) {
      notifyListeners();
    });
    _currentUser = _currentUser!.copyWith(pointHistory: newHistory);
    notifyListeners();
  }

  void _setLoading(bool loading) {
    _isLoading = loading;
    notifyListeners();
  }

  void _setError(String? errorMessage) {
    _error = errorMessage;
    notifyListeners();
  }
}
