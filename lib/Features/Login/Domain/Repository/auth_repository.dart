import 'package:flutter_application_1/Features/Login/Domain/Entity/user_entity.dart';


abstract class AuthRepository {

  Future<String> register(
    UserEntity user,
    String password,
  );

  Future<String> login(
    String email,
    String password,
  );
}