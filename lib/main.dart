import 'package:flutter/material.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
        scaffoldBackgroundColor: const Color(0xFF121024),
        primaryColor: const Color(0xFF4B39EF),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF4B39EF),
          secondary: Color(0xFFFFB800),
          surface: Color(0xFF1E1B38),
        ),
      ),
      home: const MainNavigationScreen(),
    );
  }
}

// गाली-गलौज रोकने के लिए टेक्स्ट फ़िल्टर
String filterAbusiveText(String input) {
  final bannedWords = ['gali', 'abuse', 'badword', 'pagal', 'idiot'];
  String clean = input;
  for (final word in bannedWords) {
    clean = clean.replaceAll(RegExp(word, caseSensitive: false), '***');
  }
  return clean;
}
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;
  int _diamonds = 1250;
  String _userName = 'Toki Star';

  void _spendDiamonds(int amount) {
    if (_diamonds >= amount) {
      setState(() => _diamonds -= amount);
    }
  }

  void _updateUserName(String newName) {
    if (newName.trim().isNotEmpty) {
      setState(() => _userName = newName.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomeTab(),
      const MomentsTab(),
      RoomsTab(diamonds: _diamonds, onSendGift: _spendDiamonds),
      const MessagesTab(),
      MeTab(
        userName: _userName,
        diamonds: _diamonds,
        onEditName: _updateUserName,
      ),
    ];

    return Scaffold(
      body: SafeArea(child: pages[_currentIndex]),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF191630),
        selectedItemColor: const Color(0xFFFFB800),
        unselectedItemColor: Colors.white60,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.star), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.explore), label: 'Moments'),
          BottomNavigationBarItem(icon: Icon(Icons.meeting_room), label: 'Rooms'),
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble), label: 'Messages'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Me'),
        ],
      ),
    );
  }
}
// ==================== 1. HOME TAB ====================
class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context) {
    final users = [
      {'name': 'Aarohi Sharma', 'age': '23', 'vip': 'VIP2', 'dist': '2.4 km', 'female': true},
      {'name': 'Rohan Verma', 'age': '25', 'vip': 'VIP1', 'dist': '4.1 km', 'female': false},
      {'name': 'Ananya Singh', 'age': '22', 'vip': 'SVIP', 'dist': '5.8 km', 'female': true},
      {'name': 'Kabir Raj', 'age': '24', 'vip': 'VIP1', 'dist': '8.0 km', 'female': false},
      {'name': 'Priya Patel', 'age': '23', 'vip': 'VIP3', 'dist': '11.2 km', 'female': true},
    ];

    return DefaultTabController(
      length: 3,
      child: Column(
        children: [
          const TabBar(
            isScrollable: true,
            indicatorColor: Color(0xFFFFB800),
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            tabs: [
              Tab(text: 'Recommend'),
              Tab(text: 'New users'),
              Tab(text: 'Featured'),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: _bannerCard(
                    'SoulLink',
                    '8,129 online',
                    const [Color(0xFF4B39EF), Color(0xFF7B61FF)],
                    Icons.notifications_active,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _bannerCard(
                    'Voice Party',
                    '3,813 active',
                    const [Color(0xFFD81B60), Color(0xFFFF5252)],
                    Icons.mic,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: users.length,
              itemBuilder: (context, index) {
                final u = users[index];
                return Card(
                  color: const Color(0xFF1E1B38),
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFF4B39EF),
                      child: Icon(
                        (u['female'] as bool) ? Icons.face_3 : Icons.face,
                        color: Colors.white,
                      ),
                    ),
                    title: Text(u['name'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: (u['female'] as bool) ? Colors.pinkAccent : Colors.blueAccent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('${(u['female'] as bool) ? '♀' : '♂'} ${u['age']}', style: const TextStyle(fontSize: 11)),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFB800),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(u['vip'] as String, style: const TextStyle(fontSize: 11, color: Colors.black, fontWeight: FontWeight.bold)),
                        ),
                        const SizedBox(width: 8),
                        Text(u['dist'] as String, style: const TextStyle(fontSize: 12, color: Colors.white60)),
                      ],
                    ),
                    trailing: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFB800),
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      ),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PrivateChatScreen(peerName: u['name'] as String),
                          ),
                        );
                      },
                      icon: const Icon(Icons.waving_hand, size: 16),
                      label: const Text('Hi', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _bannerCard(String title, String sub, List<Color> colors, IconData icon) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: colors),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(sub, style: const TextStyle(fontSize: 12, color: Colors.white70)),
            ],
          ),
          Icon(icon, size: 28, color: Colors.white),
        ],
      ),
    );
  }
}
// ==================== 2. MOMENTS TAB ====================
class MomentsTab extends StatefulWidget {
  const MomentsTab({super.key});

  @override
  State<MomentsTab> createState() => _MomentsTabState();
}

