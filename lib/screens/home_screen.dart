import 'dart:math';
import 'lobby_screen.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'host_team_selection_screen.dart'; // ✅ নতুন ইম্পোর্ট

// আপনার পেজগুলোর ইম্পোর্ট (পাথ ঠিক আছে কিনা দেখে নিবেন)

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _nameController = TextEditingController();
  final SupabaseClient supabase = Supabase.instance.client;
  bool _isLoading = false;

  // রুম কোড জেনারেটর
  String generateRoomCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    Random rnd = Random();
    return String.fromCharCodes(
      Iterable.generate(6, (_) => chars.codeUnitAt(rnd.nextInt(chars.length))),
    );
  }

  // ✅ রুম তৈরি (Updated Logic)
  Future<void> createRoom() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showSnack("Please enter your name");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final String roomCode = generateRoomCode();
      final String userId = const Uuid().v4();

      // ১. রুম তৈরি (Status: team_selection)
      await supabase.from('rooms').insert({
        'room_code': roomCode,
        'host_id': userId,
        'status': 'team_selection', // ✅ স্ট্যাটাস আপডেট করা হলো
        'current_player_index': 0,
      });

      // ২. ইউজার তৈরি (Host)
      await supabase.from('users').insert({
        'id': userId,
        'room_code': roomCode,
        'name': name,
        'local_budget_remaining': 75000000,
        'overseas_budget_remaining': 450000,
        'is_host': true,
      });

      // ৩. নেভিগেশন (এখন টিম সিলেকশনে যাবে)
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => HostTeamSelectionScreen(
              roomCode: roomCode,
            ), // ✅ নতুন স্ক্রিনে পাঠানো হলো
          ),
        );
      }
    } catch (e) {
      if (mounted) _showSnack("Error: $e", isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // রুম জয়েন (Logic same as before)
  Future<void> joinRoom(String roomCode) async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      _showSnack("Please enter your name first");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final data = await supabase
          .from('rooms')
          .select()
          .eq('room_code', roomCode);

      if (data.isEmpty) throw "Invalid Room Code!";

      final userId = const Uuid().v4();

      await supabase.from('users').insert({
        'id': userId,
        'room_code': roomCode,
        'name': name,
        'local_budget_remaining': 65000000,
        'overseas_budget_remaining': 350000,
        'is_host': false,
      });

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                LobbyScreen(roomCode: roomCode, userName: name, isHost: false),
          ),
        );
      }
    } catch (e) {
      if (mounted) _showSnack("Error: $e", isError: true);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // স্ন্যাকবার হেল্পার
  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.redAccent : Colors.green,
      ),
    );
  }

  // জয়েন ডায়ালগ (Dark Theme)
  void showJoinDialog() {
    final roomCodeController = TextEditingController();
    if (_nameController.text.isEmpty) {
      _showSnack("Enter your name first!");
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0D47A1), // Dark Blue
        title: Text(
          "JOIN ROOM",
          style: GoogleFonts.teko(color: Colors.white, fontSize: 24),
        ),
        content: TextField(
          controller: roomCodeController,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            labelText: "Enter 6-digit Code",
            labelStyle: TextStyle(color: Colors.white70),
            enabledBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Colors.white30),
            ),
            focusedBorder: OutlineInputBorder(
              borderSide: BorderSide(color: Colors.amber),
            ),
          ),
          textCapitalization: TextCapitalization.characters,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              "CANCEL",
              style: TextStyle(color: Colors.white54),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              joinRoom(roomCodeController.text.trim().toUpperCase());
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber,
              foregroundColor: Colors.black,
            ),
            child: const Text("JOIN NOW"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Gradient Background
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A237E), Color(0xFF000000)],
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(30.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // LOGO ICON
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.amber, width: 2),
                    color: Colors.white.withOpacity(0.05),
                  ),
                  child: const Icon(
                    Icons.sports_cricket,
                    size: 80,
                    color: Colors.amber,
                  ),
                ),
                const SizedBox(height: 20),

                // APP TITLE
                Text(
                  "CRIC AUCTION PRO",
                  style: GoogleFonts.bebasNeue(
                    fontSize: 40,
                    color: Colors.white,
                    letterSpacing: 2,
                  ),
                ),
                const Text(
                  "Build Your Dream Team",
                  style: TextStyle(color: Colors.white54, letterSpacing: 1),
                ),
                const SizedBox(height: 50),

                // NAME INPUT
                TextField(
                  controller: _nameController,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: InputDecoration(
                    labelText: "YOUR HOST NAME",
                    labelStyle: const TextStyle(color: Colors.white70),
                    prefixIcon: const Icon(Icons.person, color: Colors.amber),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.1),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                // CREATE BUTTON
                _isLoading
                    ? const CircularProgressIndicator(color: Colors.amber)
                    : SizedBox(
                        width: double.infinity,
                        height: 55,
                        child: ElevatedButton(
                          onPressed: createRoom,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.amber, // Gold Color
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 5,
                          ),
                          child: Text(
                            "CREATE NEW ROOM",
                            style: GoogleFonts.oswald(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),

                const SizedBox(height: 20),
                const Text("OR", style: TextStyle(color: Colors.white30)),
                const SizedBox(height: 20),

                // JOIN BUTTON
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: OutlinedButton(
                    onPressed: showJoinDialog,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.white30, width: 2),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: Text(
                      "JOIN EXISTING ROOM",
                      style: GoogleFonts.oswald(
                        fontSize: 20,
                        color: Colors.white,
                      ),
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
