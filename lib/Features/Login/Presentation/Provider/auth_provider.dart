import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_application_1/Features/Login/Domain/Entity/user_entity.dart';
import 'package:flutter_application_1/Features/Login/Domain/Usecase/user_login.dart';
import 'package:flutter_application_1/Features/Login/Domain/Usecase/user_register.dart';

class AppAuthProvider extends ChangeNotifier {
  final RegisterUser registerUserUsecase;
  final UserLogin loginUserUsecase;

  AppAuthProvider(this.registerUserUsecase, this.loginUserUsecase) {
    _loadUser();
    fb_auth.FirebaseAuth.instance.userChanges().listen((fb_auth.User? user) async {
      final prefs = await SharedPreferences.getInstance();
      if (user != null) {
        _currentUserId = user.uid;
        await prefs.setString('currentUserId', user.uid);
      } else {
        _currentUserId = null;
        await prefs.remove('currentUserId');
      }
      notifyListeners();
    });
  }

  bool isLoading = false;
  String? _currentUserId;

  String? get currentUserId => _currentUserId;

  Future<void> _loadUser() async {
    final prefs = await SharedPreferences.getInstance();
    final firebaseUser = fb_auth.FirebaseAuth.instance.currentUser;
    if (firebaseUser != null) {
      _currentUserId = firebaseUser.uid;
      await prefs.setString('currentUserId', _currentUserId!);
    } else {
      _currentUserId = prefs.getString('currentUserId');
      if (_currentUserId != null) {
        _currentUserId = null;
        await prefs.remove('currentUserId');
      }
    }
    notifyListeners();
  }

  /// REGISTER USER
  Future<void> register(UserEntity user, String password) async {
    try {
      isLoading = true;
      notifyListeners();

      final userId = await registerUserUsecase(user, password);
      
      _currentUserId = userId;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('currentUserId', userId);

    } catch (e) {
      debugPrint("GENERAL ERROR: $e");
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// LOGIN USER
  Future<void> loginUser(String email, String password) async {
    try {
      isLoading = true;
      notifyListeners();

      final userId = await loginUserUsecase(email, password);
      
      _currentUserId = userId;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('currentUserId', userId);

    } catch (e) {
      debugPrint("LOGIN ERROR: $e");
      rethrow;
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  /// LOGOUT USER
  Future<void> logout() async {
    _currentUserId = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('currentUserId');
    await fb_auth.FirebaseAuth.instance.signOut();
    notifyListeners();
  }
}