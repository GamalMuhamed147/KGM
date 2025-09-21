// lib/screens/login_screen.dart
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../services/auth_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final AuthService _authService = AuthService();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // Remember me
  bool _rememberMe = true;

  // secure storage للموبايل فقط
  final FlutterSecureStorage _secure = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    // حمل اختيارات Remember Me + الكريديشلز المحفوظة
    await _loadSavedCreds();

    // لو فيه يوزر مسجّل دخول بالفعل، اتحقق من الصلاحيات وروّح على /home على طول
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      setState(() => _isLoading = true);
      try {
        final ok = await _hasAccess(user.uid);
        if (!mounted) return;
        if (ok) {
          Navigator.pushReplacementNamed(context, '/home');
          return;
        } else {
          // موجود سيشن لكنه بدون صلاحية — اعمل signOut وكمّل شاشة اللوجين
          await FirebaseAuth.instance.signOut();
        }
      } catch (_) {
        // لو حصل خطأ، كمّل شاشة اللوجين عادي
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Future<bool> _hasAccess(String uid) async {
    final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
    final role = userDoc.data()?['role'];
    return userDoc.exists && role != null && ['admin', 'collector', 'viewer'].contains(role);
  }

  Future<void> _loadSavedCreds() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _rememberMe = prefs.getBool('remember_me') ?? true;

      // username دايمًا
      _usernameController.text = prefs.getString('saved_username') ?? '';

      // password على الموبايل فقط
      if (!kIsWeb) {
        final savedPass = await _secure.read(key: 'saved_password');
        if (savedPass != null && _rememberMe) {
          _passwordController.text = savedPass;
        }
      }
      if (mounted) setState(() {});
    } catch (_) {
      // تجاهل أي أخطاء قراءة صامتًا
    }
  }

  Future<void> _persistCreds({required String username, required String password}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('remember_me', _rememberMe);

    if (_rememberMe) {
      await prefs.setString('saved_username', username);
      if (!kIsWeb) {
        await _secure.write(key: 'saved_password', value: password);
      }
    } else {
      await prefs.remove('saved_username');
      if (!kIsWeb) {
        await _secure.delete(key: 'saved_password');
      }
    }
  }

  Future<void> _setWebPersistenceForRememberMe() async {
    if (!kIsWeb) return;
    try {
      await FirebaseAuth.instance.setPersistence(
        _rememberMe ? Persistence.LOCAL : Persistence.SESSION,
      );
    } catch (e) {
      // لو فشل الإعداد، كمّل عادي (Firebase عنده قيمة افتراضية LOCAL)
    }
  }

  Future<void> _login() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final username = _usernameController.text.trim();
      final password = _passwordController.text.trim();

      // مهم جدًا على الويب: اضبط الـ persistence قبل signIn
      await _setWebPersistenceForRememberMe();

      final User? user = await _authService.signInWithUsernameAndPassword(
        username,
        password,
      );

      if (user != null && mounted) {
        // حفظ/مسح البيانات حسب "Remember me"
        await _persistCreds(username: username, password: password);

        final ok = await _hasAccess(user.uid);
        if (ok) {
          Navigator.pushReplacementNamed(context, '/home');
        } else {
          setState(() {
            _errorMessage = 'You do not have permission to access the app.';
          });
          await FirebaseAuth.instance.signOut();
        }
      }
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const themeColor = Colors.black;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F8F8),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('lib/assets/logo.png', height: 150),
                const SizedBox(height: 16),
                const Text(
                  'Welcome Back',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF333333),
                  ),
                ),
                const SizedBox(height: 32),

                // Username
                TextField(
                  controller: _usernameController,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(
                    hintText: 'Username',
                    prefixIcon: const Icon(Icons.person, color: Color(0xFF333333)),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Password
                TextField(
                  controller: _passwordController,
                  obscureText: true,
                  keyboardType: TextInputType.number, // غيرها TextInputType.text لو تحب
                  onSubmitted: (_) => _login(), // Enter = Login
                  decoration: InputDecoration(
                    hintText: 'Password',
                    prefixIcon: const Icon(Icons.lock, color: Color(0xFF333333)),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),

                // Remember me
                Row(
                  children: [
                    Checkbox(
                      value: _rememberMe,
                      onChanged: (v) async {
                        setState(() => _rememberMe = v ?? false);
                        // نحفظ الاختيار فورًا
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setBool('remember_me', _rememberMe);
                      },
                    ),
                    const Text('Remember me'),
                  ],
                ),
                const SizedBox(height: 8),

                if (_errorMessage != null) ...[
                  Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
                  const SizedBox(height: 8),
                ],

                _isLoading
                    ? const CircularProgressIndicator()
                    : SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _login,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: themeColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Login',
                      style: TextStyle(fontSize: 16, color: Colors.white),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
