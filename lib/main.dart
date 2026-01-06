import 'package:flutter/material.dart';
import 'constants/supabase_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'screens/home_screen.dart'; // এটা আমরা একটু পরেই বানাবো
// lib/main.dart

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Supabase কানেকশন শুরু হচ্ছে
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );

  runApp(const CricAuctionPro());
}

class CricAuctionPro extends StatelessWidget {
  const CricAuctionPro({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CricAuction Pro',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
        useMaterial3: true,
      ),
      home: const HomeScreen(), // প্রথমে হোম স্ক্রিন দেখাবে
    );
  }
}
