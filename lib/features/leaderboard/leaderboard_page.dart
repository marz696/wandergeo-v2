import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../auth/auth_repository.dart';
import 'data/leaderboard_repository.dart';
import 'models/leaderboard_models.dart';
import 'widgets/leaderboard_widgets.dart';
import 'widgets/public_profile_sheet.dart';

/// Leaderboard: peringkat penjelajah berdasarkan poin misi.
///
/// - "Mingguan": poin yang didapat sejak Senin 00:00 WIB, reset tiap pekan.
/// - "Semua waktu": total skor terbaik dari seluruh misi (sama dengan "Total
///   skor" di Profil).
///
/// Data, urutan, dan persentase dihitung di server (aksi `leaderboard`).
class LeaderboardPage extends StatefulWidget {
  const LeaderboardPage({super.key, this.refresh});

  /// Dinaikkan oleh MainShell tiap tab ini dibuka agar data selalu segar.
  final ValueListenable<int>? refresh;

  @override
  State<LeaderboardPage> createState() => _LeaderboardPageState();
}

class _LeaderboardPageState extends State<LeaderboardPage> {
  late final LeaderboardRepository _repo;

  // Hasil terakhir per rentang, supaya berpindah tab langsung menampilkan data
  // lama selagi yang baru dimuat.
  final Map<LeaderPeriod, LeaderboardData> _cache = {};
  LeaderPeriod _period = LeaderPeriod.all;
  bool _loading = true;
  String? _error;
  int _requestId = 0; // jawaban lama tidak boleh menimpa permintaan terbaru

