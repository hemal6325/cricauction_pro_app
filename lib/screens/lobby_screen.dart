import 'player_showcase_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// আপনার প্লেয়ার শোকেস স্ক্রিন ইম্পোর্ট করুন

class LobbyScreen extends StatefulWidget {
  final String roomCode;
  final String userName;
  final bool isHost;

  const LobbyScreen({
    Key? key,
    required this.roomCode,
    required this.userName,
    required this.isHost,
  }) : super(key: key);

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  final SupabaseClient supabase = Supabase.instance.client;
  List<Map<String, dynamic>> availableTeams = [];
  bool isLoading = true;
  int? mySelectedTeamId;

  @override
  void initState() {
    super.initState();
    fetchRoomDetails();
    listenToRoomStatus(); // ✅ এই লাইনটি নতুন যোগ করা হয়েছে
  }

  // ১. রুম স্ট্যাটাস লিসেনার (সবার জন্য)
  void listenToRoomStatus() {
    supabase
        .from('rooms')
        .stream(primaryKey: ['room_code'])
        .eq('room_code', widget.roomCode)
        .listen((List<Map<String, dynamic>> data) {
          if (data.isNotEmpty) {
            final status = data[0]['status'];
            // যদি স্ট্যাটাস 'showcase' হয়, তাহলে পরের পেজে নিয়ে যাবে
            if (status == 'showcase') {
              if (mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PlayerShowcaseScreen(
                      roomCode: widget.roomCode,
                      userName: widget.userName,
                      isHost: widget.isHost,
                    ),
                  ),
                );
              }
            }
          }
        });
  }

  // ২. সিলেক্টেড টিমগুলো লোড করা
  Future<void> fetchRoomDetails() async {
    try {
      final roomData = await supabase
          .from('rooms')
          .select('selected_team_ids')
          .eq('room_code', widget.roomCode)
          .single();

      final List<dynamic> teamIds = roomData['selected_team_ids'] ?? [];

      if (teamIds.isEmpty) {
        setState(() => isLoading = false);
        return;
      }

      final teamsData = await supabase
          .from('teams')
          .select()
          .inFilter('id', teamIds)
          .order('name', ascending: true);

      setState(() {
        availableTeams = List<Map<String, dynamic>>.from(teamsData);
        isLoading = false;
      });
    } catch (e) {
      debugPrint("Error loading teams: $e");
    }
  }

  // ৩. টিম সিলেক্ট করা
  Future<void> selectTeam(int teamId) async {
    try {
      await supabase
          .from('users')
          .update({'team_id': teamId})
          .eq('room_code', widget.roomCode)
          .eq('name', widget.userName);

      setState(() {
        mySelectedTeamId = teamId;
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  // ৪. হোস্ট বাটন চাপলে স্ট্যাটাস আপডেট হবে (GO TO PLAYER SHOWCASE)
  Future<void> goToPlayerShowcase() async {
    try {
      await supabase
          .from('rooms')
          .update({
            'status': 'showcase',
          }) // ✅ স্ট্যাটাস চেঞ্জ হয়ে 'showcase' হবে
          .eq('room_code', widget.roomCode);

      // হোস্টের জন্য আলাদা নেভিগেশন দরকার নেই, উপরের লিসেনারই নিয়ে যাবে
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Moving to Player Showcase...")),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Column(
          children: [
            Text(
              "LOBBY: ${widget.roomCode}",
              style: GoogleFonts.bebasNeue(
                fontSize: 24,
                letterSpacing: 2,
                color: Colors.amber,
              ),
            ),
            Text(
              "Pick Your Team",
              style: GoogleFonts.oswald(fontSize: 12, color: Colors.white70),
            ),
          ],
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF1A237E), Color(0xFF000000)],
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 100),

            Expanded(
              child: StreamBuilder(
                stream: supabase
                    .from('users')
                    .stream(primaryKey: ['id'])
                    .eq('room_code', widget.roomCode),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.amber),
                    );
                  }

                  final users = snapshot.data as List<Map<String, dynamic>>;
                  final Map<int, String> takenTeams = {};

                  for (var user in users) {
                    if (user['team_id'] != null) {
                      takenTeams[user['team_id']] = user['name'];
                    }
                    if (user['name'] == widget.userName &&
                        user['team_id'] != null) {
                      // mySelectedTeamId = user['team_id'];
                    }
                  }

                  if (isLoading) {
                    return const Center(
                      child: CircularProgressIndicator(color: Colors.amber),
                    );
                  }

                  return GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          childAspectRatio: 1.1,
                          crossAxisSpacing: 15,
                          mainAxisSpacing: 15,
                        ),
                    itemCount: availableTeams.length,
                    itemBuilder: (context, index) {
                      final team = availableTeams[index];
                      final int teamId = team['id'];
                      final String? ownerName = takenTeams[teamId];
                      final bool isTaken = ownerName != null;
                      final bool isMine = ownerName == widget.userName;

                      return GestureDetector(
                        onTap: isTaken ? null : () => selectTeam(teamId),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isMine
                                ? Colors.amber
                                : isTaken
                                ? Colors.grey.withOpacity(0.3)
                                : Colors.white.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: isMine ? Colors.amber : Colors.white24,
                              width: 2,
                            ),
                          ),
                          child: Stack(
                            children: [
                              Center(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Image.network(
                                      team['logo_url'] ?? '',
                                      height: 60,
                                      errorBuilder: (c, o, s) => const Icon(
                                        Icons.shield,
                                        color: Colors.white,
                                        size: 50,
                                      ),
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      team['name'],
                                      textAlign: TextAlign.center,
                                      style: GoogleFonts.teko(
                                        color: isMine
                                            ? Colors.black
                                            : Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (isTaken)
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isMine
                                          ? Colors.black
                                          : Colors.redAccent,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      isMine ? "YOU" : ownerName,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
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
      ),
      bottomNavigationBar: widget.isHost
          ? Padding(
              padding: const EdgeInsets.all(20.0),
              child: ElevatedButton(
                onPressed: goToPlayerShowcase, // ✅ নতুন ফাংশন কল হচ্ছে
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.amber,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  "GO TO PLAYER SHOWCASE",
                  style: GoogleFonts.bebasNeue(
                    fontSize: 24,
                    color: Colors.black,
                  ),
                ),
              ),
            )
          : Container(height: 0),
    );
  }
}
