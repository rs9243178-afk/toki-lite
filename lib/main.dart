import 'package:flutter/material.dart';

void main() {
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
        scaffoldBackgroundColor: const Color(0xFF0F0E17),
        primaryColor: const Color(0xFF7F5AF0),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF161522),
          elevation: 0,
        ),
      ),
      home: const MainNavigationScreen(),
    );
  }
}
class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const HomeRoomsTab(),
    const MomentsTab(),
    const ChatTab(),
    const ProfileTab(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF161522),
        selectedItemColor: const Color(0xFF7F5AF0),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.mic), label: 'Rooms'),
          BottomNavigationBarItem(icon: Icon(Icons.explore), label: 'Moments'),
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble), label: 'Chat'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Me'),
        ],
      ),
    );
  }
}
class RoomItem {
  final String title;
  final String host;
  final String users;
  final String tag;
  RoomItem({required this.title, required this.host, required this.users, required this.tag});
}

class HomeRoomsTab extends StatelessWidget {
  const HomeRoomsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final rooms = [
      RoomItem(title: 'Late Night Shayari & Music', host: 'Aarohi', users: '48', tag: 'Music'),
      RoomItem(title: 'Dosti aur Masti Adda', host: 'Kabir', users: '112', tag: 'Chat'),
      RoomItem(title: 'Singing Battle Live', host: 'Riya', users: '85', tag: 'Talent'),
      RoomItem(title: 'Dil Ki Baat', host: 'Aryan', users: '64', tag: 'Love'),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Toki Lite', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle, color: Color(0xFF2CB67D)),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const VoiceRoomScreen(roomTitle: 'Mera Naya Live Room'),
                ),
              );
            },
          ),
        ],
      ),
            body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF7F5AF0), Color(0xFFE53170)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Welcome to Toki Lite', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                SizedBox(height: 4),
                Text('Apne doston ke saath live audio room mein judein', style: TextStyle(fontSize: 13)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text('Popular Live Rooms', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ...rooms.map((room) => Card(
                color: const Color(0xFF1E1D2E),
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFF7F5AF0),
                    child: Icon(Icons.graphic_eq, color: Colors.white),
                  ),
                  title: Text(room.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Host: ${room.host} • ${room.tag}'),
                  trailing: Chip(
                    label: Text('${room.users} Live'),
                    backgroundColor: const Color(0xFF2CB67D).withOpacity(0.2),
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => VoiceRoomScreen(roomTitle: room.title),
                      ),
                    );
                  },
                ),
              )),
        ],
      ),
    );
  }
}
class VoiceRoomScreen extends StatefulWidget {
  final String roomTitle;
  const VoiceRoomScreen({super.key, required this.roomTitle});

  @override
  State<VoiceRoomScreen> createState() => _VoiceRoomScreenState();
}

class _VoiceRoomScreenState extends State<VoiceRoomScreen> {
  bool isMuted = false;