  @override
  void initState() {
    super.initState();
    _repo = LeaderboardRepository(context.read<AuthRepository>());
    widget.refresh?.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    widget.refresh?.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (!mounted) return;
    final period = _period;
    final id = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await _repo.load(period);
      if (!mounted || id != _requestId) return;
      setState(() => _cache[period] = d);
    } on LeaderboardException catch (e) {
      if (mounted && id == _requestId) setState(() => _error = e.message);
    } catch (_) {
      if (mounted && id == _requestId) {
        setState(() => _error = 'Leaderboard gagal dimuat. Periksa internet lalu coba lagi.');
      }
    } finally {
      if (mounted && id == _requestId) setState(() => _loading = false);
    }
  }

  void _setPeriod(LeaderPeriod p) {
    if (p == _period) return;
    HapticFeedback.selectionClick();
    setState(() => _period = p);
    _load();
  }

  void _openProfile(LeaderEntry entry) {
    HapticFeedback.selectionClick();
    PublicProfileSheet.show(
      context,
      repo: _repo,
      entry: entry,
      period: _period,
    );
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final navSpace = 92 + mq.padding.bottom;
    final data = _cache[_period];

    // Tinggi bagian atas (header + toggle + kartu + podium) menentukan di mana
    // sheet daftar mulai; podium sengaja tertutup sedikit oleh sheet.
    final topPad = mq.padding.top + 14;
    const headerH = 40.0;
    const toggleH = 52.0;
    const cardH = 104.0;
    const overlap = 28.0;
    final contentH = topPad +
        headerH +
        16 +
        toggleH +
        14 +
        cardH +
        8 +
        LeaderPodium.height;

    return Scaffold(
      backgroundColor: AppColors.ink,
      body: LayoutBuilder(
        builder: (context, box) {
          final fraction =
              (1 - (contentH - overlap) / box.maxHeight).clamp(0.30, 0.62).toDouble();
          return Stack(
            children: [
              // Latar gradasi + lingkaran konsentris.
              Positioned.fill(
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF0E2238),
                        Color(0xFF123F57),
                        Color(0xFF0F6F7E),
                      ],
                      stops: [0, .55, 1],
                    ),
                  ),
                  child: CustomPaint(
                    painter: LeaderRingsPainter(centerY: contentH - 150),
                  ),
                ),
              ),
              // Bagian atas: header, toggle, kartu peringkat, podium.
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(20, topPad, 20, 0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        height: headerH,
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Leaderboard',
                                style: AppTheme.heading(
                                  26,
                                  color: Colors.white,
                                  weight: FontWeight.w800,
                                ),
                              ),
                            ),
                            _periodChip(data),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      LeaderPeriodToggle(value: _period, onChanged: _setPeriod),
                      const SizedBox(height: 14),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: cardH),
                        child: MyRankCard(
                          me: data?.me,
                          period: _period,
                          loading: _loading && data == null,
                        ),
                      ),
                      const SizedBox(height: 8),
                      LeaderPodium(
                        top: data?.podium ?? const [],
                        onSelect: _openProfile,
                      ),
                    ],
                  ),
                ),
              ),
              // Sheet daftar peringkat 4 dan seterusnya.
              Positioned.fill(
                child: DraggableScrollableSheet(
                  initialChildSize: fraction,
                  minChildSize: fraction,
                  maxChildSize: 0.94,
                  snap: true,
                  builder: (context, scroll) => _sheet(scroll, data, navSpace),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _periodChip(LeaderboardData? data) {
    if (_period == LeaderPeriod.all) {
      return const LeaderResetChip(
        label: 'Sepanjang waktu',
        icon: Icons.all_inclusive_rounded,
      );
    }
    return LeaderResetChip(label: data?.resetLabel ?? 'Reset tiap Senin');
  }

  Widget _sheet(ScrollController scroll, LeaderboardData? data, double navSpace) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFF7FBFC), Color(0xFFE9F2F6)],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(.20),
            blurRadius: 24,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        child: CustomScrollView(
          controller: scroll,
          physics: const ClampingScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Center(
                child: Container(
                  width: 44,
                  height: 5,
                  margin: const EdgeInsets.only(top: 10, bottom: 16),
                  decoration: BoxDecoration(
                    color: AppColors.border,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
            ..._body(data, navSpace),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(LeaderboardData? data, double navSpace) {
    final bottom = navSpace + 16;

    // Belum ada data sama sekali.
    if (data == null) {
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, bottom),
          sliver: SliverToBoxAdapter(
            child: _error != null
                ? LeaderErrorCard(message: _error!, onRetry: _load)
                : const LeaderSkeleton(),
          ),
        ),
      ];
    }

    // Tidak ada seorang pun yang punya poin pada rentang ini.
    if (data.entries.isEmpty) {
      return [
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, bottom),
          sliver: SliverToBoxAdapter(
            child: Column(
              children: [
                if (_error != null) LeaderErrorCard(message: _error!, onRetry: _load),
                LeaderEmpty(
                  title: _period == LeaderPeriod.weekly
                      ? 'Belum ada poin minggu ini'
                      : 'Belum ada peringkat',
                  message: _period == LeaderPeriod.weekly
                      ? 'Selesaikan misi sekarang dan jadilah yang pertama di papan mingguan.'
                      : 'Selesaikan misi pertamamu untuk membuka papan peringkat.',
                ),
              ],
            ),
          ),
        ),
      ];
    }

    final rest = data.rest;
    return [
      if (_error != null)
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
          sliver: SliverToBoxAdapter(
            child: LeaderErrorCard(message: _error!, onRetry: _load),
          ),
        ),
      if (rest.isEmpty)
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, bottom),
          sliver: SliverToBoxAdapter(
            child: LeaderEmpty(
              title: 'Baru ${data.entries.length} penjelajah di papan ini',
              message: 'Peringkat berikutnya akan muncul di sini begitu ada yang menyusul.',
            ),
          ),
        )
      else
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, bottom),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, i) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: LeaderRow(
                  entry: rest[i],
                  onTap: () => _openProfile(rest[i]),
                ),
              ),
              childCount: rest.length,
            ),
          ),
        ),
    ];
  }
}
