// lib/models/player_model.dart

class Player {
  final int id;
  final String name;
  final String role; // Batsman, Bowler, etc.
  final int basePrice;
  final String imageUrl;

  Player({
    required this.id,
    required this.name,
    required this.role,
    required this.basePrice,
    required this.image_url,
  });

  // Supabase (JSON) থেকে ডাটা কনভার্ট করার ফাংশন
  factory Player.fromJson(Map<String, dynamic> json) {
    return Player(
      id: json['id'],
      name: json['name'] ?? 'Unknown',
      role: json['role'] ?? 'All Rounder',
      basePrice: json['base_price'] ?? 2000000, // ডিফল্ট ২০ লাখ
      imageUrl: json['image_url'] ?? 'https://via.placeholder.com/150',
    );
  }
}
