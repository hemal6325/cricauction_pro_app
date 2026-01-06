import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AuctionScreen extends StatefulWidget {
  final String roomCode;
  final bool isHost;
  final String userName;

  const AuctionScreen({
    super.key,
    required this.roomCode,
    required this.isHost,
    required this.userName,
  });

  @override
  State<AuctionScreen> createState() => _AuctionScreenState();
}

class _AuctionScreenState extends State<AuctionScreen> {
  final SupabaseClient supabase = Supabase.instance.client;

  // অকশন ডাটা
  List<Map<String, dynamic>> allPlayers = [];
  Map<String, dynamic>? currentPlayer;
  int currentPlayerIndex = 0;
  bool isLoading = true;

  // Intro State (নতুন ফিচার)
  bool _showIntro = false;
  String _introText = "";
  String _introSubText = "";

  // বিডিং ডাটা
  int currentBid = 0;
  String lastBidderName = "None";
  String lastBidderId = "";

  // আমার বাজেট
  int myLocalBudget = 0;
  int myOverseasBudget = 0;

  // টাইমার
  Timer? _timer;
  Timer? _introTimer; // ইন্ট্রোর জন্য টাইমার
  int _start = 30;

  @override
  void initState() {
    super.initState();
    _initialSetup();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _introTimer?.cancel();
    super.dispose();
  }

  Future<void> _initialSetup() async {
    await fetchAllPlayers();
    listenToRoomUpdates();
    listenToMyBudget();
  }

