import 'dart:math' as math;

/// Rentang papan peringkat.
enum LeaderPeriod { weekly, all }

extension LeaderPeriodApi on LeaderPeriod {
  /// Nilai yang dikirim ke Edge Function (`weekly` atau `all`).
  String get apiValue => this == LeaderPeriod.weekly ? 'weekly' : 'all';
}

/// Gelar petualang menurut jumlah negara yang sudah selesai.
/// Ubah ambang batas di sini bila ingin jenjang yang berbeda.
String adventurerTitle(int countries) {
  if (countries >= 9) return 'Navigator';
  if (countries >= 5) return 'Penjelajah';
  return 'Petualang Pemula';
}

/// Satu baris di papan peringkat.
class LeaderEntry {
  const LeaderEntry({
    required this.rank,
    required this.name,
    required this.username,
    required this.points,
    required this.countries,
    required this.isMe,
    this.avatarUrl,
  });

  final int rank;
  final String name;
  final String username;
  final String? avatarUrl;
  final int points;
  final int countries;

  /// true bila baris ini milik pengguna yang sedang masuk (ditentukan server).
  final bool isMe;

  String get title => adventurerTitle(countries);

  /// Inisial untuk avatar: dua huruf (kata pertama + kedua), atau dua huruf
  /// pertama bila namanya satu kata.
  String get initials {
    final parts =
        name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return String.fromCharCodes(parts.first.runes.take(2)).toUpperCase();
    }
    return (String.fromCharCode(parts[0].runes.first) +
            String.fromCharCode(parts[1].runes.first))
        .toUpperCase();
  }

  factory LeaderEntry.fromJson(Map<String, dynamic> j) => LeaderEntry(
        rank: (j['rank'] as num).toInt(),
        name: (j['name'] as String?) ?? (j['username'] as String? ?? '?'),
        username: (j['username'] as String?) ?? '',
        avatarUrl: j['avatar_url'] as String?,
        points: (j['points'] as num?)?.toInt() ?? 0,
        countries: (j['countries'] as num?)?.toInt() ?? 0,
        isMe: j['is_me'] == true,
      );
}

/// Peringkat pengguna sendiri (null di [LeaderboardData.me] bila belum punya poin).
class LeaderMe {
  const LeaderMe({
    required this.rank,
    required this.points,
    required this.countries,
    required this.betterThan,
  });

  final int rank;
  final int points;
  final int countries;

  /// Persentase penjelajah lain yang berada di bawah pengguna (0 sampai 100).
  final int betterThan;

  factory LeaderMe.fromJson(Map<String, dynamic> j) => LeaderMe(
        rank: (j['rank'] as num).toInt(),
        points: (j['points'] as num?)?.toInt() ?? 0,
        countries: (j['countries'] as num?)?.toInt() ?? 0,
        betterThan: (j['better_than'] as num?)?.toInt() ?? 0,
      );
}

class LeaderboardData {
  const LeaderboardData({
    required this.period,
    required this.resetAt,
    required this.total,
    required this.entries,
    required this.me,
  });

  final LeaderPeriod period;

  /// Kapan papan mingguan di-reset (null untuk "Semua waktu").
  final DateTime? resetAt;

  /// Jumlah seluruh penjelajah yang punya poin pada rentang ini.
  final int total;

  /// Urut dari peringkat 1. Berisi 50 teratas; pengguna di luar 50 besar
  /// ditambahkan di akhir.
  final List<LeaderEntry> entries;
  final LeaderMe? me;

  List<LeaderEntry> get podium => entries.take(3).toList();
  List<LeaderEntry> get rest => entries.skip(3).toList();

  /// "Reset 3 hari", "Reset 5 jam", dan seterusnya.
  String? get resetLabel {
    final at = resetAt;
    if (at == null) return null;
    final left = at.difference(DateTime.now());
    if (left.inMinutes <= 0) return 'Segera reset';
    if (left.inDays >= 1) return 'Reset ${left.inDays} hari';
    if (left.inHours >= 1) return 'Reset ${left.inHours} jam';
    return 'Reset ${math.max(1, left.inMinutes)} menit';
  }

