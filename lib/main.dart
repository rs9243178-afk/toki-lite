import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';

const String kAgoraAppId = 'YOUR_AGORA_APP_ID';
const String kDbUrl =
    'https://toki-lite-c57d4-default-rtdb.asia-southeast1.firebasedatabase.app';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const TokiLiteApp());
}
class TokiLiteApp extends StatelessWidget {
  const TokiLiteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Toki Lite',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0E0B1E),
        primaryColor: const Color(0xFF4B39EF),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF4B39EF),
          secondary: Color(0xFF9C27B0),
          surface: Color(0xFF1A1535),
        ),
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(color: Color(0xFF4B39EF)),
              ),
            );
          }
          if (snapshot.hasData && snapshot.data != null) {
            return MainHomeScreen(user: snapshot.data!);
          }
          return const LoginScreen();
        },
      ),
    );
  }
}
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool isPhoneMode = true;
  bool otpSent = false;
  bool isLoading = false;
  String verificationId = '';

  final TextEditingController phoneCtrl = TextEditingController(text: '+91');
  final TextEditingController otpCtrl = TextEditingController();
  final TextEditingController emailCtrl = TextEditingController();
  final TextEditingController passCtrl = TextEditingController();

  void _showMsg(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _sendPhoneOtp() async {
    final phone = phoneCtrl.text.trim();
    if (phone.length < 10) {
      _showMsg('सही मोबाइल नंबर डालें (+91 के साथ)');
      return;
    }
    setState(() => isLoading = true);
    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: phone,
      verificationCompleted: (PhoneAuthCredential credential) async {
        await FirebaseAuth.instance.signInWithCredential(credential);
      },
      verificationFailed: (FirebaseAuthException e) {
        setState(() => isLoading = false);
        _showMsg('OTP एरर: ${e.message}');
      },
      codeSent: (String verId, int? resendToken) {
        setState(() {
          verificationId = verId;
          otpSent = true;
          isLoading = false;
        });
        _showMsg('OTP भेज दिया गया है');
      },
      codeAutoRetrievalTimeout: (String verId) {
        verificationId = verId;
      },
    );
  }

  Future<void> _verifyOtp() async {
    if (otpCtrl.text.trim().length < 6) {
      _showMsg('6 अंकों का OTP डालें');
      return;
    }
    setState(() => isLoading = true);
    try {
      final cred = PhoneAuthProvider.credential(
        verificationId: verificationId,
        smsCode: otpCtrl.text.trim(),
      );
      await FirebaseAuth.instance.signInWithCredential(cred);
    } catch (e) {
      setState(() => isLoading = false);
      _showMsg('गलत OTP: $e');
    }
  }

  Future<void> _loginWithEmail() async {
    final email = emailCtrl.text.trim();
    final pass = passCtrl.text.trim();
    if (!email.contains('@') || pass.length < 6) {
      _showMsg('सही ईमेल और कम से कम 6 अंकों का पासवर्ड डालें');
      return;
    }
    setState(() => isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: pass,
      );
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
        try {
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: email,
            password: pass,
          );
        } catch (err) {
          setState(() => isLoading = false);
          _showMsg('अकाउंट एरर: $err');
        }
      } else {
        setState(() => isLoading = false);
        _showMsg('लॉगिन एरर: ${e.message}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.mic_rounded, size: 72, color: Color(0xFF4B39EF)),
              const SizedBox(height: 12),
              const Text(
                'Toki Lite',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'लाइव वॉइस रूम और सोशल चैट',
                style: TextStyle(color: Colors.white60),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isPhoneMode
                            ? const Color(0xFF4B39EF)
                            : const Color(0xFF1A1535),
                      ),
                      onPressed: () => setState(() => isPhoneMode = true),
                      child: const Text('मोबाइल OTP'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: !isPhoneMode
                            ? const Color(0xFF4B39EF)
                            : const Color(0xFF1A1535),
                      ),
                      onPressed: () => setState(() => isPhoneMode = false),
                      child: const Text('ईमेल लॉगिन'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (isPhoneMode) ...[
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'मोबाइल नंबर (+91...)',
                    border: OutlineInputBorder(),
                  ),
                ),
                if (otpSent) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: otpCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: '6 अंकों का OTP',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4B39EF),
                    ),
                    onPressed: isLoading
                        ? null
                        : (otpSent ? _verifyOtp : _sendPhoneOtp),
                    child: Text(
                      isLoading
                          ? 'प्रतीक्षा करें...'
                          : (otpSent ? 'OTP सत्यापित करें' : 'OTP भेजें'),
                    ),
                  ),
                ),
              ] else ...[
                TextField(
                  controller: emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'ईमेल आईडी',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: passCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'पासवर्ड (6+ अंक)',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4B39EF),
                    ),
                    onPressed: isLoading ? null : _loginWithEmail,
                    child: Text(
                      isLoading ? 'प्रतीक्षा करें...' : 'ईमेल से आगे बढ़ें',
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

