

import 'package:flutter_application_1/Features/Login/Domain/Entity/user_entity.dart';


class UserModel extends UserEntity {
  UserModel({
    required super.name,
    required super.email,
    required super.password,
    required super.age,
    required super.bloodGroup,
    required super.phone,
  });

  Map<String, dynamic> toJson() {
    return {
      "name": name,
      "email": email,
      "password": password,
      "age": age,
      "blood_group": bloodGroup,
      "phone": phone,
    };
  }
}