  factory LeaderboardData.fromJson(Map<String, dynamic> j) => LeaderboardData(
        period:
            j['period'] == 'weekly' ? LeaderPeriod.weekly : LeaderPeriod.all,
        resetAt: j['period'] == 'weekly'
            ? DateTime.tryParse(j['reset_at'] as String? ?? '')?.toLocal()
            : null,
        total: (j['total'] as num?)?.toInt() ?? 0,
        entries: [
          for (final e in (j['entries'] as List?) ?? const [])
            LeaderEntry.fromJson(Map<String, dynamic>.from(e as Map)),
        ],
        me: j['me'] is Map
            ? LeaderMe.fromJson(Map<String, dynamic>.from(j['me'] as Map))
            : null,
      );
}

/// Negara yang sudah diselesaikan pada profil publik penjelajah.
class PublicCountryBadge {
  const PublicCountryBadge({
    required this.code,
    required this.name,
    required this.capital,
    required this.region,
    required this.bestScore,
    this.flagUrl,
    this.completedAt,
  });

  final String code;
  final String name;
  final String capital;
  final String region;
  final String? flagUrl;
  final int bestScore;
  final DateTime? completedAt;

  factory PublicCountryBadge.fromJson(Map<String, dynamic> j) =>
      PublicCountryBadge(
        code: (j['code'] as String?) ?? '',
        name: (j['name'] as String?) ?? '',
        capital: (j['capital'] as String?) ?? '',
        region: (j['region'] as String?) ?? 'ASEAN',
        flagUrl: j['flag_url'] as String?,
        bestScore: (j['best_score'] as num?)?.toInt() ?? 0,
        completedAt:
            DateTime.tryParse((j['completed_at'] as String?) ?? '')?.toLocal(),
      );
}

/// Ringkasan profil publik penjelajah (dibuka dari Leaderboard).
class PublicExplorerProfile {
  const PublicExplorerProfile({
    required this.name,
    required this.username,
    required this.title,
    required this.totalScore,
    required this.weeklyScore,
    required this.countriesDone,
    required this.countriesOpen,
    required this.totalCountries,
    required this.isMe,
    required this.completedCountries,
    this.avatarUrl,
    this.joinedAt,
  });

  final String name;
  final String username;
  final String? avatarUrl;
  final String title;
  final int totalScore;
  final int weeklyScore;
  final int countriesDone;
  final int countriesOpen;
  final int totalCountries;
  final DateTime? joinedAt;
  final bool isMe;
  final List<PublicCountryBadge> completedCountries;

  factory PublicExplorerProfile.fromJson(Map<String, dynamic> j) =>
      PublicExplorerProfile(
        name: (j['name'] as String?) ?? (j['username'] as String? ?? '?'),
        username: (j['username'] as String?) ?? '',
        avatarUrl: j['avatar_url'] as String?,
        title: (j['title'] as String?) ?? 'Petualang Pemula',
        totalScore: (j['total_score'] as num?)?.toInt() ?? 0,
        weeklyScore: (j['weekly_score'] as num?)?.toInt() ?? 0,
        countriesDone: (j['countries_done'] as num?)?.toInt() ?? 0,
        countriesOpen: (j['countries_open'] as num?)?.toInt() ?? 0,
        totalCountries: (j['total_countries'] as num?)?.toInt() ?? 0,
        joinedAt:
            DateTime.tryParse((j['joined_at'] as String?) ?? '')?.toLocal(),
        isMe: j['is_me'] == true,
        completedCountries: [
          for (final c in (j['completed_countries'] as List?) ?? const [])
            PublicCountryBadge.fromJson(Map<String, dynamic>.from(c as Map)),
        ],
      );
}
