import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'screens/welcome_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
WidgetsFlutterBinding.ensureInitialized();

// Initialize Firebase
if (kIsWeb) {
await Firebase.initializeApp(
options: const FirebaseOptions(
apiKey: "AIzaSyDZSOk44bOTHN2rJ6Y_1UdgTK9rz9jZGxM",
authDomain: "kgmrealestate.firebaseapp.com",
projectId: "kgmrealestate",
storageBucket: "kgmrealestate.firebasestorage.app",
messagingSenderId: "887306184337",
appId: "1:887306184337:web:60d7716320b6c7820b4130",
),
);
} else {
await Firebase.initializeApp();
}

await initializeDateFormatting('en');
await initializeDateFormatting('ar');

runApp(const RealEstateApp());
}

class RealEstateApp extends StatelessWidget {
const RealEstateApp({super.key});

@override
Widget build(BuildContext context) {
return MaterialApp(
title: 'KGM Real Estate',
debugShowCheckedModeBanner: false,
theme: AppTheme.lightTheme,

supportedLocales: const [
Locale('en'),
Locale('ar'),
],
localizationsDelegates: const [
GlobalMaterialLocalizations.delegate,
GlobalWidgetsLocalizations.delegate,
GlobalCupertinoLocalizations.delegate,
],

initialRoute: '/',
routes: {

'/': (_) => const WelcomeScreen(),
'/home': (_) => const HomeScreen(),
'/login': (_) => const LoginScreen(),
},
);
}
}
