/// Model data profil pengguna dari tabel `profiles` di Supabase.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.nickname,
    required this.dailyTargetMl,
  });

  final String id;
  final String nickname;
  final int dailyTargetMl;

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: map['id'] as String,
      nickname: (map['nickname'] as String?)?.trim().isNotEmpty == true
          ? (map['nickname'] as String).trim()
          : 'Pengguna',
      dailyTargetMl: (map['daily_target_ml'] as num?)?.toInt() ?? 2000,
    );
  }

  UserProfile copyWith({
    String? nickname,
    int? dailyTargetMl,
  }) {
    return UserProfile(
      id: id,
      nickname: nickname ?? this.nickname,
      dailyTargetMl: dailyTargetMl ?? this.dailyTargetMl,
    );
  }
}
