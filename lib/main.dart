import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:agora_rtc_engine/agora_rtc_engine.dart';
import 'package:permission_handler/permission_handler.dart';

const String kAgoraAppId = 'YOUR_AGORA_APP_ID';
const String kDbUrl =
    'https://toki-lite-c57d4-default-rtdb.asia-southeast1.firebasedatabase.app';

DatabaseReference get dbRef =>
    FirebaseDatabase.instanceFor(app: Firebase.app(), databaseURL: kDbUrl).ref();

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
          secondary: Color(0xFFE91E63),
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
            return ProfileGateScreen(user: snapshot.data!);
          }
          return const EmailLoginScreen();
        },
      ),
    );
  }
}

class ProfileGateScreen extends StatelessWidget {
  final User user;
  const ProfileGateScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DatabaseEvent>(
      stream: dbRef.child('users/${user.uid}').onValue,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: Color(0xFF4B39EF)),
            ),
          );
        }
        final raw = snap.data?.snapshot.value;
        if (raw == null) {
          return ProfileSetupScreen(user: user);
        }
        final map = Map<String, dynamic>.from(raw as Map);
        if (map['name'] == null) {
          return ProfileSetupScreen(user: user);
        }
        return MainHomeScreen(user: user, userData: map);
      },
    );
  }
}
class EmailLoginScreen extends StatefulWidget {
  const EmailLoginScreen({super.key});

  @override
  State<EmailLoginScreen> createState() => _EmailLoginScreenState();
}

class _EmailLoginScreenState extends State<EmailLoginScreen> {
  final TextEditingController emailCtrl = TextEditingController();
  final TextEditingController passCtrl = TextEditingController();
  String selectedLanguage = 'Hindi (हिंदी)';
  bool isLoading = false;

  static const List<String> kLanguages = [
    'Hindi (हिंदी)',
    'English',
    'Bhojpuri (भोजपुरी)',
    'Nagpuri (नागपुरी)',
    'Bengali (বাংলা)',
    'Marathi (मराठी)',
    'Tamil (தமிழ்)',
    'Telugu (తెలుగు)',
    'Gujarati (ગુજરાતી)',
    'Punjabi (ਪੰਜਾਬੀ)',
  ];

  void _msg(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _continueWithEmail() async {
    final email = emailCtrl.text.trim();
    final pass = passCtrl.text.trim();
    if (!email.contains('@') || pass.length < 6) {
      _msg('सही Email ID और कम से कम 6 अंकों का Password डालें');
      return;
    }
    setState(() => isLoading = true);
    try {
      final cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: pass,
      );
      if (cred.user != null) {
        await dbRef
            .child('users/${cred.user!.uid}/language')
            .set(selectedLanguage);
      }
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' || e.code == 'invalid-credential') {
        try {
          final cred =
              await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: email,
            password: pass,
          );
          if (cred.user != null) {
            await dbRef
                .child('users/${cred.user!.uid}/language')
                .set(selectedLanguage);
          }
        } catch (err) {
          setState(() => isLoading = false);
          _msg('अकाउंट बनाने में समस्या: $err');
        }
      } else {
        setState(() => isLoading = false);
        _msg('लॉगिन एरर: ${e.message}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const SizedBox(height: 24),
              const CircleAvatar(
                radius: 42,
                backgroundColor: Color(0xFF4B39EF),
                child: Icon(Icons.mic_rounded, size: 46, color: Colors.white),
              ),
              const SizedBox(height: 14),
              const Text(
                'Toki Lite',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              const Text(
                'अपनी भाषा चुनें और Email से लॉगिन करें',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60),
              ),
              const SizedBox(height: 24),
              DropdownButtonFormField<String>(
                initialValue: selectedLanguage,
                dropdownColor: const Color(0xFF1A1535),
                decoration: const InputDecoration(
                  labelText: 'अपनी भाषा चुनें (Select Language)',
                  prefixIcon: Icon(Icons.language, color: Color(0xFF4B39EF)),
                  border: OutlineInputBorder(),
                ),
                items: kLanguages
                    .map((lang) =>
                        DropdownMenuItem(value: lang, child: Text(lang)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => selectedLanguage = val);
                },
              ),
              const SizedBox(height: 14),
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'आपकी Email ID',
                  prefixIcon: Icon(Icons.email_outlined),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password (6 या ज़्यादा अक्षर)',
                  prefixIcon: Icon(Icons.lock_outline),
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4B39EF),
                  ),
                  onPressed: isLoading ? null : _continueWithEmail,
                  child: Text(
                    isLoading ? 'कृपया प्रतीक्षा करें...' : 'आगे बढ़ें (Login)',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ProfileSetupScreen extends StatefulWidget {
  final User user;
  const ProfileSetupScreen({super.key, required this.user});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final TextEditingController nameCtrl = TextEditingController();
  String gender = 'Female';
  bool saving = false;

  Future<void> _saveProfile() async {
    final name = nameCtrl.text.trim();
    if (name.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('कृपया अपना सही नाम लिखें')),
      );
      return;
    }
    setState(() => saving = true);
    final tokiId = 100000 + Random().nextInt(899999);
    await dbRef.child('users/${widget.user.uid}').update({
      'uid': widget.user.uid,
      'tokiId': tokiId,
      'name': name,
      'email': widget.user.email ?? '',
      'gender': gender,
      'coins': 100,
      'createdAt': ServerValue.timestamp,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('अपनी प्रोफ़ाइल पूरी करें'),
        backgroundColor: const Color(0xFF1A1535),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'आपका नाम और Gender चुनें:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'आपका नाम (जो रूम में दिखेगा)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            const Text('Gender चुनें:', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => gender = 'Female'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: gender == 'Female'
                            ? const Color(0xFFE91E63)
                            : const Color(0xFF1A1535),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.female, size: 32, color: Colors.white),
                          SizedBox(height: 4),
                          Text('Female (महिला)',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => gender = 'Male'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        color: gender == 'Male'
                            ? const Color(0xFF4B39EF)
                            : const Color(0xFF1A1535),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.male, size: 32, color: Colors.white),
                          SizedBox(height: 4),
                          Text('Male (पुरुष)',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4B39EF),
                ),
                onPressed: saving ? null : _saveProfile,
                child: Text(
                  saving ? 'सेव हो रहा है...' : 'प्रोफ़ाइल सेव करें और आगे बढ़ें',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
