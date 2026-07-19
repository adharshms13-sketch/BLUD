import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/Features/Login/Data/Datarepository/auth_repository_implement.dart';
import 'package:flutter_application_1/Features/Login/Domain/Usecase/user_login.dart';
import 'package:flutter_application_1/Features/Login/Domain/Usecase/user_register.dart';
import 'package:flutter_application_1/Features/Login/Presentation/Provider/auth_provider.dart';
import 'package:flutter_application_1/Features/Login/Presentation/Screens/splashscreen.dart';
import 'package:flutter_application_1/firebase_options.dart';
import 'package:provider/provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final repo = AuthRepositoryImpl(
    FirebaseDatabase.instance,
  );

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AppAuthProvider(
            RegisterUser(repo),
            UserLogin(repo),
          ),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const SplashScreen(),
      routes: {
        '/login': (_) => const SplashScreen(),
      },
    );
  }
}