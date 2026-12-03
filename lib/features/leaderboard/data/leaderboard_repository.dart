import '../../auth/auth_repository.dart';
import '../models/leaderboard_models.dart';

class LeaderboardException implements Exception {
  const LeaderboardException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Papan peringkat dibaca lewat Edge Function `auth` (aksi `leaderboard`).
/// Poin dihitung dan diurutkan di server, jadi tidak bisa diubah dari aplikasi.
class LeaderboardRepository {
  LeaderboardRepository(this._auth);

  final AuthRepository _auth;

  Future<LeaderboardData> load(LeaderPeriod period) async {
    final r = await _auth.authed('leaderboard', {'period': period.apiValue});
    if (!r.ok || r.data == null) throw LeaderboardException(r.message);
    return LeaderboardData.fromJson(r.data!);
  }
}