class _MomentsTabState extends State<MomentsTab> {
    final List> _posts = [
    {'user': 'Aarohi Sharma', 'tag': '# Ek Song Chunen', 'text': 'Raat ki khamoshi aur ek pyara sa lofi song... 🎶'},
    {'user': 'Kabir Raj', 'tag': '# Love', 'text': 'Naye doston ke saath Toki Lite par pehli shaam!'},
  ];

  void _addPostDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1B38),
        title: const Text('Share New Moment'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Apni shayari ya vichar likhen...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4B39EF)),
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                setState(() {
                  _posts.insert(0, {
                    'user': 'Toki Star (You)',
                    'tag': '# New Moment',
                    'text': filterAbusiveText(ctrl.text.trim()),
                  });
                });
              }
              Navigator.pop(ctx);
            },
            child: const Text('Post'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topics = ['# Ek Song Chunen', '# Love', '# Beauty', '# I\'m New', '# Selfie'];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Moments'),
        actions: [
          IconButton(icon: const Icon(Icons.camera_alt, color: Color(0xFFFFB800)), onPressed: _addPostDialog),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          const Text('Hot Topics', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: topics
                .map((t) => Chip(
                      backgroundColor: const Color(0xFF1E1B38),
                      label: Text(t, style: const TextStyle(color: Color(0xFFFFB800))),
                    ))
                .toList(),
          ),
          const SizedBox(height: 16),
          ..._posts.map((p) => Card(
                color: const Color(0xFF1E1B38),
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(p['user']!, style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text(p['tag']!, style: const TextStyle(color: Color(0xFFFFB800), fontSize: 12)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(p['text']!),
                    ],
                  ),
                ),
              )),
        ],
      ),
    );
  }
}
// ==================== 3. ROOMS TAB (8-SEAT LIVE AUDIO) ====================
class RoomsTab extends StatelessWidget {
  final int diamonds;
  final Function(int) onSendGift;

  const RoomsTab({super.key, required this.diamonds, required this.onSendGift});

  @override
  Widget build(BuildContext context) {
    final rooms = [
      {'title': 'Toki Lite Welcome Room', 'tag': 'Official', 'count': '24'},
      {'title': 'Shayari & Lofi Mehfil', 'tag': 'Music', 'count': '18'},
      {'title': 'Dosti aur Cricket Adda', 'tag': 'Chat', 'count': '12'},
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Voice Rooms'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_box, color: Color(0xFFFFB800)),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => LiveAudioRoomScreen(
                    roomTitle: 'My Live Voice Room',
                    diamonds: diamonds,
                    onSendGift: onSendGift,
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF4B39EF), Color(0xFF8E24AA)]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Event Center', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text('Join rooms & win VIP rewards >', style: TextStyle(color: Colors.white70)),
                  ],
                ),
                Icon(Icons.celebration, size: 34, color: Color(0xFFFFB800)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          ...rooms.map((r) => Card(
                color: const Color(0xFF1E1B38),
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFFB800),
                    child: Icon(Icons.headset_mic, color: Colors.black),
                  ),
                  title: Text(r['title']!, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${r['tag']} • ${r['count']} listening'),
                  trailing: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4B39EF)),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => LiveAudioRoomScreen(
                            roomTitle: r['title']!,
                            diamonds: diamonds,
                            onSendGift: onSendGift,
                          ),
                        ),
                      );
                    },
                    child: const Text('Join'),
                  ),
                ),
              )),
        ],
      ),
    );
  }
}

class LiveAudioRoomScreen extends StatefulWidget {
  final String roomTitle;
  final int diamonds;
  final Function(int) onSendGift;

  const LiveAudioRoomScreen({
    super.key,
    required this.roomTitle,
    required this.diamonds,
    required this.onSendGift,
  });

  @override
  State<LiveAudioRoomScreen> createState() => _LiveAudioRoomScreenState();
}

class _LiveAudioRoomScreenState extends State<LiveAudioRoomScreen> {
  bool _micOn = true;
  final List<String?> _seats = ['Host (You)', 'Aarohi (AI)', null, 'Kabir (AI)', null, null, null, null];
  final List<String> _messages = ['System: Welcome to Toki Lite Live Room!'];
  final TextEditingController _msgCtrl = TextEditingController();

  void _sendMessage() {
    if (_msgCtrl.text.trim().isEmpty) return;
    setState(() {
      _messages.add('You: ${filterAbusiveText(_msgCtrl.text.trim())}');
      _msgCtrl.clear();
    });
  }

