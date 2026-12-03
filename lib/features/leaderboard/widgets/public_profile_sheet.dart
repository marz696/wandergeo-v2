import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../data/leaderboard_repository.dart';
import '../models/leaderboard_models.dart';
import 'leaderboard_widgets.dart';

/// Sheet profil publik penjelajah saat salah satu baris atau podium Leaderboard
/// diketuk. Menampilkan ringkasan instan dari [entry] lalu melengkapi detail
/// skor mingguan/total dan negara selesai dari server.
class PublicProfileSheet extends StatefulWidget {
  const PublicProfileSheet({
    super.key,
    required this.repo,
    required this.entry,
    required this.period,
  });

  final LeaderboardRepository repo;
  final LeaderEntry entry;
  final LeaderPeriod period;

  static Future<void> show(
    BuildContext context, {
    required LeaderboardRepository repo,
    required LeaderEntry entry,
    required LeaderPeriod period,
  }) =>
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => PublicProfileSheet(
          repo: repo,
          entry: entry,
          period: period,
        ),
      );

  @override
  State<PublicProfileSheet> createState() => _PublicProfileSheetState();
}

class _PublicProfileSheetState extends State<PublicProfileSheet> {
  PublicExplorerProfile? _profile;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final p = await widget.repo.loadPublicProfile(
        widget.entry,
        period: widget.period,
      );
      if (!mounted) return;
      setState(() => _profile = p);
    } on LeaderboardException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Detail penjelajah belum dapat dimuat.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  static String _months(int m) => const [
        'Jan',
        'Feb',
        'Mar',
        'Apr',
        'Mei',
        'Jun',
        'Jul',
        'Agu',
        'Sep',
        'Okt',
        'Nov',
        'Des',
      ][m - 1];

  String? _joinedLabel(DateTime? d) {
    if (d == null) return null;
    return 'Bergabung ${_months(d.month)} ${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.entry;
    final p = _profile;
    final name = p?.name ?? e.name;
    final username = p?.username ?? e.username;
    final title = p?.title ?? e.title;
    final isMe = p?.isMe ?? e.isMe;
    final countriesDone = p?.countriesDone ?? e.countries;
    final totalCountries = p?.totalCountries ?? 0;
    final periodLabel =
        widget.period == LeaderPeriod.weekly ? 'Mingguan' : 'Semua waktu';
    final joined = _joinedLabel(p?.joinedAt);

    return DraggableScrollableSheet(
      initialChildSize: 0.64,
      minChildSize: 0.48,
      maxChildSize: 0.90,
      expand: false,
      builder: (context, scroll) {
        return Container(
          decoration: const BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 5,
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scroll,
                  padding: EdgeInsets.fromLTRB(
                    20,
                    8,
                    20,
                    MediaQuery.of(context).padding.bottom + 24,
                  ),
                  children: [
                    _headerCard(
                      e: e,
                      name: name,
                      username: username,
                      title: title,
                      isMe: isMe,
                      periodLabel: periodLabel,
                      joined: joined,
                    ),
                    const SizedBox(height: 16),
                    _statsGrid(p: p, entry: e, countriesDone: countriesDone),
                    if (totalCountries > 0) ...[
                      const SizedBox(height: 14),
                      _progressCard(countriesDone, totalCountries),
                    ],
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        Text(
                          'Jejak Negara Selesai',
                          style: AppTheme.heading(16),
                        ),
                        const Spacer(),
                        if (_loading)
                          const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_error != null && p == null)
                      _errorBanner(_error!)
                    else if (p == null)
                      _loadingCountries()
                    else if (p.completedCountries.isEmpty)
                      _emptyCountries(name)
                    else
                      ...p.completedCountries.map(_countryTile),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _headerCard({
    required LeaderEntry e,
    required String name,
    required String username,
    required String title,
    required bool isMe,
    required String periodLabel,
    required String? joined,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.ink, Color(0xFF144B63)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withOpacity(.18),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          LeaderAvatar(
            entry: e,
            size: 68,
            fill: AppColors.sea,
            ring: e.rank <= 3 ? AppColors.gold : AppColors.lightTeal,
            ringWidth: 3,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.heading(19, color: Colors.white),
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 8),
                      const LeaderMeBadge(),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '@$username${joined == null ? '' : ' · $joined'}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: Colors.white.withOpacity(.78),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _tag(
                      icon: Icons.explore_rounded,
                      label: title,
                      bg: AppColors.teal,
                      fg: Colors.white,
                    ),
                    _tag(
                      icon: Icons.emoji_events_rounded,
                      label: 'Peringkat #${e.rank} · $periodLabel',
                      bg: AppColors.gold,
                      fg: AppColors.ink,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tag({
    required IconData icon,
    required String label,
    required Color bg,
    required Color fg,
  }) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: fg,
              ),
            ),
          ],
        ),
      );

  Widget _statsGrid({
    required PublicExplorerProfile? p,
    required LeaderEntry entry,
    required int countriesDone,
  }) {
    final total = p != null
        ? formatNumber(p.totalScore.toDouble())
        : (widget.period == LeaderPeriod.all
            ? formatNumber(entry.points.toDouble())
            : '–');
    final weekly = p != null
        ? formatNumber(p.weeklyScore.toDouble())
        : (widget.period == LeaderPeriod.weekly
            ? formatNumber(entry.points.toDouble())
            : '–');

    return Row(
      children: [
        Expanded(
          child: _StatCard(
            icon: Icons.stars_rounded,
            color: AppColors.goldDeep,
            value: total,
            label: 'Total skor',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.bolt_rounded,
            color: AppColors.teal,
            value: weekly,
            label: 'Skor minggu ini',
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _StatCard(
            icon: Icons.verified_rounded,
            color: AppColors.success,
            value: '$countriesDone',
            label: 'Negara selesai',
          ),
        ),
      ],
    );
  }

  Widget _progressCard(int done, int total) {
    final ratio = total > 0 ? (done / total).clamp(0.0, 1.0) : 0.0;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Progres Paspor Dunia',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                ),
              ),
              const Spacer(),
              Text(
                '$done dari $total negara',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.teal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(5),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: AppColors.sea,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.teal),
            ),
          ),
        ],
      ),
    );
  }

  Widget _countryTile(PublicCountryBadge c) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.sea,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              c.code,
              style: AppTheme.heading(14, color: AppColors.teal),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  c.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${c.capital} · ${c.region}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: AppColors.muted),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: const Color(0xFFFBEFD0),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${formatNumber(c.bestScore.toDouble())} poin',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: AppColors.goldDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _loadingCountries() => Column(
        children: [
          for (var i = 0; i < 3; i++)
            Container(
              height: 60,
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: AppColors.border),
              ),
            ),
        ],
      );

  Widget _emptyCountries(String name) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
        ),
        child: Text(
          '$name belum menamatkan negara mana pun.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted, fontSize: 13),
        ),
      );

  Widget _errorBanner(String msg) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.error.withOpacity(.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.error.withOpacity(.25)),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline_rounded,
                size: 20, color: AppColors.error),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                msg,
                style: const TextStyle(fontSize: 12.5, color: AppColors.ink),
              ),
            ),
            TextButton(
              onPressed: _load,
              child: const Text('Coba lagi'),
            ),
          ],
        ),
      );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          Icon(icon, size: 22, color: color),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.heading(16, color: AppColors.ink),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
        ],
      ),
    );
  }
}