  Future<void> fetchAllPlayers() async {
    try {
      final data = await supabase
          .from('players')
          .select()
          .order('id', ascending: true);

      setState(() {
        allPlayers = List<Map<String, dynamic>>.from(data);
        isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading players: $e");
    }
  }

  // ✅ রুম আপডেটস (Intro Logic সহ)
  void listenToRoomUpdates() {
    supabase
        .from('rooms')
        .stream(primaryKey: ['room_code'])
        .eq('room_code', widget.roomCode)
        .listen((List<Map<String, dynamic>> data) {
          if (data.isNotEmpty) {
            final room = data[0];
            final int newIndex = room['current_player_index'];
            final int newBid = room['current_bid'] ?? 0;
            final String newBidder = room['last_bidder_name'] ?? "None";
            final String newBidderId = room['current_bidder_id'] ?? "";

            // প্লেয়ার চেঞ্জ ডিটেকশন
            if (newIndex != currentPlayerIndex && allPlayers.isNotEmpty) {
              // ১. ক্যাটাগরি চেঞ্জ হয়েছে কিনা চেক করা
              if (newIndex < allPlayers.length) {
                final oldP = allPlayers[currentPlayerIndex];
                final newP = allPlayers[newIndex];
                _checkAndTriggerIntro(oldP, newP);
              }

              // ২. স্টেট আপডেট
              setState(() {
                currentPlayerIndex = newIndex;
                if (newIndex < allPlayers.length) {
                  currentPlayer = allPlayers[newIndex];
                  currentBid = (newBid == 0)
                      ? currentPlayer!['base_price']
                      : newBid;
                  _startTimer();
                } else {
                  _showGameOverDialog();
                }
              });
            } else if (allPlayers.isNotEmpty && currentPlayer == null) {
              // ৩. প্রথম লোড (First Load Intro)
              setState(() {
                currentPlayerIndex = newIndex;
                if (newIndex < allPlayers.length) {
                  currentPlayer = allPlayers[newIndex];
                  currentBid = (newBid == 0)
                      ? currentPlayer!['base_price']
                      : newBid;
                  _triggerIntro(currentPlayer!); // প্রথমবার ইন্ট্রো দেখাবে
                  _startTimer();
                }
              });
            }

            if (newBid > currentBid) {
              _startTimer();
            }

            if (mounted) {
              setState(() {
                if (newBid == 0 && currentPlayer != null) {
                  currentBid = currentPlayer!['base_price'];
                } else {
                  currentBid = newBid;
                }
                lastBidderName = newBidder;
                lastBidderId = newBidderId;
              });
            }
          }
        });
  }

  // ✅ Intro Trigger Logic
  void _checkAndTriggerIntro(
    Map<String, dynamic> oldP,
    Map<String, dynamic> newP,
  ) {
    String oldKey = "${oldP['player_type']} ${oldP['category']}";
    String newKey = "${newP['player_type']} ${newP['category']}";

    // যদি আগের প্লেয়ারের ক্যাটাগরি আর বর্তমানেরটা ভিন্ন হয়, তবেই ইন্ট্রো দেখাবে
    if (oldKey != newKey) {
      _triggerIntro(newP);
    }
  }

  void _triggerIntro(Map<String, dynamic> player) {
    String type = player['player_type'];
    String cat = player['category'];
    int base = 0;
    int inc = 0;

    // আপনার রুলস অনুযায়ী ডাটা সেট করা
    if (type == 'Local') {
      switch (cat) {
        case 'A':
          base = 5000000;
          inc = 500000;
          break;
        case 'B':
          base = 3500000;
          inc = 300000;
          break;
        case 'C':
          base = 2200000;
          inc = 100000;
          break;
        case 'D':
          base = 1800000;
          inc = 50000;
          break;
        case 'E':
          base = 1400000;
          inc = 30000;
          break;
        case 'F':
          base = 1100000;
          inc = 20000;
          break;
      }
    } else {
      switch (cat) {
        case 'A':
          base = 35000;
          inc = 5000;
          break;
        case 'B':
          base = 25000;
          inc = 3000;
          break;
        case 'C':
          base = 20000;
          inc = 2000;
          break;
        case 'D':
          base = 15000;
          inc = 1500;
          break;
        case 'E':
          base = 10000;
          inc = 1000;
          break;
      }
    }

    setState(() {
      _introText = "$type Category $cat".toUpperCase();
      _introSubText =
          "Base: ${formatMoney(base, type)}  |  Inc: ${formatMoney(inc, type)}";
      _showIntro = true;
    });

    // ৩ সেকেন্ড পর ইন্ট্রো বন্ধ হবে
    _introTimer?.cancel();
    _introTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _showIntro = false);
    });
  }

  void listenToMyBudget() {
    supabase
        .from('users')
        .stream(primaryKey: ['id'])
        .eq('room_code', widget.roomCode)
        .listen((List<Map<String, dynamic>> data) {
          if (data.isNotEmpty && mounted) {
            try {
              final myUser = data.firstWhere(
                (user) => user['name'] == widget.userName,
                orElse: () => {},
              );
              if (myUser.isNotEmpty) {
                setState(() {
                  myLocalBudget = myUser['local_budget_remaining'] ?? 0;
                  myOverseasBudget = myUser['overseas_budget_remaining'] ?? 0;
                });
              }
            } catch (e) {
              debugPrint("User logic error: $e");
            }
          }
        });
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _start = 30);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_start == 0) {
        timer.cancel();
      } else {
        if (mounted) setState(() => _start--);
      }
    });
  }

  int _getBidIncrement() {
    if (currentPlayer == null) return 0;
    String type = currentPlayer!['player_type'];
    String cat = currentPlayer!['category'];

    if (type == 'Local') {
      switch (cat) {
        case 'A':
          return 500000;
        case 'B':
          return 300000;
        case 'C':
          return 100000;
        case 'D':
          return 50000;
        case 'E':
          return 30000;
        case 'F':
          return 20000;
        default:
          return 0;
      }
    } else {
      switch (cat) {
        case 'A':
          return 5000;
        case 'B':
          return 3000;
        case 'C':
          return 2000;
        case 'D':
          return 1500;
        case 'E':
          return 1000;
        default:
          return 0;
      }
    }
  }

  Future<void> placeBid() async {
    if (currentPlayer == null) return;
    if (lastBidderName == widget.userName) {
      _snack("You are already the highest bidder!", isError: true);
      return;
    }
    int increment = _getBidIncrement();
    int newPrice = currentBid + increment;
    String pType = currentPlayer!['player_type'];
    if (pType == 'Local' && newPrice > myLocalBudget) {
      _snack(
        "Not enough Local Budget (Need ${formatMoney(newPrice, 'Local')})",
        isError: true,
      );
      return;
    }
    if (pType != 'Local' && newPrice > myOverseasBudget) {
      _snack(
        "Not enough Overseas Budget (Need ${formatMoney(newPrice, 'Overseas')})",
        isError: true,
      );
      return;
    }
    try {
      final userRes = await supabase
          .from('users')
          .select('id')
          .eq('room_code', widget.roomCode)
          .eq('name', widget.userName)
          .single();
      final userId = userRes['id'];
      await supabase
          .from('rooms')
          .update({
            'current_bid': newPrice,
            'last_bidder_name': widget.userName,
            'current_bidder_id': userId,
          })
          .eq('room_code', widget.roomCode);
    } catch (e) {
      _snack("Bid failed: $e", isError: true);
    }
  }

  Future<void> sellPlayer() async {
    if (lastBidderName == "None" || lastBidderId.isEmpty) {
      _snack("No bids yet! Skip or Unsold.", isError: true);
      return;
    }
    try {
      final user = await supabase
          .from('users')
          .select()
          .eq('id', lastBidderId)
          .single();
      String pType = currentPlayer!['player_type'];
      Map<String, dynamic> updateData = {};
      if (pType == 'Local') {
        int currentBal = user['local_budget_remaining'];
        updateData['local_budget_remaining'] = currentBal - currentBid;
      } else {
        int currentBal = user['overseas_budget_remaining'];
        updateData['overseas_budget_remaining'] = currentBal - currentBid;
      }
      await supabase.from('users').update(updateData).eq('id', lastBidderId);
      await supabase.from('sold_players').insert({
        'room_code': widget.roomCode,
        'player_name': currentPlayer!['name'],
        'role': currentPlayer!['role'],
        'price': currentBid,
        'buyer_name': lastBidderName,
        'player_type': pType,
      });
      _moveToNextPlayer();
      _snack("SOLD to $lastBidderName!");
    } catch (e) {
      _snack("Error selling: $e", isError: true);
    }
  }

  Future<void> skipPlayer() async {
    _moveToNextPlayer();
    _snack("Player Skipped / Unsold");
  }

  Future<void> _moveToNextPlayer() async {
    int nextIndex = currentPlayerIndex + 1;
    if (nextIndex >= allPlayers.length) return;
    await supabase
        .from('rooms')
        .update({
          'current_player_index': nextIndex,
          'current_bid': 0,
          'last_bidder_name': 'None',
          'current_bidder_id': null,
        })
        .eq('room_code', widget.roomCode);
  }

  void _showGameOverDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text("AUCTION ENDED"),
        content: const Text("All players have been processed."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Exit"),
          ),
        ],
      ),
    );
  }

  void _showSoldPlayers() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: const BoxDecoration(
            color: Color(0xFF1A237E),
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(20),
              topRight: Radius.circular(20),
            ),
          ),
          child: DefaultTabController(
            length: 2,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 50,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 10),
                TabBar(
                  indicatorColor: Colors.amber,
                  labelColor: Colors.amber,
                  unselectedLabelColor: Colors.white60,
                  labelStyle: GoogleFonts.bebasNeue(fontSize: 20),
                  tabs: [
                    Tab(text: widget.isHost ? "REMAINING PLAYERS" : "MY TEAM"),
                    Tab(text: widget.isHost ? "SOLD LOG" : "ALL PLAYERS"),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      widget.isHost
                          ? _buildRemainingList()
                          : _buildMyTeamList(),
                      widget.isHost ? _buildSoldLog() : _buildAllPlayerStatus(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildRemainingList() {
    final remaining = allPlayers.skip(currentPlayerIndex + 1).toList();
    if (remaining.isEmpty) {
      return const Center(
        child: Text(
          "No players remaining!",
          style: TextStyle(color: Colors.white54),
        ),
      );
    }
    return ListView.builder(
      itemCount: remaining.length,
      itemBuilder: (context, index) {
        final p = remaining[index];
        return ListTile(
          leading: CircleAvatar(
            backgroundImage: NetworkImage(p['image_url'] ?? ''),
          ),
          title: Text(
            p['name'],
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          subtitle: Text(
            "${p['role']} | ${p['category']}",
            style: const TextStyle(color: Colors.white54),
          ),
          trailing: Text(
            "Base: ${formatMoney(p['base_price'], p['player_type'])}",
            style: const TextStyle(color: Colors.amber, fontSize: 12),
          ),
        );
      },
    );
  }

  Widget _buildMyTeamList() {
    return StreamBuilder(
      stream: supabase
          .from('sold_players')
          .stream(primaryKey: ['id'])
          .eq('room_code', widget.roomCode),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.amber),
          );
        }
        final allSoldData = snapshot.data as List<Map<String, dynamic>>;
        final myPlayers = allSoldData
            .where((p) => p['buyer_name'] == widget.userName)
            .toList();

        if (myPlayers.isEmpty) {
          return const Center(
            child: Text(
              "You haven't bought anyone yet!",
              style: TextStyle(color: Colors.white54),
            ),
          );
        }
        return Column(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              color: Colors.black26,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "Total Players: ${myPlayers.length}",
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                itemCount: myPlayers.length,
                itemBuilder: (context, index) {
                  final p = myPlayers[index];
                  return ListTile(
                    leading: const Icon(
                      Icons.check_circle,
                      color: Colors.green,
                    ),
                    title: Text(
                      p['player_name'],
                      style: const TextStyle(color: Colors.white),
                    ),
                    trailing: Text(
                      formatMoney(p['price'], p['player_type']),
                      style: const TextStyle(color: Colors.amber),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSoldLog() {
    return StreamBuilder(
      stream: supabase
          .from('sold_players')
          .stream(primaryKey: ['id'])
          .eq('room_code', widget.roomCode)
          .order('id', ascending: false),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.amber),
          );
        }
        final list = snapshot.data as List<Map<String, dynamic>>;
        if (list.isEmpty) {
          return const Center(
            child: Text(
              "No sales yet.",
              style: TextStyle(color: Colors.white54),
            ),
          );
        }
        return ListView.builder(
          itemCount: list.length,
          itemBuilder: (context, index) {
            final p = list[index];
            return ListTile(
              title: Text(
                p['player_name'],
                style: const TextStyle(color: Colors.white70),
              ),
              subtitle: Text(
                "Sold to: ${p['buyer_name']}",
                style: const TextStyle(color: Colors.greenAccent),
              ),
              trailing: Text(
                formatMoney(p['price'], p['player_type']),
                style: const TextStyle(color: Colors.amber),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAllPlayerStatus() {
    return StreamBuilder(
      stream: supabase
          .from('sold_players')
          .stream(primaryKey: ['id'])
          .eq('room_code', widget.roomCode),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.amber),
          );
        }
        final soldData = snapshot.data as List<Map<String, dynamic>>;
        final soldNames = soldData.map((e) => e['player_name']).toList();

        return ListView.builder(
          itemCount: allPlayers.length,
          itemBuilder: (context, index) {
            final p = allPlayers[index];
            final bool isSold = soldNames.contains(p['name']);
            final bool isCurrent = index == currentPlayerIndex;

            return Container(
              color: isCurrent ? Colors.amber.withOpacity(0.1) : null,
              child: ListTile(
                leading: CircleAvatar(
                  backgroundImage: NetworkImage(p['image_url'] ?? ''),
                  child: isSold
                      ? const Icon(Icons.gavel, color: Colors.red)
                      : null,
                  foregroundColor: Colors.transparent,
                ),
                title: Text(
                  p['name'],
                  style: TextStyle(
                    color: isSold ? Colors.white38 : Colors.white,
                    decoration: isSold ? TextDecoration.lineThrough : null,
                  ),
                ),
                subtitle: Text(
                  "${p['category']} | ${p['role']}",
                  style: const TextStyle(color: Colors.grey),
                ),
                trailing: isSold
                    ? const Text(
                        "SOLD",
                        style: TextStyle(
                          color: Colors.red,
                          fontWeight: FontWeight.bold,
                        ),
                      )
                    : (isCurrent
                          ? const Text(
                              "BIDDING NOW",
                              style: TextStyle(
                                color: Colors.greenAccent,
                                fontSize: 10,
                              ),
                            )
                          : null),
              ),
            );
          },
        );
      },
    );
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  String formatMoney(int amount, String type) {
    if (type == 'Local') {
      if (amount >= 10000000) {
        return "৳ ${(amount / 10000000).toStringAsFixed(2)} Cr";
      } else if (amount >= 100000) {
        return "৳ ${(amount / 100000).toStringAsFixed(2)} L";
      } else {
        return "৳ ${(amount / 1000).toStringAsFixed(0)}k";
      }
    } else {
      return "\$ ${amount.toString().replaceAllMapped(RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'), (Match m) => '${m[1]},')}";
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading || currentPlayer == null) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Colors.amber)),
      );
    }

    String pType = currentPlayer!['player_type'];
    int increment = _getBidIncrement();

    return Scaffold(
      body: Stack(
        children: [
          // MAIN CONTENT
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xFF1A237E),
                  Color(0xFF0D47A1),
                  Color(0xFF000000),
                ],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  _buildHeader(),
                  const Spacer(),
                  _buildPlayerCard(),
                  const Spacer(),
                  _buildControlPanel(pType, increment),
                ],
              ),
            ),
          ),

          // ✅ INTRO OVERLAY (সবার উপরে দেখাবে)
          if (_showIntro) _buildIntroOverlay(),
        ],
      ),
    );
  }

  // ✅ নতুন Intro Widget ডিজাইন
  Widget _buildIntroOverlay() {
    return Container(
      color: Colors.black.withOpacity(0.9), // ব্যাকগ্রাউন্ড ডার্ক করে দিবে
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.star, size: 80, color: Colors.amber),
            const SizedBox(height: 20),
            Text(
              "COMING UP NEXT",
              style: GoogleFonts.oswald(
                fontSize: 24,
                color: Colors.white54,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _introText, // Category Name
              textAlign: TextAlign.center,
              style: GoogleFonts.bebasNeue(
                fontSize: 50,
                color: Colors.white,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.amber,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _introSubText, // Base Price & Increment
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                ),
              ),
            ),
            const SizedBox(height: 50),
            const CircularProgressIndicator(color: Colors.white),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white12,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              "ROOM: ${widget.roomCode}",
              style: const TextStyle(color: Colors.white70),
            ),
          ),
          IconButton(
            onPressed: _showSoldPlayers,
            icon: const Icon(Icons.list_alt, color: Colors.white, size: 30),
            tooltip: "Sold Players List",
          ),
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: _start < 10 ? Colors.red : Colors.amber,
                width: 3,
              ),
              color: Colors.black45,
            ),
            child: Center(
              child: Text(
                "$_start",
                style: GoogleFonts.bebasNeue(fontSize: 24, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlayerCard() {
    return Column(
      children: [
        Container(
          height: 220,
          width: 220,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.amber.withOpacity(0.5), width: 4),
            image: DecorationImage(
              image: NetworkImage(currentPlayer!['image_url'] ?? ''),
              fit: BoxFit.cover,
            ),
            boxShadow: [
              BoxShadow(color: Colors.blue.withOpacity(0.4), blurRadius: 40),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          currentPlayer!['name'].toString().toUpperCase(),
          style: GoogleFonts.teko(
            fontSize: 40,
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _tag(currentPlayer!['role'], Colors.amber),
            const SizedBox(width: 10),
            _tag(currentPlayer!['player_type'], Colors.cyanAccent),
            const SizedBox(width: 10),
            _tag("Cat: ${currentPlayer!['category']}", Colors.white),
          ],
        ),
      ],
    );
  }

  Widget _tag(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 12,
          color: color,
        ),
      ),
    );
  }

  Widget _buildControlPanel(String pType, int increment) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(30),
          topRight: Radius.circular(30),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "CURRENT PRICE",
                    style: TextStyle(color: Colors.grey, fontSize: 10),
                  ),
                  Text(
                    formatMoney(currentBid, pType),
                    style: GoogleFonts.oswald(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue[900],
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    "LAST BIDDER",
                    style: TextStyle(color: Colors.grey, fontSize: 10),
                  ),
                  Text(
                    lastBidderName,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.green[800],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 30),
          if (widget.isHost) ...[
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: skipPlayer,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    child: const Text(
                      "UNSOLD / SKIP",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: ElevatedButton(
                    onPressed: sellPlayer,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    child: const Text(
                      "SOLD PLAYER",
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ] else ...[
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: placeBid,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.gavel, color: Colors.white),
                    const SizedBox(width: 10),
                    Text(
                      "BID  (+ ${formatMoney(increment, pType)})",
                      style: GoogleFonts.bebasNeue(
                        fontSize: 24,
                        color: Colors.white,
                        letterSpacing: 1,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 15),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    "My ${pType} Purse:",
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    formatMoney(
                      pType == 'Local' ? myLocalBudget : myOverseasBudget,
                      pType,
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