  @override
  Widget build(BuildContext context) {
    final seats = ['Host', 'Aarohi', 'Kabir', 'Empty', 'Empty', 'Empty', 'Empty', 'Empty'];

    return Scaffold(
      appBar: AppBar(title: Text(widget.roomTitle)),
      body: Column(
        children: [
          const SizedBox(height: 20),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.all(16),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 16,
                crossAxisSpacing: 12,
              ),
              itemCount: seats.length,
              itemBuilder: (context, index) {
                final occupied = seats[index] != 'Empty';
                return Column(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: occupied ? const Color(0xFF7F5AF0) : const Color(0xFF1E1D2E),
                      child: Icon(occupied ? Icons.person : Icons.chair_alt, color: Colors.white),
                    ),
                    const SizedBox(height: 6),
                    Text(seats[index], style: const TextStyle(fontSize: 12)),
                  ],
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(16),
            color: const Color(0xFF161522),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                IconButton(
                  icon: Icon(isMuted ? Icons.mic_off : Icons.mic, color: isMuted ? Colors.red : Colors.green, size: 30),
                  onPressed: () => setState(() => isMuted = !isMuted),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE53170)),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Rose Gift bheja gaya!')),
                    );
                  },
                  icon: const Icon(Icons.card_giftcard),
                  label: const Text('Send Gift'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
class MomentItem {
  final String user;
  final String tag;
  final String text;
  MomentItem({required this.user, required this.tag, required this.text});
}

class MomentsTab extends StatefulWidget {
  const MomentsTab({super.key});

  @override
  State<MomentsTab> createState() => _MomentsTabState();
}

class _MomentsTabState extends State<MomentsTab> {
  final List<MomentItem> _posts = [
    MomentItem(user: 'Aarohi Sharma', tag: '# Ek Song Chunen', text: 'Raat ki khamoshi mein ek pyaara sa gaana...'),
    MomentItem(user: 'Kabir Raj', tag: '# Love', text: 'Naye doston ke saath Toki Lite par masti!'),
  ];

  String filterAbusiveText(String input) {
    final banned = ['gali', 'abuse', 'badword'];
    String clean = input;
    for (final word in banned) {
      clean = clean.replaceAll(RegExp(word, caseSensitive: false), '***');
    }
    return clean;
  }
    void _addPostDialog() {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1E1D2E),
        title: const Text('Share New Moment'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          decoration: const InputDecoration(hintText: 'Apni shayari ya vichar likhein...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF7F5AF0)),
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                setState(() {
                  _posts.insert(
                    0,
                    MomentItem(
                      user: 'Toki Star (You)',
                      tag: '# New Moment',
                      text: filterAbusiveText(ctrl.text.trim()),
                    ),
                  );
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
    return Scaffold(
      appBar: AppBar(
        title: const Text('Moments'),
        actions: [
          IconButton(icon: const Icon(Icons.edit_note, size: 28), onPressed: _addPostDialog),
        ],
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(14),
        itemCount: _posts.length,
        itemBuilder: (context, index) {
          final post = _posts[index];
          return Card(
            color: const Color(0xFF1E1D2E),
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(post.user, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  Text(post.tag, style: const TextStyle(color: Color(0xFF7F5AF0), fontSize: 12)),
                  const SizedBox(height: 8),
                  Text(post.text),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
class ChatItem {
  final String name;
  final String msg;
  ChatItem({required this.name, required this.msg});
}

class ChatTab extends StatelessWidget {
  const ChatTab({super.key});

  @override
  Widget build(BuildContext context) {
    final chats = [
      ChatItem(name: 'Aarohi (AI Host)', msg: 'Namaste! Aaj kis room mein baat karein?'),
      ChatItem(name: 'Rohan (AI Buddy)', msg: 'Welcome to Toki Lite!'),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: ListView.builder(
        itemCount: chats.length,
        itemBuilder: (context, index) {
          return ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFF7F5AF0),
              child: Icon(Icons.person, color: Colors.white),
            ),
            title: Text(chats[index].name),
            subtitle: Text(chats[index].msg),
          );
        },
      ),
    );
  }
}

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: const [
          Center(
            child: CircleAvatar(
              radius: 40,
              backgroundColor: Color(0xFF7F5AF0),
              child: Icon(Icons.person, size: 42, color: Colors.white),
            ),
          ),
          SizedBox(height: 12),
          Center(child: Text('Toki User', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
          Center(child: Text('ID: 100245 • Coins: 500', style: TextStyle(color: Colors.grey))),
          SizedBox(height: 24),
          ListTile(leading: Icon(Icons.monetization_on, color: Colors.amber), title: Text('Coin Store & Recharge')),
          ListTile(leading: Icon(Icons.security, color: Colors.green), title: Text('Safety & Block List')),
          ListTile(leading: Icon(Icons.settings), title: Text('App Settings')),
        ],
      ),
    );
  }
}
