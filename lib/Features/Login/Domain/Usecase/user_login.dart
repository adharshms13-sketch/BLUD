import 'package:flutter_application_1/Features/Login/Domain/Repository/auth_repository.dart';

class UserLogin {
  final AuthRepository repository;
  UserLogin(this.repository);
  Future<String> call(String email, String password){
    return repository.login(email, password);
  }
}