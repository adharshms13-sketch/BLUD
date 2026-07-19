import 'package:firebase_auth/firebase_auth.dart' as fb_auth;
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_application_1/Features/Login/Data/Model/User%20model.dart';
import 'package:flutter_application_1/Features/Login/Domain/Entity/user_entity.dart';
import 'package:flutter_application_1/Features/Login/Domain/Repository/auth_repository.dart';

class AuthRepositoryImpl implements AuthRepository {
  final FirebaseDatabase database;

  AuthRepositoryImpl(this.database);

  @override
  Future<String> register(UserEntity user, String password) async {
    // 1. Create standard Firebase Auth user first
    final authResult = await fb_auth.FirebaseAuth.instance
        .createUserWithEmailAndPassword(email: user.email, password: password);

    final id = authResult.user?.uid;
    if (id == null) {
      throw Exception("Registration failed: could not generate user ID");
    }

    final userModel = UserModel(
      name: user.name,
      email: user.email,
      password: password,
      age: user.age,
      bloodGroup: user.bloodGroup,
      phone: user.phone,
    );

    // 2. Save user model in Realtime Database under the same UID
    await database.ref("users/$id").set(userModel.toJson());

    return id;
  }

  @override
  Future<String> login(String email, String password) async {
    fb_auth.UserCredential? authResult;
    String? uid;
    bool isLegacyMigration = false;
    Map<dynamic, dynamic>? legacyUserData;
    String? legacyUserId;

    try {
      // 1. First attempt to sign in using standard Firebase Auth
      authResult = await fb_auth.FirebaseAuth.instance
          .signInWithEmailAndPassword(email: email, password: password);
      uid = authResult.user?.uid;
    } on fb_auth.FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
        isLegacyMigration = true;
      } else {
        rethrow;
      }
    }

    if (isLegacyMigration) {
      // 2. Query the Realtime Database to find the legacy user by email
      final snapshot = await database
          .ref("users")
          .orderByChild("email")
          .equalTo(email)
          .get();

      if (!snapshot.exists) {
        throw Exception("User not found");
      }

      final data = snapshot.value as Map<dynamic, dynamic>;
      legacyUserId = data.keys.first.toString();
      legacyUserData = data.values.first as Map<dynamic, dynamic>;

      if (legacyUserData["password"]?.toString() != password) {
        throw Exception("Wrong password");
      }

      // Automatically register them in standard FirebaseAuth.
      authResult = await fb_auth.FirebaseAuth.instance
          .createUserWithEmailAndPassword(email: email, password: password);
      uid = authResult.user?.uid;
    }

    if (uid == null) {
      throw Exception("Login failed: standard Firebase Auth UID is null");
    }

    // 3. Migrate user node if the database key doesn't match the new Firebase Auth uid
    if (isLegacyMigration && legacyUserData != null && legacyUserId != null && legacyUserId != uid) {
      // Copy user node to the new uid path
      await database.ref("users/$uid").set(legacyUserData);
      // Delete old user node
      await database.ref("users/$legacyUserId").remove();
    } else {
      // Fallback: If they were registered in Firebase Auth but database migration failed or didn't run,
      // check and migrate the node now.
      final userRef = database.ref("users/$uid");
      final snapshot = await userRef.get();
      if (!snapshot.exists) {
        final emailSnapshot = await database
            .ref("users")
            .orderByChild("email")
            .equalTo(email)
            .get();
        if (emailSnapshot.exists) {
          final data = emailSnapshot.value as Map<dynamic, dynamic>;
          final originalUserId = data.keys.first.toString();
          final userData = data.values.first as Map<dynamic, dynamic>;

          if (originalUserId != uid) {
            await database.ref("users/$uid").set(userData);
            await database.ref("users/$originalUserId").remove();
          }
        }
      }
    }

    return uid;
  }
}