  void _sendVirtualGift() {
    if (widget.diamonds >= 50) {
      widget.onSendGift(50);
      setState(() {
        _messages.add('🎁 You sent a Golden Crown (50 Diamonds)!');
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not enough diamonds!')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF4B39EF),
        title: Text(widget.roomTitle),
      ),
      body: Column(
        children: [
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.85,
            ),
            itemCount: 8,
            itemBuilder: (context, idx) {
              final occupant = _seats[idx];
              return GestureDetector(
                onTap: () {
                  setState(() {
                    if (occupant == null) {
                      _seats[idx] = 'You (Seat ${idx + 1})';
                    } else if (occupant.startsWith('You')) {
                      _seats[idx] = null;
                    }
                  });
                },
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: occupant != null ? const Color(0xFF4B39EF) : const Color(0xFF1E1B38),
                      child: Icon(
                        occupant != null ? Icons.mic : Icons.add,
                        color: occupant != null ? const Color(0xFFFFB800) : Colors.white54,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      occupant ?? 'Seat ${idx + 1}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11),
                    ),
                  ],
                ),
              );
            },
          ),
          const Divider(color: Colors.white24),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _messages.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(_messages[i], style: const TextStyle(color: Colors.white70)),
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            color: const Color(0xFF191630),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(_micOn ? Icons.mic : Icons.mic_off, color: _micOn ? Colors.greenAccent : Colors.redAccent),
                  onPressed: () => setState(() => _micOn = !_micOn),
                ),
                Expanded(
                  child: TextField(
                    controller: _msgCtrl,
                    decoration: const InputDecoration(
                      hintText: 'Say something nice...',
                      border: InputBorder.none,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.card_giftcard, color: Color(0xFFFFB800)),
                  onPressed: _sendVirtualGift,
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Color(0xFF4B39EF)),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
// ==================== 4. MESSAGES TAB ====================
class MessagesTab extends StatelessWidget {
  const MessagesTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('Messages'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            color: const Color(0xFF1E1B38),
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: Color(0xFF4B39EF),
                child: Icon(Icons.support_agent, color: Colors.white),
              ),
              title: const Text('Toki Official Team'),
              subtitle: const Text('Welcome to Toki Lite! Start chatting safely.'),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const PrivateChatScreen(peerName: 'Toki Official Team'),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class PrivateChatScreen extends StatefulWidget {
  final String peerName;
  const PrivateChatScreen({super.key, required this.peerName});

  @override
  State<PrivateChatScreen> createState() => _PrivateChatScreenState();
}

class _PrivateChatScreenState extends State<PrivateChatScreen> {
  final List<String> _chat = ['Hi! 👋'];
  final TextEditingController _ctrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF4B39EF),
        title: Text(widget.peerName),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _chat.length,
              itemBuilder: (_, i) => Align(
                alignment: i == 0 ? Alignment.centerLeft : Alignment.centerRight,
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: i == 0 ? const Color(0xFF1E1B38) : const Color(0xFF4B39EF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(_chat[i]),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    decoration: const InputDecoration(hintText: 'Type a message...'),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Color(0xFFFFB800)),
                  onPressed: () {
                    if (_ctrl.text.trim().isNotEmpty) {
                      setState(() {
                        _chat.add(filterAbusiveText(_ctrl.text.trim()));
                        _ctrl.clear();
                      });
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
// ==================== 5. ME TAB ====================
class MeTab extends StatelessWidget {
  final String userName;
  final int diamonds;
  final Function(String) onEditName;

  const MeTab({
    super.key,
    required this.userName,
    required this.diamonds,
    required this.onEditName,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: const Color(0xFF4B39EF),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 28,
                      backgroundColor: Color(0xFFFFB800),
                      child: Icon(Icons.person, size: 32, color: Colors.black),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(userName, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const Text('ID: 88273041 • VIP 1', style: TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.white),
                      onPressed: () {
                        final ctrl = TextEditingController(text: userName);
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            backgroundColor: const Color(0xFF1E1B38),
                            title: const Text('Edit Name'),
                            content: TextField(controller: ctrl),
                            actions: [
                              ElevatedButton(
                                onPressed: () {
                                  onEditName(ctrl.text);
                                  Navigator.pop(ctx);
                                },
                                child: const Text('Save'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(children: [Text('14', style: TextStyle(fontWeight: FontWeight.bold)), Text('Following', style: TextStyle(fontSize: 12))]),
                    Column(children: [Text('6', style: TextStyle(fontWeight: FontWeight.bold)), Text('Friends', style: TextStyle(fontSize: 12))]),
                    Column(children: [Text('38', style: TextStyle(fontWeight: FontWeight.bold)), Text('Followers', style: TextStyle(fontSize: 12))]),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          color: const Color(0xFF1E1B38),
          child: ListTile(
            leading: const Icon(Icons.diamond, color: Color(0xFFFFB800), size: 30),
            title: const Text('Diamonds Wallet', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('$diamonds Diamonds available'),
            trailing: ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFFB800), foregroundColor: Colors.black),
              onPressed: () {},
              child: const Text('Recharge'),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Card(
          color: Color(0xFF1E1B38),
          child: Column(
            children: [
              ListTile(leading: Icon(Icons.workspace_premium, color: Color(0xFFFFB800)), title: Text('VIP / SVIP Center'), trailing: Icon(Icons.chevron_right)),
              ListTile(leading: Icon(Icons.store, color: Colors.lightBlueAccent), title: Text('Store & Backpack'), trailing: Icon(Icons.chevron_right)),
              ListTile(leading: Icon(Icons.settings, color: Colors.white70), title: Text('Settings'), trailing: Icon(Icons.chevron_right)),
            ],
          ),
        ),
      ],
    );
  }
}
