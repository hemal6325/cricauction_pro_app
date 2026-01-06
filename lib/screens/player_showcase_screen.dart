import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'auction_screen.dart'; // ✅ এখন ইম্পোর্ট কাজ করবে

class PlayerShowcaseScreen extends StatefulWidget {
  final String roomCode;
  final String userName;
  final bool isHost;

  const PlayerShowcaseScreen({
    Key? key,
    required this.roomCode,
    required this.userName,
    required this.isHost,
  }) : super(key: key);

  @override
  State<PlayerShowcaseScreen> createState() => _PlayerShowcaseScreenState();
}

class _PlayerShowcaseScreenState extends State<PlayerShowcaseScreen>
    with TickerProviderStateMixin {
  final SupabaseClient supabase = Supabase.instance.client;

  // ট্যাবগুলো ম্যানুয়ালি সাজিয়ে দিলাম
  final List<String> tabs = [
    'Local A',
    'Local B',
    'Local C',
    'Local D',
    'Local E',
    'Local F',
    'Overseas A',
    'Overseas B',
    'Overseas C',
    'Overseas D',
    'Overseas E',
  ];

  Map<String, List<Map<String, dynamic>>> groupedPlayers = {};
  bool isLoading = true;
  bool amIReady = false;

  @override
  void initState() {
    super.initState();
    fetchPlayers();
    listenToGameStatus(); // ✅ নতুন লজিক: গেম স্ট্যাটাস লিসেনার যোগ করা হলো
  }

  // ✅ ১. নতুন লজিক: হোস্ট যখন স্টার্ট করবে, সবার পেজ চেঞ্জ হবে
  void listenToGameStatus() {
    supabase
        .from('rooms')
        .stream(primaryKey: ['room_code'])
        .eq('room_code', widget.roomCode)
        .listen((List<Map<String, dynamic>> data) {
          if (data.isNotEmpty) {
            final status = data[0]['status'];
            // যদি স্ট্যাটাস 'auction' হয়, তাহলে অকশন স্ক্রিনে নিয়ে যাবে
            if (status == 'auction') {
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => AuctionScreen(
                      roomCode: widget.roomCode,
                      isHost: widget.isHost,
                      userName: widget.userName, // নাম পাঠানো হচ্ছে
                    ),
                  ),
                );
              }
            }
          }
        });
  }

  // সব প্লেয়ার এনে ক্যাটাগরি অনুযায়ী ভাগ করা (আপনার আগের কোড)
  Future<void> fetchPlayers() async {
    try {
      final data = await supabase
          .from('players')
          .select()
          .order('name', ascending: true);

      final Map<String, List<Map<String, dynamic>>> tempGroup = {};

      for (var player in data) {
        String type = player['player_type'] == 'Local' ? 'Local' : 'Overseas';
        String cat = player['category'];
        String key = "$type $cat";

        if (!tempGroup.containsKey(key)) {
          tempGroup[key] = [];
        }
        tempGroup[key]!.add(player);
      }

      setState(() {
        groupedPlayers = tempGroup;
        isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  // রেডি স্ট্যাটাস আপডেট করা (আপনার আগের কোড)
  Future<void> toggleReady() async {
    try {
      final newStatus = !amIReady;
      await supabase
          .from('users')
          .update({'is_ready': newStatus})
          .eq('room_code', widget.roomCode)
          .eq('name', widget.userName);

      setState(() {
        amIReady = newStatus;
      });
    } catch (e) {
      debugPrint("Error updating ready status: $e");
    }
  }

  // ✅ ২. নতুন লজিক: অকশন শুরু করা (শুধু হোস্ট)
  Future<void> startAuction() async {
    try {
      // ডাটাবেস আপডেট করলে উপরের listenToGameStatus() কাজ শুরু করবে
      await supabase
          .from('rooms')
          .update({
            'status': 'auction',
            'current_player_index': 0,
            'current_bid': 0,
            'last_bidder_name': 'None',
          })
          .eq('room_code', widget.roomCode);

      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text("Starting Auction...")));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Error: $e")));
      }
    }
  }

  // টাকার ফরম্যাট ঠিক করা (আপনার আগের কোড)
  String formatPrice(int price, String type) {
    if (type == 'Local') {
      if (price >= 10000000) {
        return "৳${(price / 10000000).toStringAsFixed(2)} Cr";
      } else {
        return "৳${(price / 100000).toStringAsFixed(0)} Lakh";
      }
    } else {
      return "\$${price.toString()}";
    }
  }

  @override
  Widget build(BuildContext context) {
    // আপনার আগের হুবহু ডিজাইন
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          title: Text(
            "PLAYER SHOWCASE",
            style: GoogleFonts.bebasNeue(
              fontSize: 24,
              letterSpacing: 2,
              color: Colors.amber,
            ),
          ),
          centerTitle: true,
          backgroundColor: const Color(0xFF1A237E).withOpacity(0.9),
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
          bottom: TabBar(
            isScrollable: true,
            indicatorColor: Colors.amber,
            labelColor: Colors.amber,
            unselectedLabelColor: Colors.white60,
            labelStyle: GoogleFonts.teko(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            tabs: tabs.map((t) => Tab(text: t)).toList(),
          ),
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1A237E), Color(0xFF000000)],
            ),
          ),
          child: isLoading
              ? const Center(
                  child: CircularProgressIndicator(color: Colors.amber),
                )
              : TabBarView(
                  children: tabs.map((tabName) {
                    final players = groupedPlayers[tabName] ?? [];
                    if (players.isEmpty) {
                      return Center(
                        child: Text(
                          "No Players in $tabName",
                          style: const TextStyle(color: Colors.white54),
                        ),
                      );
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 120, 16, 100),
                      itemCount: players.length,
                      itemBuilder: (context, index) {
                        final p = players[index];
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.08),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: Row(
                            children: [
                              // ছবি
                              CircleAvatar(
                                radius: 30,
                                backgroundColor: Colors.white10,
                                backgroundImage: NetworkImage(
                                  p['image_url'] ?? '',
                                ),
                                onBackgroundImageError: (_, __) {},
                                child: p['image_url'] == null
                                    ? const Icon(
                                        Icons.person,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                              const SizedBox(width: 16),
                              // ডিটেইলস
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      p['name'],
                                      style: GoogleFonts.teko(
                                        color: Colors.white,
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.amber.withOpacity(
                                              0.2,
                                            ),
                                            borderRadius: BorderRadius.circular(
                                              4,
                                            ),
                                          ),
                                          child: Text(
                                            p['role'],
                                            style: const TextStyle(
                                              color: Colors.amber,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          p['country'],
                                          style: const TextStyle(
                                            color: Colors.white54,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              // প্রাইস ট্যাগ
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    "Base Price",
                                    style: GoogleFonts.oswald(
                                      color: Colors.white38,
                                      fontSize: 10,
                                    ),
                                  ),
                                  Text(
                                    formatPrice(
                                      p['base_price'],
                                      p['player_type'],
                                    ),
                                    style: GoogleFonts.oswald(
                                      color: Colors.greenAccent,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  }).toList(),
                ),
        ),
        bottomNavigationBar: Container(
          color: Colors.black87,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Ready Status (Real-time Stream)
              Expanded(
                child: StreamBuilder(
                  stream: supabase
                      .from('users')
                      .stream(primaryKey: ['id'])
                      .eq('room_code', widget.roomCode),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const SizedBox();

                    final users = snapshot.data as List<Map<String, dynamic>>;

                    final activePlayers = users
                        .where((u) => u['team_id'] != null)
                        .toList();

                    final readyCount = activePlayers
                        .where((u) => u['is_ready'] == true)
                        .length;

                    final total = activePlayers.length;

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "PLAYERS READY",
                          style: GoogleFonts.oswald(
                            color: Colors.white54,
                            fontSize: 10,
                          ),
                        ),
                        Text(
                          "$readyCount / $total",
                          style: GoogleFonts.bebasNeue(
                            color: Colors.white,
                            fontSize: 24,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),

              // Action Button
              widget.isHost
                  ? ElevatedButton(
                      onPressed: startAuction, // ✅ আপডেটেড ফাংশন কল হচ্ছে
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 30,
                          vertical: 15,
                        ),
                      ),
                      child: Text(
                        "START AUCTION",
                        style: GoogleFonts.bebasNeue(fontSize: 20),
                      ),
                    )
                  : ElevatedButton.icon(
                      onPressed: toggleReady,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: amIReady ? Colors.green : Colors.grey,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 15,
                        ),
                      ),
                      icon: Icon(
                        amIReady ? Icons.check_circle : Icons.timer,
                        color: Colors.white,
                      ),
                      label: Text(
                        amIReady ? "READY!" : "MARK READY",
                        style: GoogleFonts.bebasNeue(fontSize: 20),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}
