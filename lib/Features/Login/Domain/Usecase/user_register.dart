import 'package:flutter_application_1/Features/Login/Domain/Entity/user_entity.dart';
import 'package:flutter_application_1/Features/Login/Domain/Repository/auth_repository.dart';




class RegisterUser {
  final AuthRepository repository;

  RegisterUser(this.repository);

  Future<String> call(UserEntity user, String password) {
    return repository.register(user, password);
  }
}