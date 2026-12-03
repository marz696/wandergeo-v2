import '../../../core/config/app_config.dart';
import '../../auth/auth_repository.dart';
import '../../explore/data/country_repository.dart';
import '../../explore/models/country.dart';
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

  /// Memuat profil publik penjelajah berdasarkan username.
  Future<PublicExplorerProfile> loadPublicProfile(
    LeaderEntry entry, {
    LeaderPeriod period = LeaderPeriod.all,
  }) async {
    if (AppConfig.useMock) {
      return PublicExplorerProfile(
        name: entry.name,
        username: entry.username,
        avatarUrl: entry.avatarUrl,
        title: entry.title,
        totalScore: entry.points,
        weeklyScore: entry.points,
        countriesDone: entry.countries,
        countriesOpen: 2,
        totalCountries: 12,
        isMe: entry.isMe,
        completedCountries: const [],
      );
    }
    final r = await _auth.authed('public_profile', {'username': entry.username});
    final raw = r.data?['profile'];
    if (r.ok && raw is Map) {
      return PublicExplorerProfile.fromJson(Map<String, dynamic>.from(raw));
    }

    // Jika Edge Function di server belum di-deploy dengan aksi `public_profile`,
    // profil milik sendiri tetap bisa dibentuk dari progres akun + daftar negara.
    if (entry.isMe) {
      final self = await _buildSelfFallback(entry, period);
      if (self != null) return self;
    }

    final err = (r.data?['error'] as String?) ?? '';
    if (r.status == 400 && err.toLowerCase().contains('tidak dikenal')) {
      throw const LeaderboardException(
        'Jejak negara penjelajah lain membutuhkan pembaruan Edge Function '
        '"auth" di Supabase.',
      );
    }
    throw LeaderboardException(r.message);
  }

  Future<PublicExplorerProfile?> _buildSelfFallback(
    LeaderEntry entry,
    LeaderPeriod period,
  ) async {
    final userId = _auth.currentUser?.id;
    if (userId == null) return null;

    final countryRepo = CountryRepository();
    var countries = await countryRepo.loadLocal(userId);
    final progress = await _auth.fetchProgress();
    if (progress != null) {
      countries =
          await countryRepo.refresh(userId: userId, progress: progress) ??
              countries;
    }
    if (countries.isEmpty) return null;

    final completed = countries
        .where((c) => c.status == CountryStatus.selesai)
        .map(
          (c) => PublicCountryBadge(
            code: c.code,
            name: c.name,
            capital: c.capital,
            region: c.region == CountryRegion.uk ? 'UK' : 'ASEAN',
            flagUrl: c.flagUrl,
            bestScore: c.bestScore,
          ),
        )
        .toList()
      ..sort((a, b) => b.bestScore.compareTo(a.bestScore));

    final totalScore =
        countries.fold<int>(0, (sum, c) => sum + c.bestScore);
    final openCount =
        countries.where((c) => c.status == CountryStatus.terbuka).length;

    return PublicExplorerProfile(
      name: entry.name,
      username: entry.username,
      avatarUrl: entry.avatarUrl,
      title: entry.title,
      totalScore: totalScore > 0 ? totalScore : entry.points,
      weeklyScore: period == LeaderPeriod.weekly ? entry.points : 0,
      countriesDone: completed.length,
      countriesOpen: openCount,
      totalCountries: countries.length,
      isMe: true,
      completedCountries: completed,
    );
  }
}
