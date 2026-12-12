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
      RoomsTab(user: widget.user, userData: widget.userData),
      MomentsTab(user: widget.user, userData: widget.userData),
      WalletTab(user: widget.user, userData: widget.userData),
      ProfileTab(user: widget.user, userData: widget.userData),
    ];

    return Scaffold(
      body: pages[_tabIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _tabIndex,
        onTap: (i) => setState(() => _tabIndex = i),
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF1A1535),
        selectedItemColor: const Color(0xFF4B39EF),
        unselectedItemColor: Colors.white54,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.mic), label: 'Rooms'),
          BottomNavigationBarItem(icon: Icon(Icons.explore), label: 'Moments'),
          BottomNavigationBarItem(
              icon: Icon(Icons.account_balance_wallet), label: 'Wallet'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class RoomsTab extends StatefulWidget {
  final User user;
  final Map<String, dynamic> userData;
  const RoomsTab({super.key, required this.user, required this.userData});

  @override
  State<RoomsTab> createState() => _RoomsTabState();
}

class _RoomsTabState extends State<RoomsTab> {
  bool filterByMyLang = false;

  void _createRoomDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final userLang = widget.userData['language'] ?? 'Hindi (हिंदी)';
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1535),
        title: const Text('नया लाइव वॉइस रूम बनाएं'),
        content: TextField(
          controller: titleCtrl,
          decoration: const InputDecoration(
            hintText: 'रूम का नाम लिखें (जैसे: दोस्ती और गपशप)',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('रद्द करें'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4B39EF)),
            onPressed: () async {
              final title = titleCtrl.text.trim();
              if (title.isEmpty) return;
              final newRoom = dbRef.child('rooms').push();
              final roomId = newRoom.key!;
              await newRoom.set({
                'roomId': roomId,
                'title': title,
                'language': userLang,
                'hostUid': widget.user.uid,
                'hostName': widget.userData['name'] ?? 'Host',
                'hostGender': widget.userData['gender'] ?? 'Female',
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
                      user: widget.user,
                      userData: widget.userData,
                    ),
                  ),
                );
              }
            },
            child: const Text('रूम शुरू करें'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final myLang = widget.userData['language'] ?? 'Hindi (हिंदी)';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Toki Lite • Live Rooms'),
        backgroundColor: const Color(0xFF1A1535),
        actions: [
          TextButton(
            onPressed: () => setState(() => filterByMyLang = !filterByMyLang),
            child: Text(
              filterByMyLang ? 'मेरी भाषा' : 'सभी भाषाएं',
              style: const TextStyle(color: Colors.amber),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.add_circle,
                color: Color(0xFFE91E63), size: 30),
            onPressed: () => _createRoomDialog(context),
          ),
        ],
      ),
      body: StreamBuilder<DatabaseEvent>(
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
                  const Icon(Icons.mic_none, size: 64, color: Colors.white38),
                  const SizedBox(height: 12),
                  const Text('अभी कोई लाइव रूम चालू नहीं है'),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF4B39EF),
                    ),
                    onPressed: () => _createRoomDialog(context),
                    icon: const Icon(Icons.add),
                    label: const Text('पहला लाइव रूम बनाएं'),
                  ),
                ],
              ),
            );
          }

          final roomsMap = Map<String, dynamic>.from(val as Map);
          var rooms = roomsMap.values
              .map((e) => Map<String, dynamic>.from(e as Map))
              .toList();

          if (filterByMyLang) {
            rooms = rooms
                .where((r) => (r['language'] ?? 'Hindi (हिंदी)') == myLang)
                .toList();
          }

          return ListView.builder(
            padding: const EdgeInsets.all(14),
            itemCount: rooms.length,
            itemBuilder: (context, idx) {
              final r = rooms[idx];
              final isFemale = r['hostGender'] == 'Female';
              return Card(
                color: const Color(0xFF1A1535),
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: CircleAvatar(
                    radius: 26,
                    backgroundColor: isFemale
                        ? const Color(0xFFE91E63)
                        : const Color(0xFF4B39EF),
                    child: Icon(
                      isFemale ? Icons.female : Icons.male,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                  title: Text(
                    r['title'] ?? 'Live Room',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  subtitle: Text(
                    'Host: ${r['hostName']} • ${r['language'] ?? 'Hindi'}',
                    style: const TextStyle(color: Colors.white60),
                  ),
                  trailing: const Chip(
                    label: Text('LIVE',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    backgroundColor: Color(0xFF4B39EF),
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => VoiceRoomScreen(
                          roomId: r['roomId'],
                          roomTitle: r['title'] ?? 'Live Room',
                          user: widget.user,
                          userData: widget.userData,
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
    );
  }
}
class VoiceRoomScreen extends StatefulWidget {
  final String roomId;
  final String roomTitle;
  final User user;
  final Map<String, dynamic> userData;

  const VoiceRoomScreen({
    super.key,
    required this.roomId,
    required this.roomTitle,
    required this.user,
    required this.userData,
  });

  @override
  State<VoiceRoomScreen> createState() => _VoiceRoomScreenState();
}

class _VoiceRoomScreenState extends State<VoiceRoomScreen> {
  RtcEngine? _engine;
  bool micMuted = true;
  int? mySeatIndex;
  final TextEditingController chatCtrl = TextEditingController();
  Timer? _aiTimer;
  DateTime _lastHumanChatTime =
      DateTime.now().subtract(const Duration(minutes: 5));

  final List> _aiBots = [
    {'name': 'Aarohi', 'gender': 'Female'},
    {'name': 'Ananya', 'gender': 'Female'},
    {'name': 'Riya', 'gender': 'Female'},
    {'name': 'Kabir', 'gender': 'Male'},
    {'name': 'Rohan', 'gender': 'Male'},
  ];

  final List<String> _politeReplies = [
    'नमस्ते! Toki Lite लाइव रूम में आपका स्वागत है।',
    'कैसे हैं आप? आज का दिन कैसा रहा?',
    'ऊपर खाली सीट पर टैप करके आप भी माइक पर बात कर सकते हैं।',
    'यहाँ सभी से प्यार और सम्मान से बात करें!',
  ];

  @override
  void initState() {
    super.initState();
    _initAgora();
    _startSmartAiAssistant();
  }

  Future<void> _initAgora() async {
    await Permission.microphone.request();
    if (kAgoraAppId == 'YOUR_AGORA_APP_ID' || kAgoraAppId.isEmpty) return;
    _engine = createAgoraRtcEngine();
    await _engine!.initialize(const RtcEngineContext(appId: kAgoraAppId));
    await _engine!.enableAudio();
    await _engine!
        .setChannelProfile(ChannelProfileType.channelProfileLiveBroadcasting);
    await _engine!.setClientRole(role: ClientRoleType.clientRoleAudience);
    await _engine!.joinChannel(
      token: '',
      channelId: widget.roomId,
      uid: 0,
      options: const ChannelMediaOptions(),
    );
  }

  void _startSmartAiAssistant() {
    _aiTimer = Timer.periodic(const Duration(seconds: 25), (timer) async {
      final usersSnap = await dbRef.child('users').get();
      if (usersSnap.children.length >= 500) {
        timer.cancel();
        return;
      }

      final seatsSnap = await dbRef.child('rooms/${widget.roomId}/seats').get();
      int activeHumansOnSeats = 0;
      for (final child in seatsSnap.children) {
        final seatVal = child.value as Map?;
        if (seatVal != null && seatVal['isBot'] != true) {
          activeHumansOnSeats++;
        }
      }
      if (activeHumansOnSeats >= 2 ||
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
        'muted': false,
        'isBot': false,
      });
      setState(() {
        mySeatIndex = index;
        micMuted = false;
      });
      await _engine?.setClientRole(role: ClientRoleType.clientRoleBroadcaster);
      await _engine?.muteLocalAudioStream(false);
    } else if (currentSeat['uid'] == widget.user.uid) {
      await seatRef.remove();
      setState(() {
        mySeatIndex = null;
        micMuted = true;
      });
      await _engine?.setClientRole(role: ClientRoleType.clientRoleAudience);
      await _engine?.muteLocalAudioStream(true);
    }
  }

  Future<void> _toggleMute() async {
    if (mySeatIndex == null) return;
    final nextMute = !micMuted;
    setState(() => micMuted = nextMute);
    await dbRef
        .child('rooms/${widget.roomId}/seats/$mySeatIndex/muted')
        .set(nextMute);
    await _engine?.muteLocalAudioStream(nextMute);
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

  Future<void> _sendGift() async {
    final userRef = dbRef.child('users/${widget.user.uid}/coins');
    final snap = await userRef.get();
    final coins = (snap.value as int?) ?? 0;
    if (coins < 10) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('कम से कम 10 Coins चाहिए! Wallet से रिचार्ज करें।')),
      );
      return;
    }
    await userRef.set(coins - 10);
    await dbRef.child('rooms/${widget.roomId}/messages').push().set({
      'senderName': widget.userData['name'] ?? 'User',
      'senderGender': widget.userData['gender'] ?? 'Female',
      'text': 'ने रूम में एक प्यारा 🌹 Rose Gift (10 Coins) भेजा!',
      'isGift': true,
      'timestamp': ServerValue.timestamp,
    });
  }

  @override
  void dispose() {
    _aiTimer?.cancel();
    if (mySeatIndex != null) {
      dbRef.child('rooms/${widget.roomId}/seats/$mySeatIndex').remove();
    }
    _engine?.leaveChannel();
    _engine?.release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.roomTitle),
        backgroundColor: const Color(0xFF1A1535),
      ),
      body: Column(
        children: [
          StreamBuilder<DatabaseEvent>(
            stream: dbRef.child('rooms/${widget.roomId}/seats').onValue,
            builder: (context, snap) {
              final raw = snap.data?.snapshot.value as Map?;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.all(14),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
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
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: occupied
                              ? (isFemale
                                  ? const Color(0xFFE91E63)
                                  : const Color(0xFF4B39EF))
                              : const Color(0xFF1A1535),
                          child: Icon(
                            occupied
                                ? (seat['muted'] == true
                                    ? Icons.mic_off
                                    : Icons.mic)
                                : Icons.event_seat,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          occupied ? (seat['name'] ?? 'User') : 'Seat ${idx + 1}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12),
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
                  ..sort((a, b) =>
                      (a['timestamp'] ?? 0).compareTo(b['timestamp'] ?? 0));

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
                        color: m['isGift'] == true
                            ? const Color(0xFF4B39EF).withValues(alpha: 0.35)
                            : const Color(0xFF1A1535),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text: '${m['senderName']}: ',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: isFemale
                                    ? const Color(0xFFFF4081)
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
            color: const Color(0xFF1A1535),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(
                    micMuted ? Icons.mic_off : Icons.mic,
                    color: micMuted ? Colors.redAccent : Colors.greenAccent,
                  ),
                  onPressed: _toggleMute,
                ),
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
                  icon: const Icon(Icons.card_giftcard, color: Colors.amber),
                  onPressed: _sendGift,
                ),
              ],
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

  Future<void> _publishPost() async {
    final text = postCtrl.text.trim();
    if (text.isEmpty) return;
    postCtrl.clear();
    await dbRef.child('moments').push().set({
      'uid': widget.user.uid,
      'author': widget.userData['name'] ?? 'User',
      'gender': widget.userData['gender'] ?? 'Female',
      'language': widget.userData['language'] ?? 'Hindi (हिंदी)',
      'text': text,
      'likes': 0,
      'timestamp': ServerValue.timestamp,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Moments • अपनी भाषा'),
        backgroundColor: const Color(0xFF1A1535),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: postCtrl,
                    decoration: const InputDecoration(
                      hintText: 'अपनी भाषा में कुछ लिखें...',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4B39EF),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 16),
                  ),
                  onPressed: _publishPost,
                  child: const Text('पोस्ट'),
                ),
              ],
            ),
          ),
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
                      color: const Color(0xFF1A1535),
                      margin: const EdgeInsets.only(bottom: 10),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 16,
                                  backgroundColor: isFemale
                                      ? const Color(0xFFE91E63)
                                      : const Color(0xFF4B39EF),
                                  child: Icon(
                                    isFemale ? Icons.female : Icons.male,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  p['author'] ?? 'User',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold),
                                ),
                                const Spacer(),
                                Chip(
                                  label: Text(
                                    p['language'] ?? 'Hindi (हिंदी)',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  backgroundColor: const Color(0xFF4B39EF)
                                      .withValues(alpha: 0.3),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(p['text'] ?? '',
                                style: const TextStyle(fontSize: 15)),
                            const SizedBox(height: 8),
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
                                  const SizedBox(width: 4),
                                  Text('${p['likes'] ?? 0}'),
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
class WalletTab extends StatelessWidget {
  final User user;
  final Map<String, dynamic> userData;
  const WalletTab({super.key, required this.user, required this.userData});

  static const String kOwnerUpiId = 'YOUR_UPI_ID@upi';

  void _openUpiPaymentDialog(BuildContext context, int coins, int priceInr) {
    final utrCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1A1535),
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
                  const Icon(Icons.qr_code_2, size: 120, color: Colors.black),
            ),
            const SizedBox(height: 10),
            SelectableText(
              'UPI ID: $kOwnerUpiId',
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: Colors.amber),
            ),
            const SizedBox(height: 8),
            const Text(
              'ऊपर दिए UPI ID पर ₹ पे करें और 12-अंकों का UTR नंबर नीचे डालें:',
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
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4B39EF)),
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
                        'पेमेंट रिक्वेस्ट भेज दी गई है! वेरिफाई होते ही कॉइन्स जुड़ जाएंगे।'),
                  ),
                );
              }
            },
            child: const Text('UTR सबमिट करें'),
          ),
        ],
      ),
    );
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
        title: const Text('कॉइन वॉलेट और VIP स्टोर'),
        backgroundColor: const Color(0xFF1A1535),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF4B39EF), Color(0xFFE91E63)],
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Text('उपलब्ध बैलेंस',
                      style: TextStyle(color: Colors.white70)),
                  const SizedBox(height: 6),
                  Text(
                    '🪙 ${userData['coins'] ?? 0} Coins',
                    style: const TextStyle(
                        fontSize: 32, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'डायरेक्ट UPI से कॉइन्स खरीदें:',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 12),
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
                      color: const Color(0xFF1A1535),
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
                            label: Text('₹${p['price']} UPI'),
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

class ProfileTab extends StatelessWidget {
  final User user;
  final Map<String, dynamic> userData;
  const ProfileTab({super.key, required this.user, required this.userData});

  void _pickLanguage(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1A1535),
      builder: (ctx) => ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'अपनी भाषा चुनें (Select Language)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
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

  @override
  Widget build(BuildContext context) {
    final isFemale = userData['gender'] == 'Female';
    final currentLang = userData['language'] ?? 'Hindi (हिंदी)';

    return Scaffold(
      appBar: AppBar(
        title: const Text('मेरी प्रोफ़ाइल'),
        backgroundColor: const Color(0xFF1A1535),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            CircleAvatar(
              radius: 44,
              backgroundColor: isFemale
                  ? const Color(0xFFE91E63)
                  : const Color(0xFF4B39EF),
              child: Icon(
                isFemale ? Icons.female : Icons.male,
                size: 46,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              userData['name'] ?? 'User',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Toki ID: ${userData['tokiId'] ?? ''} • ${userData['gender'] ?? ''}',
              style: const TextStyle(color: Colors.white60),
            ),
            const SizedBox(height: 24),
            Card(
              color: const Color(0xFF1A1535),
              child: ListTile(
                leading: const Icon(Icons.translate, color: Color(0xFF4B39EF)),
                title: const Text('ऐप की भाषा (अपनी भाषा)'),
                subtitle: Text(currentLang),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () => _pickLanguage(context),
              ),
            ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                style:
                    ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
                onPressed: () => FirebaseAuth.instance.signOut(),
                icon: const Icon(Icons.logout),
                label: const Text('लॉगआउट करें'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
