import 'lobby_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
// আপনার লবি স্ক্রিন ইম্পোর্ট করুন

class HostTeamSelectionScreen extends StatefulWidget {
  final String roomCode;

  const HostTeamSelectionScreen({Key? key, required this.roomCode})
    : super(key: key);

  @override
  State<HostTeamSelectionScreen> createState() =>
      _HostTeamSelectionScreenState();
}

class _HostTeamSelectionScreenState extends State<HostTeamSelectionScreen> {
  final SupabaseClient supabase = Supabase.instance.client;
  List<Map<String, dynamic>> teams = [];
  List<int> selectedTeamIds = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    fetchTeams();
  }

  Future<void> fetchTeams() async {
    try {
      final data = await supabase
          .from('teams')
          .select()
          .order('name', ascending: true);
      setState(() {
        teams = List<Map<String, dynamic>>.from(data);
        isLoading = false;
      });
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<void> confirmSelection() async {
    if (selectedTeamIds.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Select at least 2 teams!"),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    try {
      await supabase
          .from('rooms')
          .update({
            'selected_team_ids': selectedTeamIds,
            'status': 'team_selection',
          })
          .eq('room_code', widget.roomCode);

      // লবিতে যাওয়ার নেভিগেশন (আপনার নাম/প্যারামিটার ঠিক করে নিবেন)
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => LobbyScreen(
            roomCode: widget.roomCode,
            userName:
                "Host", // ডাটাবেস থেকে হোস্টের নাম আনা ভালো, আপতত স্ট্যাটিক রাখলাম
            isHost: true,
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  void toggleSelection(int teamId) {
    setState(() {
      if (selectedTeamIds.contains(teamId)) {
        selectedTeamIds.remove(teamId);
      } else {
        selectedTeamIds.add(teamId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          "SELECT TEAMS (${selectedTeamIds.length})",
          style: GoogleFonts.bebasNeue(
            letterSpacing: 2,
            fontSize: 24,
            color: Colors.amber,
          ),
        ),
        centerTitle: true,
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Container(
        // হোম স্ক্রিনের মতো ব্যাকগ্রাউন্ড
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
            : Column(
                children: [
                  const SizedBox(height: 100), // অ্যাপবারের জন্য জায়গা
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 10,
                    ),
                    child: Text(
                      "Choose teams for the auction pool",
                      style: GoogleFonts.oswald(
                        color: Colors.white54,
                        fontSize: 16,
                      ),
                    ),
                  ),
                  Expanded(
                    child: GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 0.75,
                            crossAxisSpacing: 15,
                            mainAxisSpacing: 15,
                          ),
                      itemCount: teams.length,
                      itemBuilder: (context, index) {
                        final team = teams[index];
                        final isSelected = selectedTeamIds.contains(team['id']);

                        return GestureDetector(
                          onTap: () => toggleSelection(team['id']),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              // গ্লাস এফেক্ট (Glassmorphism)
                              color: isSelected
                                  ? Colors.amber.withOpacity(0.2)
                                  : Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(15),
                              border: Border.all(
                                color: isSelected
                                    ? Colors.amber
                                    : Colors.white12,
                                width: isSelected ? 2 : 1,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: Colors.amber.withOpacity(0.3),
                                        blurRadius: 10,
                                        spreadRadius: 1,
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                // লোগো সেকশন
                                Expanded(
                                  flex: 3,
                                  child: Padding(
                                    padding: const EdgeInsets.all(12.0),
                                    child: Image.network(
                                      team['logo_url'] ?? '',
                                      fit: BoxFit.contain,
                                      // লোগো লোড না হলে ডিফল্ট আইকন দেখাবে
                                      errorBuilder: (c, o, s) => Icon(
                                        Icons.shield_moon,
                                        color: isSelected
                                            ? Colors.amber
                                            : Colors.white24,
                                        size: 40,
                                      ),
                                    ),
                                  ),
                                ),
                                // নাম সেকশন
                                Expanded(
                                  flex: 1,
                                  child: Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? Colors.amber
                                          : Colors.white10,
                                      borderRadius: const BorderRadius.only(
                                        bottomLeft: Radius.circular(13),
                                        bottomRight: Radius.circular(13),
                                      ),
                                    ),
                                    child: Center(
                                      child: Text(
                                        team['name'].toString().toUpperCase(),
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.teko(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                          color: isSelected
                                              ? Colors.black
                                              : Colors.white,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ),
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
      // নিচের ফ্লোটিং বাটন
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(20.0),
        child: SizedBox(
          height: 60,
          child: ElevatedButton(
            onPressed: selectedTeamIds.isNotEmpty ? confirmSelection : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 5,
            ),
            child: Text(
              "CONFIRM & GO TO LOBBY",
              style: GoogleFonts.bebasNeue(fontSize: 22, letterSpacing: 1),
            ),
          ),
        ),
      ),
    );
  }
}
