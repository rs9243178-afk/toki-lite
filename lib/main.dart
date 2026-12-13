import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

const String kDbUrl =
    'https://toki-lite-c57d4-default-rtdb.asia-southeast1.firebasedatabase.app';

const FirebaseOptions kTokiFirebaseOptions = FirebaseOptions(
  apiKey: 'AIzaSyA270BJyFyof3oa6eNr5sI9LdU9LA4rYuo',
  appId: '1:996487056663:android:1f88eb83bb56cd95a1fb52',
  messagingSenderId: '996487056663',
  projectId: 'toki-lite-c57d4',
  databaseURL: kDbUrl,
  storageBucket: 'toki-lite-c57d4.firebasestorage.app',
);

bool firebaseReady = false;
String firebaseBootError = '';

DatabaseReference get dbRef =>
    FirebaseDatabase.instanceFor(app: Firebase.app(), databaseURL: kDbUrl).ref();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp(options: kTokiFirebaseOptions);
    firebaseReady = true;
  } catch (e) {
    firebaseBootError = e.toString();
  }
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
        scaffoldBackgroundColor: const Color(0xFF0C091D),
        primaryColor: const Color(0xFF4B39EF),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF4B39EF),
          secondary: Color(0xFFFF2E93),
          surface: Color(0xFF181336),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF4B39EF),
            foregroundColor: Colors.white,
            textStyle: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
        ),
      ),
      home: !firebaseReady
          ? Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'Firebase कनेक्शन एरर:\n$firebaseBootError',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.amber, fontSize: 15),
                  ),
                ),
              ),
            )
          : StreamBuilder<User?>(
              stream: FirebaseAuth.instance.authStateChanges(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(
                      child:
                          CircularProgressIndicator(color: Color(0xFF4B39EF)),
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
  final TextEditingController phoneCtrl = TextEditingController();
  final TextEditingController otpCtrl = TextEditingController();
  final TextEditingController emailCtrl = TextEditingController();
  final TextEditingController passCtrl = TextEditingController();

  String selectedLanguage = 'Hindi (हिंदी)';
  int loginMode = 0; // 0 = Mobile OTP, 1 = Email & Password
  String? _verificationId;
  bool otpSent = false;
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

  Future<void> _sendPhoneOtp() async {
    var phone = phoneCtrl.text.trim();
    if (phone.length < 10) {
      _msg('सही 10 अंकों का मोबाइल नंबर डालें');
      return;
    }
    if (!phone.startsWith('+')) {
      phone = '+91$phone';
    }
    setState(() => isLoading = true);
    await FirebaseAuth.instance.verifyPhoneNumber(
      phoneNumber: phone,
      verificationCompleted: (PhoneAuthCredential credential) async {
        final cred =
            await FirebaseAuth.instance.signInWithCredential(credential);
        if (cred.user != null) {
          await dbRef
              .child('users/${cred.user!.uid}/language')
              .set(selectedLanguage);
        }
      },
      verificationFailed: (FirebaseAuthException e) {
        setState(() => isLoading = false);
        _msg('OTP भेजने में समस्या: ${e.message}');
      },
      codeSent: (String verId, int? resendToken) {
        setState(() {
          _verificationId = verId;
          otpSent = true;
          isLoading = false;
        });
        _msg('आपके मोबाइल नंबर पर 6-अंकों का OTP भेज दिया गया है');
      },
      codeAutoRetrievalTimeout: (String verId) {
        _verificationId = verId;
      },
    );
  }

  Future<void> _verifyPhoneOtp() async {
    final code = otpCtrl.text.trim();
    if (_verificationId == null || code.length < 6) {
      _msg('6-अंकों का सही OTP डालें');
      return;
    }
    setState(() => isLoading = true);
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: code,
      );
      final cred = await FirebaseAuth.instance.signInWithCredential(credential);
      if (cred.user != null) {
        await dbRef
            .child('users/${cred.user!.uid}/language')
            .set(selectedLanguage);
      }
    } catch (e) {
      setState(() => isLoading = false);
      _msg('गलत OTP: कृपया दोबारा जाँचें');
    }
  }

  Future<void> _continueWithGoogle() async {
    setState(() => isLoading = true);
    try {
      final googleProvider = GoogleAuthProvider();
      final cred =
          await FirebaseAuth.instance.signInWithProvider(googleProvider);
      if (cred.user != null) {
        await dbRef
            .child('users/${cred.user!.uid}/language')
            .set(selectedLanguage);
      }
    } catch (e) {
      setState(() => isLoading = false);
      _msg('Google लॉगिन त्रुटि: $e');
    }
  }

  Future<void> _continueWithEmail() async {
    final email = emailCtrl.text.trim();
    final pass = passCtrl.text.trim();
    if (!email.contains('@') || pass.length < 6) {
      _msg('सही Email ID और कम से कम 6 अंकों का नया Password डालें');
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
            await cred.user!.sendEmailVerification();
            await dbRef
                .child('users/${cred.user!.uid}/language')
                .set(selectedLanguage);
            _msg('नया अकाउंट बन गया! आपकी Email पर वेरिफिकेशन लिंक भेजा गया है');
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
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF281B68), Color(0xFF0C091D)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Column(
              children: [
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Color(0xFF4B39EF), Color(0xFFFF2E93)],
                    ),
                  ),
                  child: const Icon(Icons.graphic_eq_rounded,
                      size: 40, color: Colors.white),
                ),
                const SizedBox(height: 10),
                const Text(
                  'Toki Lite',
                  style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  initialValue: selectedLanguage,
                  dropdownColor: const Color(0xFF181336),
                  decoration: InputDecoration(
                    labelText: 'अपनी भाषा चुनें (Language)',
                    prefixIcon:
                        const Icon(Icons.language, color: Color(0xFFFF2E93)),
                    filled: true,
                    fillColor: const Color(0xFF181336),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14)),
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
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: loginMode == 0
                              ? const Color(0xFFFF2E93)
                              : const Color(0xFF181336),
                        ),
                        onPressed: () => setState(() => loginMode = 0),
                        child: const Text('📱 Mobile OTP',
                            style: TextStyle(color: Colors.white)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: loginMode == 1
                              ? const Color(0xFF4B39EF)
                              : const Color(0xFF181336),
                        ),
                        onPressed: () => setState(() => loginMode = 1),
                        child: const Text('✉️ Email + Password',
                            style: TextStyle(color: Colors.white)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (loginMode == 0) ...[
                  TextField(
                    controller: phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: InputDecoration(
                      labelText: 'मोबाइल नंबर (+91 के साथ या 10 अंक)',
                      prefixIcon: const Icon(Icons.phone_android),
                      filled: true,
                      fillColor: const Color(0xFF181336),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  if (otpSent) ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: otpCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      decoration: InputDecoration(
                        labelText: '6-अंकों का OTP डालें',
                        prefixIcon: const Icon(Icons.sms_outlined),
                        filled: true,
                        fillColor: const Color(0xFF181336),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: isLoading
                          ? null
                          : (otpSent ? _verifyPhoneOtp : _sendPhoneOtp),
                      child: Text(
                        isLoading
                            ? 'प्रतीक्षा करें...'
                            : (otpSent
                                ? 'OTP वेरिफाई करें और लॉगिन करें'
                                : 'मोबाइल OTP भेजें'),
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ] else ...[
                  TextField(
                    controller: emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'आपकी Email ID',
                      prefixIcon: const Icon(Icons.email_outlined),
                      filled: true,
                      fillColor: const Color(0xFF181336),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: passCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'नया Password बनाएं (6+ अक्षर)',
                      prefixIcon: const Icon(Icons.lock_outline),
                      filled: true,
                      fillColor: const Color(0xFF181336),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: isLoading ? null : _continueWithEmail,
                      child: Text(
                        isLoading
                            ? 'प्रतीक्षा करें...'
                            : 'Email वेरिफाई करें और Password सेव करें',
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                const Text('— या सीधे Google से जुड़ें —',
                    style: TextStyle(color: Colors.white54, fontSize: 12)),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.black87,
                    ),
                    onPressed: isLoading ? null : _continueWithGoogle,
                    icon: const Icon(Icons.g_mobiledata,
                        size: 32, color: Colors.red),
                    label: const Text(
                      'Continue with Google',
                      style: TextStyle(
                          color: Colors.black87,
                          fontWeight: FontWeight.bold,
                          fontSize: 15),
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
      'email': widget.user.email ?? widget.user.phoneNumber ?? '',
      'gender': gender,
      'bio': 'Toki Lite पर नए दोस्तों से मिलने के लिए तैयार!',
      'coins': 200,
      'diamonds': 0,
      'level': 1,
      'vip': 'None',
      'frame': 'Default',
      'followers': 0,
      'following': 0,
      'visitors': 1,
      'createdAt': ServerValue.timestamp,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('अपनी Toki प्रोफ़ाइल बनाएं'),
        backgroundColor: const Color(0xFF181336),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'आपका निकनेम और Gender चुनें:',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: 'आपका नाम (जो पार्टी रूम में दिखेगा)',
                filled: true,
                fillColor: const Color(0xFF181336),
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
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
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: BoxDecoration(
                        gradient: gender == 'Female'
                            ? const LinearGradient(
                                colors: [Color(0xFFFF2E93), Color(0xFFFF6B6B)])
                            : null,
                        color:
                            gender == 'Female' ? null : const Color(0xFF181336),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.female, size: 34, color: Colors.white),
                          SizedBox(height: 6),
                          Text('Female (महिला)',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white)),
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
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: BoxDecoration(
                        gradient: gender == 'Male'
                            ? const LinearGradient(
                                colors: [Color(0xFF4B39EF), Color(0xFF00C6FF)])
                            : null,
                        color:
                            gender == 'Male' ? null : const Color(0xFF181336),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Column(
                        children: [
                          Icon(Icons.male, size: 34, color: Colors.white),
                          SizedBox(height: 6),
                          Text('Male (पुरुष)',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white)),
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
              height: 52,
              child: ElevatedButton(
                onPressed: saving ? null : _saveProfile,
                child: Text(
                  saving ? 'सेव हो रहा है...' : 'प्रोफ़ाइल सेव करें और प्रवेश करें',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
class MainHomeScreen extends StatefulWidget {
  final User user;
  final Map<String, dynamic> userData;
  const MainHomeScreen({
    super.key,
    required this.user,
    required this.userData,
  });

  @override
  State<MainHomeScreen> createState() => _MainHomeScreenState();
}

class _MainHomeScreenState extends State<MainHomeScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [
      PartyRoomsTab(user: widget.user, userData: widget.userData),
      MomentsTab(user: widget.user, userData: widget.userData),
      MessagesTab(user: widget.user, userData: widget.userData),
      MeProfileTab(user: widget.user, userData: widget.userData),
    ];

    return Scaffold(
      body: pages[_tabIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tabIndex,
        onTap: (i) => setState(() => _tabIndex = i),
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF151030),
        selectedItemColor: const Color(0xFFFF2E93),
        unselectedItemColor: Colors.white54,
        selectedFontSize: 12,
        unselectedFontSize: 11,
        items: const [
          BottomNavigationBarItem(
              icon: Icon(Icons.celebration_rounded), label: 'Party'),
          BottomNavigationBarItem(
              icon: Icon(Icons.explore_rounded), label: 'Moments'),
          BottomNavigationBarItem(
              icon: Icon(Icons.chat_bubble_rounded), label: 'Messages'),
          BottomNavigationBarItem(
              icon: Icon(Icons.person_rounded), label: 'Me'),
        ],
      ),
    );
  }
}
class PartyRoomsTab extends StatefulWidget {
  final User user;
  final Map<String, dynamic> userData;
  const PartyRoomsTab({super.key, required this.user, required this.userData});

  @override
  State<PartyRoomsTab> createState() => _PartyRoomsTabState();
}

class _PartyRoomsTabState extends State<PartyRoomsTab> {
  String selectedCategory = 'Popular';
  final List<String> categories = [
    'Popular',
    'My Language',
    'Chatting',
    'Music',
    'Friendship',
  ];

  void _createRoomDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    String roomTag = 'Chatting';
    final userLang = widget.userData['language'] ?? 'Hindi (हिंदी)';
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => AlertDialog(
          backgroundColor: const Color(0xFF181336),
          title: const Text('अपना पार्टी रूम शुरू करें'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(
                  hintText: 'रूम का नाम (जैसे: रात की महफ़िल)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: roomTag,
                dropdownColor: const Color(0xFF181336),
                decoration: const InputDecoration(
                  labelText: 'रूम कैटेगरी',
                  border: OutlineInputBorder(),
                ),
                items: ['Chatting', 'Music', 'Friendship']
                    .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) setModalState(() => roomTag = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('रद्द करें'),
            ),
            ElevatedButton(
              onPressed: () async {
                final title = titleCtrl.text.trim();
                if (title.isEmpty) return;
                final newRoom = dbRef.child('rooms').push();
                final roomId = newRoom.key!;
                await newRoom.set({
                  'roomId': roomId,
                  'title': title,
                  'tag': roomTag,
                  'language': userLang,
                  'hostUid': widget.user.uid,
                  'hostName': widget.userData['name'] ?? 'Host',
                  'hostGender': widget.userData['gender'] ?? 'Female',
                  'onlineCount': 1,
                  'createdAt': ServerValue.timestamp,
                });
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => VoiceRoomScreen(
                        roomId: roomId,
                        roomTitle: title,
                        hostUid: widget.user.uid,
                        hostName: widget.userData['name'] ?? 'Host',
                        hostGender: widget.userData['gender'] ?? 'Female',
                        user: widget.user,
                        userData: widget.userData,
                      ),
                    ),
                  );
                }
              },
              child: const Text('रूम शुरू करें',
                  style: TextStyle(color: Colors.white)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final myLang = widget.userData['language'] ?? 'Hindi (हिंदी)';
    final cardGradients = [
      [const Color(0xFF4B39EF), const Color(0xFF8E2DE2)],
      [const Color(0xFFFF2E93), const Color(0xFFFF6B6B)],
      [const Color(0xFF11998E), const Color(0xFF38EF7D)],
      [const Color(0xFFFC466B), const Color(0xFF3F5EFB)],
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0C091D),
        elevation: 0,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4B39EF), Color(0xFFFF2E93)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text('TOKI LITE',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 8),
            const Text('Party', style: TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF2E93),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              ),
              onPressed: () => _createRoomDialog(context),
              icon: const Icon(Icons.mic, size: 18, color: Colors.white),
              label: const Text('Create',
                  style: TextStyle(color: Colors.white, fontSize: 13)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.fromLTRB(14, 6, 14, 10),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF4B39EF), Color(0xFFFF2E93)],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('🎉 Toki Voice Party',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                      SizedBox(height: 4),
                      Text('अपनी भाषा में लाइव ग्रुप चैट करें और नए दोस्त बनाएं!',
                          style:
                              TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: const Color(0xFF4B39EF),
                  ),
                  onPressed: () => _createRoomDialog(context),
                  child: const Text('Go Live',
                      style: TextStyle(
                          color: Color(0xFF4B39EF),
                          fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 38,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: categories.length,
              itemBuilder: (context, idx) {
                final cat = categories[idx];
                final active = selectedCategory == cat;
                return GestureDetector(
                  onTap: () => setState(() => selectedCategory = cat),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: active
                          ? const Color(0xFF4B39EF)
                          : const Color(0xFF181336),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(
                        color: active ? Colors.white : Colors.white60,
                        fontWeight:
                            active ? FontWeight.bold : FontWeight.normal,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: StreamBuilder<DatabaseEvent>(
              stream: dbRef.child('rooms').onValue,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final val = snap.data?.snapshot.value;
                if (val == null) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.celebration,
                            size: 64, color: Colors.white38),
                        const SizedBox(height: 12),
                        const Text('अभी कोई पार्टी रूम चालू नहीं है'),
                        const SizedBox(height: 14),
                        ElevatedButton(
                          onPressed: () => _createRoomDialog(context),
                          child: const Text('पहला रूम शुरू करें',
                              style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ),
                  );
                }

                final roomsMap = Map<String, dynamic>.from(val as Map);
                var rooms = roomsMap.values
                    .map((e) => Map<String, dynamic>.from(e as Map))
                    .toList();

                if (selectedCategory == 'My Language') {
                  rooms = rooms
                      .where((r) => (r['language'] ?? 'Hindi (हिंदी)') == myLang)
                      .toList();
                } else if (selectedCategory != 'Popular') {
                  rooms = rooms
                      .where((r) => (r['tag'] ?? 'Chatting') == selectedCategory)
                      .toList();
                }

                return GridView.builder(
                  padding: const EdgeInsets.all(14),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.88,
                  ),
                  itemCount: rooms.length,
                  itemBuilder: (context, idx) {
                    final r = rooms[idx];
                    final grad = cardGradients[idx % cardGradients.length];
                    final isFemale = r['hostGender'] == 'Female';
                    return GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => VoiceRoomScreen(
                              roomId: r['roomId'],
                              roomTitle: r['title'] ?? 'Party Room',
                              hostUid: r['hostUid'] ?? '',
                              hostName: r['hostName'] ?? 'Host',
                              hostGender: r['hostGender'] ?? 'Female',
                              user: widget.user,
                              userData: widget.userData,
                            ),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: grad,
                          ),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.black38,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    r['tag'] ?? 'Chatting',
                                    style: const TextStyle(
                                        fontSize: 10, color: Colors.white),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 7, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: Colors.black38,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.graphic_eq,
                                          size: 12, color: Colors.greenAccent),
                                      const SizedBox(width: 3),
                                      Text('${r['onlineCount'] ?? 1}',
                                          style: const TextStyle(fontSize: 11)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const Spacer(),
                            CircleAvatar(
                              radius: 26,
                              backgroundColor: Colors.white24,
                              child: Icon(
                                isFemale ? Icons.female : Icons.male,
                                size: 30,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              r['title'] ?? 'Party Room',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: Colors.white),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${r['hostName']} • ${r['language'] ?? 'Hindi'}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
class VoiceRoomScreen extends StatefulWidget {
  final String roomId;
  final String roomTitle;
  final String hostUid;
  final String hostName;
  final String hostGender;
  final User user;
  final Map<String, dynamic> userData;

  const VoiceRoomScreen({
    super.key,
    required this.roomId,
    required this.roomTitle,
    required this.hostUid,
    required this.hostName,
    required this.hostGender,
    required this.user,
    required this.userData,
  });

  @override
  State<VoiceRoomScreen> createState() => _VoiceRoomScreenState();
}

class _VoiceRoomScreenState extends State<VoiceRoomScreen> {
  int? mySeatIndex;
  bool isMuted = false;
  String? floatingReaction;
  final TextEditingController chatCtrl = TextEditingController();
  Timer? _aiTimer;
  DateTime _lastHumanChatTime =
      DateTime.now().subtract(const Duration(minutes: 5));

  final List _aiBots = [
    {'name': 'Aarohi', 'gender': 'Female'},
    {'name': 'Ananya', 'gender': 'Female'},
    {'name': 'Riya', 'gender': 'Female'},
    {'name': 'Kabir', 'gender': 'Male'},
    {'name': 'Rohan', 'gender': 'Male'},
  ];

  final List<String> _politeReplies = [
    'नमस्ते! Toki Lite पार्टी रूम में आपका स्वागत है।',
    'कैसे हैं आप? आज का दिन कैसा रहा?',
    'नीचे खाली माइक सीट पर टैप करके आप भी स्टेज पर आ सकते हैं!',
    'यहाँ सभी से प्यार और सम्मान से बात करें।',
  ];

  final List _gifts = [
    {'name': 'Rose', 'emoji': '🌹', 'coins': 10},
    {'name': 'Heart', 'emoji': '💖', 'coins': 50},
    {'name': 'Crown', 'emoji': '👑', 'coins': 199},
    {'name': 'Sports Car', 'emoji': '🏎️', 'coins': 999},
    {'name': 'Royal Castle', 'emoji': '🏰', 'coins': 4999},
  ];

  @override
  void initState() {
    super.initState();
    _startSmartAiAssistant();
  }

  void _startSmartAiAssistant() {
    _aiTimer = Timer.periodic(const Duration(seconds: 25), (timer) async {
      final usersSnap = await dbRef.child('users').get();
      if (usersSnap.children.length >= 500) {
        timer.cancel();
        return;
      }
      final seatsSnap = await dbRef.child('rooms/${widget.roomId}/seats').get();
      int activeHumans = 0;
      for (final child in seatsSnap.children) {
        final v = child.value as Map?;
        if (v != null && v['isBot'] != true) activeHumans++;
      }
      if (activeHumans >= 2 ||
          DateTime.now().difference(_lastHumanChatTime).inSeconds < 20) {
        return;
      }
      final bot = _aiBots[Random().nextInt(_aiBots.length)];
      final msg = _politeReplies[Random().nextInt(_politeReplies.length)];
      await dbRef.child('rooms/${widget.roomId}/messages').push().set({
        'senderName': bot['name'],
        'senderGender': bot['gender'],
        'text': msg,
        'isBot': true,
        'timestamp': ServerValue.timestamp,
      });
    });
  }

  Future<void> _toggleSeat(int index, Map? currentSeat) async {
    final seatRef = dbRef.child('rooms/${widget.roomId}/seats/$index');
    if (currentSeat == null) {
      if (mySeatIndex != null) {
        await dbRef.child('rooms/${widget.roomId}/seats/$mySeatIndex').remove();
      }
      await seatRef.set({
        'uid': widget.user.uid,
        'name': widget.userData['name'] ?? 'User',
        'gender': widget.userData['gender'] ?? 'Female',
        'muted': isMuted,
        'isBot': false,
      });
      setState(() => mySeatIndex = index);
    } else if (currentSeat['uid'] == widget.user.uid) {
      await seatRef.remove();
      setState(() => mySeatIndex = null);
    }
  }

  Future<void> _sendMessage() async {
    final text = chatCtrl.text.trim();
    if (text.isEmpty) return;
    chatCtrl.clear();
    _lastHumanChatTime = DateTime.now();
    await dbRef.child('rooms/${widget.roomId}/messages').push().set({
      'uid': widget.user.uid,
      'senderName': widget.userData['name'] ?? 'User',
      'senderGender': widget.userData['gender'] ?? 'Female',
      'text': text,
      'isBot': false,
      'timestamp': ServerValue.timestamp,
    });
  }

  void _triggerEmoji(String emoji) {
    setState(() => floatingReaction = emoji);
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) setState(() => floatingReaction = null);
    });
  }

  void _openGiftDrawer() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF181336),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('🎁 Send Gift to Host',
                    style:
                        TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
                Text('🪙 ${widget.userData['coins'] ?? 0} Coins',
                    style: const TextStyle(
                        color: Colors.amber, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 14),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.05,
              ),
              itemCount: _gifts.length,
              itemBuilder: (context, idx) {
                final g = _gifts[idx];
                return InkWell(
                  onTap: () async {
                    final cost = g['coins'] as int;
                    final userCoinsRef =
                        dbRef.child('users/${widget.user.uid}/coins');
                    final snap = await userCoinsRef.get();
                    final currentCoins = (snap.value as int?) ?? 0;
                    if (currentCoins < cost) {
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Coins कम हैं! Me -> Wallet से रिचार्ज करें।')),
                        );
                      }
                      return;
                    }
                    await userCoinsRef.set(currentCoins - cost);
                    if (widget.hostUid.isNotEmpty) {
                      final hostDiamondRef =
                          dbRef.child('users/${widget.hostUid}/diamonds');
                      final hSnap = await hostDiamondRef.get();
                      final curDiamonds = (hSnap.value as int?) ?? 0;
                      await hostDiamondRef.set(curDiamonds + cost);
                    }
                    await dbRef
                        .child('rooms/${widget.roomId}/messages')
                        .push()
                        .set({
                      'senderName': widget.userData['name'] ?? 'User',
                      'senderGender': widget.userData['gender'] ?? 'Female',
                      'text':
                          'ने ${widget.hostName} को ${g['emoji']} ${g['name']} ($cost Coins) भेजा!',
                      'isGift': true,
                      'timestamp': ServerValue.timestamp,
                    });
                    _triggerEmoji(g['emoji'] as String);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFF251E4D),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(g['emoji'] as String,
                            style: const TextStyle(fontSize: 30)),
                        const SizedBox(height: 4),
                        Text(g['name'] as String,
                            style: const TextStyle(
                                fontSize: 12, fontWeight: FontWeight.bold)),
                        Text('🪙 ${g['coins']}',
                            style: const TextStyle(
                                fontSize: 11, color: Colors.amber)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _aiTimer?.cancel();
    if (mySeatIndex != null) {
      dbRef.child('rooms/${widget.roomId}/seats/$mySeatIndex').remove();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hostFemale = widget.hostGender == 'Female';
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.roomTitle),
        backgroundColor: const Color(0xFF181336),
        actions: [
          IconButton(
            icon: Icon(isMuted ? Icons.mic_off : Icons.mic,
                color: isMuted ? Colors.redAccent : Colors.greenAccent),
            onPressed: () => setState(() => isMuted = !isMuted),
          ),
        ],
      ),
      body: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 12, bottom: 6),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                            colors: [Colors.amber, Color(0xFFFF2E93)]),
                      ),
                      child: CircleAvatar(
                        radius: 28,
                        backgroundColor: hostFemale
                            ? const Color(0xFFFF2E93)
                            : const Color(0xFF4B39EF),
                        child: Icon(hostFemale ? Icons.female : Icons.male,
                            size: 30, color: Colors.white),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text('👑 ${widget.hostName} (Host)',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.amber,
                            fontSize: 13)),
                  ],
                ),
              ),
              StreamBuilder<DatabaseEvent>(
                stream: dbRef.child('rooms/${widget.roomId}/seats').onValue,
                builder: (context, snap) {
                  final raw = snap.data?.snapshot.value as Map?;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 8),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: 8,
                    itemBuilder: (context, idx) {
                      final seat = raw != null && raw['$idx'] != null
                          ? Map<String, dynamic>.from(raw['$idx'] as Map)
                          : null;
                      final occupied = seat != null;
                      final isFemale = seat?['gender'] == 'Female';
                      return GestureDetector(
                        onTap: () => _toggleSeat(idx, seat),
                        child: Column(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: occupied
                                      ? const Color(0xFFFF2E93)
                                      : Colors.white24,
                                  width: 2,
                                ),
                              ),
                              child: CircleAvatar(
                                radius: 24,
                                backgroundColor: occupied
                                    ? (isFemale
                                        ? const Color(0xFFFF2E93)
                                        : const Color(0xFF4B39EF))
                                    : const Color(0xFF181336),
                                child: Icon(
                                  occupied ? Icons.mic : Icons.add,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              occupied
                                  ? (seat['name'] ?? 'User')
                                  : 'Seat ${idx + 1}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11),
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
              const Divider(height: 1, color: Colors.white24),
              Expanded(
                child: StreamBuilder<DatabaseEvent>(
                  stream: dbRef
                      .child('rooms/${widget.roomId}/messages')
                      .limitToLast(40)
                      .onValue,
                  builder: (context, snap) {
                    final raw = snap.data?.snapshot.value as Map?;
                    if (raw == null) {
                      return const Center(
                        child: Text('चैट शुरू करने के लिए नीचे मैसेज लिखें...'),
                      );
                    }
                    final msgs = raw.values
                        .map((e) => Map<String, dynamic>.from(e as Map))
                        .toList()
                      ..sort((a, b) => (a['timestamp'] ?? 0)
                          .compareTo(b['timestamp'] ?? 0));

                    return ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: msgs.length,
                      itemBuilder: (context, idx) {
                        final m = msgs[idx];
                        final isFemale = m['senderGender'] == 'Female';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: m['isGift'] == true
                                ? const LinearGradient(colors: [
                                    Color(0xFF4B39EF),
                                    Color(0xFFFF2E93)
                                  ])
                                : null,
                            color: m['isGift'] == true
                                ? null
                                : const Color(0xFF181336),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: RichText(
                            text: TextSpan(
                              children: [
                                TextSpan(
                                  text: '${m['senderName']}: ',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: isFemale
                                        ? const Color(0xFFFF80AB)
                                        : const Color(0xFF82B1FF),
                                  ),
                                ),
                                TextSpan(
                                  text: m['text'] ?? '',
                                  style: const TextStyle(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.all(10),
                color: const Color(0xFF181336),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: chatCtrl,
                        decoration: const InputDecoration(
                          hintText: 'कुछ लिखें...',
                          isDense: true,
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.send, color: Color(0xFF4B39EF)),
                      onPressed: _sendMessage,
                    ),
                    IconButton(
                      icon: const Icon(Icons.emoji_emotions,
                          color: Colors.amberAccent),
                      onPressed: () => _triggerEmoji('❤️🔥🎉'),
                    ),
                    GestureDetector(
                      onTap: _openGiftDrawer,
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [Color(0xFFFF2E93), Colors.amber],
                          ),
                        ),
                        child: const Icon(Icons.card_giftcard,
                            color: Colors.white, size: 22),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (floatingReaction != null)
            Center(
              child: Text(
                floatingReaction!,
                style: const TextStyle(fontSize: 72),
              ),
            ),
        ],
      ),
    );
  }
}
class MomentsTab extends StatefulWidget {
  final User user;
  final Map<String, dynamic> userData;
  const MomentsTab({super.key, required this.user, required this.userData});

  @override
  State<MomentsTab> createState() => _MomentsTabState();
}

class _MomentsTabState extends State<MomentsTab> {
  final TextEditingController postCtrl = TextEditingController();
  String selectedTag = '#Shayari';
  final List<String> tags = ['#Shayari', '#Friendship', '#Music', '#Mood'];

  Future<void> _publishPost() async {
    final text = postCtrl.text.trim();
    if (text.isEmpty) return;
    postCtrl.clear();
    await dbRef.child('moments').push().set({
      'uid': widget.user.uid,
      'author': widget.userData['name'] ?? 'User',
      'gender': widget.userData['gender'] ?? 'Female',
      'language': widget.userData['language'] ?? 'Hindi (हिंदी)',
      'tag': selectedTag,
      'text': text,
      'likes': 0,
      'timestamp': ServerValue.timestamp,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Moments • Square'),
        backgroundColor: const Color(0xFF181336),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: postCtrl,
                    decoration: InputDecoration(
                      hintText: 'अपनी शायरी या विचार लिखें...',
                      filled: true,
                      fillColor: const Color(0xFF181336),
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFFF2E93),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 16),
                  ),
                  onPressed: _publishPost,
                  child: const Text('पोस्ट',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 36,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: tags
                  .map((t) => Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(t),
                          selected: selectedTag == t,
                          selectedColor: const Color(0xFF4B39EF),
                          onSelected: (_) => setState(() => selectedTag = t),
                        ),
                      ))
                  .toList(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: StreamBuilder<DatabaseEvent>(
              stream: dbRef.child('moments').limitToLast(40).onValue,
              builder: (context, snap) {
                final raw = snap.data?.snapshot.value as Map?;
                if (raw == null) {
                  return const Center(
                      child: Text('अभी कोई पोस्ट नहीं है। पहली पोस्ट करें!'));
                }
                final posts = raw.entries
                    .map((e) => {
                          'key': e.key,
                          ...Map<String, dynamic>.from(e.value as Map),
                        })
                    .toList()
                  ..sort((a, b) =>
                      (b['timestamp'] ?? 0).compareTo(a['timestamp'] ?? 0));

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: posts.length,
                  itemBuilder: (context, idx) {
                    final p = posts[idx];
                    final isFemale = p['gender'] == 'Female';
                    return Card(
                      color: const Color(0xFF181336),
                      margin: const EdgeInsets.only(bottom: 10),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 18,
                                  backgroundColor: isFemale
                                      ? const Color(0xFFFF2E93)
                                      : const Color(0xFF4B39EF),
                                  child: Icon(
                                    isFemale ? Icons.female : Icons.male,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(p['author'] ?? 'User',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold)),
                                    Text(p['tag'] ?? '#Toki',
                                        style: const TextStyle(
                                            color: Color(0xFFFF80AB),
                                            fontSize: 11)),
                                  ],
                                ),
                                const Spacer(),
                                Chip(
                                  label: Text(
                                    p['language'] ?? 'Hindi (हिंदी)',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  backgroundColor: const Color(0xFF4B39EF)
                                      .withValues(alpha: 0.35),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(p['text'] ?? '',
                                style: const TextStyle(fontSize: 15)),
                            const SizedBox(height: 10),
                            InkWell(
                              onTap: () {
                                final currentLikes = (p['likes'] as int?) ?? 0;
                                dbRef
                                    .child('moments/${p['key']}/likes')
                                    .set(currentLikes + 1);
                              },
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.favorite,
                                      color: Colors.pinkAccent, size: 20),
                                  const SizedBox(width: 5),
                                  Text('${p['likes'] ?? 0} Likes'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
class MessagesTab extends StatelessWidget {
  final User user;
  final Map<String, dynamic> userData;
  const MessagesTab({super.key, required this.user, required this.userData});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Messages • Inbox'),
        backgroundColor: const Color(0xFF181336),
      ),
      body: Column(
        children: [
          Container(
            margin: const EdgeInsets.all(12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF181336),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              children: [
                CircleAvatar(
                  backgroundColor: Color(0xFF4B39EF),
                  child: Icon(Icons.notifications_active, color: Colors.white),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Toki Official System',
                          style: TextStyle(fontWeight: FontWeight.bold)),
                      Text('किसी भी यूज़र पर टैप करके सीधे प्राइवेट चैट करें!',
                          style:
                              TextStyle(color: Colors.white60, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<DatabaseEvent>(
              stream: dbRef.child('users').onValue,
              builder: (context, snap) {
                final raw = snap.data?.snapshot.value as Map?;
                if (raw == null) {
                  return const Center(child: Text('कोई यूज़र उपलब्ध नहीं है'));
                }
                final allUsers = raw.values
                    .map((e) => Map<String, dynamic>.from(e as Map))
                    .where((u) => u['uid'] != user.uid && u['name'] != null)
                    .toList();

                if (allUsers.isEmpty) {
                  return const Center(
                    child: Text('अभी अन्य यूज़र्स जुड़ रहे हैं...'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: allUsers.length,
                  itemBuilder: (context, idx) {
                    final peer = allUsers[idx];
                    final isFemale = peer['gender'] == 'Female';
                    return Card(
                      color: const Color(0xFF181336),
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: isFemale
                              ? const Color(0xFFFF2E93)
                              : const Color(0xFF4B39EF),
                          child: Icon(isFemale ? Icons.female : Icons.male,
                              color: Colors.white),
                        ),
                        title: Text(peer['name'] ?? 'User',
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(
                            'ID: ${peer['tokiId'] ?? ''} • ${peer['language'] ?? 'Hindi'}',
                            style: const TextStyle(
                                color: Colors.white60, fontSize: 12)),
                        trailing: const Icon(Icons.chat,
                            color: Color(0xFFFF2E93)),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => DirectChatScreen(
                                currentUser: user,
                                currentUserData: userData,
                                peerUid: peer['uid'],
                                peerName: peer['name'] ?? 'User',
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class DirectChatScreen extends StatefulWidget {
  final User currentUser;
  final Map<String, dynamic> currentUserData;
  final String peerUid;
  final String peerName;

  const DirectChatScreen({
    super.key,
    required this.currentUser,
    required this.currentUserData,
    required this.peerUid,
    required this.peerName,
  });

  @override
  State<DirectChatScreen> createState() => _DirectChatScreenState();
}

class _DirectChatScreenState extends State<DirectChatScreen> {
  final TextEditingController msgCtrl = TextEditingController();

  String get chatId {
    final ids = [widget.currentUser.uid, widget.peerUid]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  Future<void> _sendDirectMsg() async {
    final text = msgCtrl.text.trim();
    if (text.isEmpty) return;
    msgCtrl.clear();
    await dbRef.child('private_chats/$chatId').push().set({
      'senderUid': widget.currentUser.uid,
      'senderName': widget.currentUserData['name'] ?? 'User',
      'text': text,
      'timestamp': ServerValue.timestamp,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.peerName),
        backgroundColor: const Color(0xFF181336),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<DatabaseEvent>(
              stream: dbRef.child('private_chats/$chatId').onValue,
              builder: (context, snap) {
                final raw = snap.data?.snapshot.value as Map?;
                if (raw == null) {
                  return Center(
                      child: Text('${widget.peerName} को पहला मैसेज भेजें!'));
                }
                final msgs = raw.values
                    .map((e) => Map<String, dynamic>.from(e as Map))
                    .toList()
                  ..sort((a, b) =>
                      (a['timestamp'] ?? 0).compareTo(b['timestamp'] ?? 0));

                return ListView.builder(
                  padding: const EdgeInsets.all(14),
                  itemCount: msgs.length,
                  itemBuilder: (context, idx) {
                    final m = msgs[idx];
                    final isMe = m['senderUid'] == widget.currentUser.uid;
                    return Align(
                      alignment:
                          isMe ? Alignment.centerRight : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: isMe
                              ? const Color(0xFF4B39EF)
                              : const Color(0xFF181336),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(m['text'] ?? '',
                            style: const TextStyle(color: Colors.white)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            color: const Color(0xFF181336),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: msgCtrl,
                    decoration: const InputDecoration(
                      hintText: 'प्राइवेट मैसेज लिखें...',
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Color(0xFFFF2E93)),
                  onPressed: _sendDirectMsg,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
class MeProfileTab extends StatelessWidget {
  final User user;
  final Map<String, dynamic> userData;
  const MeProfileTab({super.key, required this.user, required this.userData});

  void _pickLanguage(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF181336),
      builder: (ctx) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text('अपनी भाषा चुनें (Select Language)',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ..._EmailLoginScreenState.kLanguages.map(
            (lang) => ListTile(
              leading: const Icon(Icons.language, color: Color(0xFF4B39EF)),
              title: Text(lang),
              trailing: userData['language'] == lang
                  ? const Icon(Icons.check_circle, color: Colors.greenAccent)
                  : null,
              onTap: () async {
                await dbRef.child('users/${user.uid}/language').set(lang);
                if (ctx.mounted) Navigator.pop(ctx);
              },
            ),
          ),
        ],
      ),
    );
  }

  void _openVipOrStore(BuildContext context, String title, String subtitle) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF181336),
        title: Text(title),
        content: Text(subtitle),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('ठीक है', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isFemale = userData['gender'] == 'Female';
    final currentLang = userData['language'] ?? 'Hindi (हिंदी)';
    final tokiId = '${userData['tokiId'] ?? ''}';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Me • Profile'),
        backgroundColor: const Color(0xFF181336),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4B39EF), Color(0xFFFF2E93)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: Colors.white24,
                        child: Icon(
                          isFemale ? Icons.female : Icons.male,
                          size: 38,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              userData['name'] ?? 'User',
                              style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white),
                            ),
                            const SizedBox(height: 4),
                            GestureDetector(
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: tokiId));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text('Toki ID कॉपी हो गया!')),
                                );
                              },
                              child: Text(
                                'ID: $tokiId 📋 • Lv.${userData['level'] ?? 1}',
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _statCol('${userData['following'] ?? 0}', 'Following'),
                      _statCol('${userData['followers'] ?? 0}', 'Followers'),
                      _statCol('${userData['visitors'] ?? 1}', 'Visitors'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            WalletScreen(user: user, userData: userData),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF181336),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          const Text('🪙 Coins (Recharge)',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text('${userData['coins'] ?? 0}',
                              style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.amber)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GestureDetector(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            WalletScreen(user: user, userData: userData),
                      ),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF181336),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        children: [
                          const Text('💎 Diamonds (Gifts)',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 12)),
                          const SizedBox(height: 4),
                          Text('${userData['diamonds'] ?? 0}',
                              style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.cyanAccent)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Card(
              color: const Color(0xFF181336),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.account_balance_wallet,
                        color: Colors.amber),
                    title: const Text('Wallet (UPI Recharge & Exchange)'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 15),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            WalletScreen(user: user, userData: userData),
                      ),
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.workspace_premium,
                        color: Color(0xFFFF2E93)),
                    title: const Text('VIP Center & Badges'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 15),
                    onTap: () => _openVipOrStore(
                      context,
                      '👑 Toki VIP Center',
                      'VIP सदस्यों को स्पेशल गोल्डन नेम बैज, रूम एंट्री इफ़ेक्ट और 20% एक्स्ट्रा कॉइन्स मिलते हैं!',
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.storefront,
                        color: Colors.cyanAccent),
                    title: const Text('Store (Avatar Frames & Cars)'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 15),
                    onTap: () => _openVipOrStore(
                      context,
                      '🛍️ Toki Item Store',
                      'यहाँ से आप अपने अवतार के लिए Royal Crown Frame और Entry Car अनलॉक कर सकते हैं।',
                    ),
                  ),
                  ListTile(
                    leading: const Icon(Icons.translate,
                        color: Colors.greenAccent),
                    title: const Text('ऐप की भाषा (अपनी भाषा)'),
                    subtitle: Text(currentLang),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 15),
                    onTap: () => _pickLanguage(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                style:
                    ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                onPressed: () => FirebaseAuth.instance.signOut(),
                icon: const Icon(Icons.logout, color: Colors.white),
                label: const Text('लॉगआउट करें',
                    style: TextStyle(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCol(String val, String label) {
    return Column(
      children: [
        Text(val,
            style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white)),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }
}

class WalletScreen extends StatelessWidget {
  final User user;
  final Map<String, dynamic> userData;
  const WalletScreen({super.key, required this.user, required this.userData});

  static const String kOwnerUpiId = 'YOUR_UPI_ID@upi';

  void _openUpiPaymentDialog(BuildContext context, int coins, int priceInr) {
    final utrCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF181336),
        title: Text('$coins Coins (₹$priceInr)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child:
                  const Icon(Icons.qr_code_2, size: 110, color: Colors.black),
            ),
            const SizedBox(height: 10),
            SelectableText(
              'UPI ID: $kOwnerUpiId',
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.amber),
            ),
            const SizedBox(height: 8),
            const Text(
              'ऊपर दिए UPI ID पर ₹ पे करें और 12-अंकों का UTR नंबर नीचे डालें। वेरिफाई होते ही आपके कॉइन्स जुड़ जाएंगे:',
              style: TextStyle(fontSize: 12, color: Colors.white70),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            TextField(
              controller: utrCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: '12-अंकों का UTR / ट्रांजेक्शन ID',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('रद्द करें'),
          ),
          ElevatedButton(
            onPressed: () async {
              final utr = utrCtrl.text.trim();
              if (utr.length < 8) return;
              await dbRef.child('payment_requests').push().set({
                'uid': user.uid,
                'name': userData['name'] ?? 'User',
                'coins': coins,
                'amountInr': priceInr,
                'utr': utr,
                'status': 'pending',
                'timestamp': ServerValue.timestamp,
              });
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                        'पेमेंट रिक्वेस्ट दर्ज हो गई है! वेरिफाई होते ही कॉइन्स जुड़ जाएंगे।'),
                  ),
                );
              }
            },
            child: const Text('UTR सबमिट करें',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Future<void> _exchangeDiamondsToCoins(BuildContext context) async {
    final userRef = dbRef.child('users/${user.uid}');
    final snap = await userRef.get();
    final map = Map<String, dynamic>.from((snap.value as Map?) ?? {});
    final diamonds = (map['diamonds'] as int?) ?? 0;
    final coins = (map['coins'] as int?) ?? 0;
    if (diamonds < 10) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('एक्सचेंज के लिए कम से कम 10 Diamonds चाहिए!')),
        );
      }
      return;
    }
    await userRef.update({
      'diamonds': 0,
      'coins': coins + diamonds,
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text('$diamonds Diamonds सफलतापूर्वक Coins में बदल गए!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final packs = [
      {'coins': 100, 'price': 20},
      {'coins': 550, 'price': 99},
      {'coins': 1200, 'price': 199},
      {'coins': 3200, 'price': 499},
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Toki Wallet • Coins & Diamonds'),
        backgroundColor: const Color(0xFF181336),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4B39EF), Color(0xFFFF2E93)],
                ),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Column(
                    children: [
                      const Text('Coins Balance',
                          style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 4),
                      Text('🪙 ${userData['coins'] ?? 0}',
                          style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: Colors.white)),
                    ],
                  ),
                  Column(
                    children: [
                      const Text('Diamonds Earned',
                          style: TextStyle(color: Colors.white70)),
                      const SizedBox(height: 4),
                      Text('💎 ${userData['diamonds'] ?? 0}',
                          style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: Colors.cyanAccent)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF181336)),
                onPressed: () => _exchangeDiamondsToCoins(context),
                icon: const Icon(Icons.swap_horiz, color: Colors.cyanAccent),
                label: const Text('Diamonds को Coins में बदलें (1:1)',
                    style: TextStyle(color: Colors.white)),
              ),
            ),
            const SizedBox(height: 16),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'डायरेक्ट UPI से Coins खरीदें:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.35,
                ),
                itemCount: packs.length,
                itemBuilder: (context, idx) {
                  final p = packs[idx];
                  return InkWell(
                    onTap: () =>
                        _openUpiPaymentDialog(context, p['coins']!, p['price']!),
                    child: Card(
                      color: const Color(0xFF181336),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '🪙 ${p['coins']} Coins',
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Chip(
                            label: Text('₹${p['price']} UPI',
                                style: const TextStyle(color: Colors.white)),
                            backgroundColor: const Color(0xFF4B39EF),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
