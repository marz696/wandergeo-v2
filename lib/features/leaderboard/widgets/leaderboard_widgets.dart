import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/format_utils.dart';
import '../models/leaderboard_models.dart';

String _pts(int v) => formatNumber(v.toDouble());

// ---------------------------------------------------------------------------
// Avatar
// ---------------------------------------------------------------------------

/// Lingkaran avatar: foto profil bila ada, jika tidak inisial nama.
class LeaderAvatar extends StatelessWidget {
  const LeaderAvatar({
    super.key,
    required this.entry,
    required this.size,
    this.fill = AppColors.sea,
    this.ring,
    this.ringWidth = 2.5,
    this.textColor = AppColors.ink,
  });

  final LeaderEntry entry;
  final double size;
  final Color fill;
  final Color? ring;
  final double ringWidth;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    final url = entry.avatarUrl?.trim() ?? '';
    final initials = Center(
      child: Text(
        entry.initials,
        style: AppTheme.heading(
          size * .36,
          color: textColor,
          weight: FontWeight.w800,
        ),
      ),
    );
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: ring == null ? null : Border.all(color: ring!, width: ringWidth),
      ),
      child: url.isEmpty
          ? initials
          : Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => initials,
              loadingBuilder: (_, child, progress) =>
                  progress == null ? child : initials,
            ),
    );
  }
}

/// Lencana "Kamu".
class LeaderMeBadge extends StatelessWidget {
  const LeaderMeBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: AppColors.teal,
        borderRadius: BorderRadius.circular(10),
      ),
      child: const Text(
        'Kamu',
        style: TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Header
// ---------------------------------------------------------------------------

/// Chip kecil di kanan judul: "Reset 3 hari" atau "Sepanjang waktu".
class LeaderResetChip extends StatelessWidget {
  const LeaderResetChip({
    super.key,
    required this.label,
    this.icon = Icons.schedule_rounded,
  });

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.ink.withOpacity(.45),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(.10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white.withOpacity(.85)),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pengalih "Mingguan" / "Semua waktu".
class LeaderPeriodToggle extends StatelessWidget {
  const LeaderPeriodToggle({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final LeaderPeriod value;
  final ValueChanged<LeaderPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: AppColors.ink.withOpacity(.50),
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: Colors.white.withOpacity(.08)),
      ),
      child: Row(
        children: [
          _Segment(
            label: 'Mingguan',
            selected: value == LeaderPeriod.weekly,
            onTap: () => onChanged(LeaderPeriod.weekly),
          ),
          _Segment(
            label: 'Semua waktu',
            selected: value == LeaderPeriod.all,
            onTap: () => onChanged(LeaderPeriod.all),
          ),
        ],
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(22),
              boxShadow: selected
                  ? [
                      BoxShadow(
                        color: Colors.black.withOpacity(.18),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : null,
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: selected ? AppColors.ink : const Color(0xFFB9CCD8),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Kartu peringkat saya
// ---------------------------------------------------------------------------

class MyRankCard extends StatelessWidget {
  const MyRankCard({
    super.key,
    required this.me,
    required this.period,
    required this.loading,
  });

  final LeaderMe? me;
  final LeaderPeriod period;

  /// true selama data pertama kali dimuat.
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final m = me;

    final String badge;
    final String title;
    final String subtitle;
    final double progress;

    if (m != null) {
      badge = '#${m.rank}';
      subtitle = '${_pts(m.points)} poin · ${m.countries} negara selesai';
      if (m.rank == 1) {
        title = 'Kamu di puncak papan peringkat!';
        progress = 1;
      } else if (m.betterThan > 0) {
        title = 'Kamu lebih baik dari ${m.betterThan}% penjelajah lain';
        progress = m.betterThan / 100;
      } else {
        title = 'Kumpulkan poin untuk naik peringkat';
        progress = 0;
      }
    } else if (loading) {
      badge = '#–';
      title = 'Memuat peringkatmu…';
      subtitle = ' ';
      progress = 0;
    } else {
      badge = '–';
      title = 'Kamu belum masuk peringkat';
      subtitle = period == LeaderPeriod.weekly
          ? 'Selesaikan misi minggu ini untuk mendapat poin'
          : 'Selesaikan satu misi untuk mulai mengumpulkan poin';
      progress = 0;
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.teal.withOpacity(.38),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.lightTeal.withOpacity(.30)),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFFF2C14E), AppColors.goldDeep],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withOpacity(.35),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Text(
              badge,
              style: AppTheme.heading(
                badge.length > 3 ? 17 : 21,
                color: AppColors.ink,
                weight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withOpacity(.78),
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 10),
                _ProgressBar(value: progress),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        return ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: Stack(
            children: [
              Container(
                height: 7,
                width: c.maxWidth,
                color: Colors.white.withOpacity(.20),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: value.clamp(0.0, 1.0).toDouble()),
                duration: const Duration(milliseconds: 700),
                curve: Curves.easeOutCubic,
                builder: (_, v, __) => Container(
                  height: 7,
                  width: c.maxWidth * v,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFF2C14E), AppColors.gold],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Podium
// ---------------------------------------------------------------------------

/// Tiga teratas. Urutan tampil: peringkat 2, 1, 3. Slot yang belum terisi
/// ditampilkan kosong.
class LeaderPodium extends StatelessWidget {
  const LeaderPodium({super.key, required this.top, this.onSelect});

  /// 0 sampai 3 entri, urut dari peringkat 1.
  final List<LeaderEntry> top;

  /// Dipanggil saat salah satu slot podium yang terisi diketuk.
  final ValueChanged<LeaderEntry>? onSelect;

  /// Tinggi total podium (sebagian bawahnya tertutup sheet daftar).
  static const double height = 290;

  LeaderEntry? _at(int i) => i < top.length ? top[i] : null;

  @override
  Widget build(BuildContext context) {
    final second = _at(1);
    final first = _at(0);
    final third = _at(2);
    return SizedBox(
      height: height,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: _PodiumSlot(
              place: 2,
              entry: second,
              onTap: second == null || onSelect == null
                  ? null
                  : () => onSelect!(second),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _PodiumSlot(
              place: 1,
              entry: first,
              onTap: first == null || onSelect == null
                  ? null
                  : () => onSelect!(first),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _PodiumSlot(
              place: 3,
              entry: third,
              onTap: third == null || onSelect == null
                  ? null
                  : () => onSelect!(third),
            ),
          ),
        ],
      ),
    );
  }
}

class _PodiumSlot extends StatelessWidget {
  const _PodiumSlot({required this.place, required this.entry, this.onTap});

  final int place;
  final LeaderEntry? entry;
  final VoidCallback? onTap;

  bool get _first => place == 1;
  double get _avatarSize => switch (place) { 1 => 80.0, 2 => 68.0, _ => 58.0 };
  double get _stepHeight => switch (place) { 1 => 124.0, 2 => 100.0, _ => 82.0 };

  @override
  Widget build(BuildContext context) {
    final e = entry;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          // Ruang untuk mahkota di atas avatar juara 1.
          if (_first) const SizedBox(height: 16),
          _avatar(e),
          const SizedBox(height: 6),
          _name(e),
          const SizedBox(height: 6),
          _pill(e),
          const SizedBox(height: 10),
          _step(),
        ],
      ),
    );
  }

  Widget _avatar(LeaderEntry? e) {
    final size = _avatarSize;
    if (e == null) {
      return Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withOpacity(.08),
          border: Border.all(color: Colors.white.withOpacity(.18), width: 2),
        ),
        child: Icon(
          Icons.person_outline_rounded,
          size: size * .45,
          color: Colors.white.withOpacity(.4),
        ),
      );
    }
    final face = LeaderAvatar(
      entry: e,
      size: size,
      fill: _first ? const Color(0xFFF8E7B4) : const Color(0xFFDDEFF4),
      ring: _first ? AppColors.gold : AppColors.lightTeal,
      ringWidth: _first ? 3.5 : 2.5,
    );
    if (!_first) return face;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.topCenter,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.gold.withOpacity(.35),
                blurRadius: 26,
                spreadRadius: 2,
              ),
            ],
          ),
          child: face,
        ),
        const Positioned(top: -17, child: _Crown()),
      ],
    );
  }

  Widget _name(LeaderEntry? e) {
    const style = TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w700,
      fontSize: 13,
    );
    if (e == null) {
      return Text('—', style: style.copyWith(color: Colors.white54));
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              e.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: style,
            ),
          ),
          if (e.isMe) ...[
            const SizedBox(width: 4),
            const LeaderMeBadge(),
          ],
        ],
      ),
    );
  }

  Widget _pill(LeaderEntry? e) {
    if (e == null) return const SizedBox(height: 26);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.ink.withOpacity(.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: _first
              ? AppColors.gold.withOpacity(.35)
              : Colors.white.withOpacity(.08),
        ),
      ),
      child: Text(
        '${_pts(e.points)} poin',
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: _first ? AppColors.gold : const Color(0xFFDCE5EB),
        ),
      ),
    );
  }

  Widget _step() {
    return Container(
      height: _stepHeight,
      width: double.infinity,
      alignment: Alignment.topCenter,
      padding: const EdgeInsets.only(top: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _first
              ? const [Color(0xFF1C93A1), Color(0xFF0F6F7E)]
              : const [Color(0xFF2F5C80), Color(0xFF1F4566)],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        border: Border.all(color: Colors.white.withOpacity(.14)),
      ),
      child: Text(
        '$place',
        style: AppTheme.heading(
          _first ? 46 : 40,
          color: Colors.white,
          weight: FontWeight.w800,
        ),
      ),
    );
  }
}

/// Mahkota emas di atas avatar juara 1.
class _Crown extends StatelessWidget {
  const _Crown();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.gold,
        border: Border.all(color: const Color(0xFF0F5A6B), width: 3),
      ),
      child: CustomPaint(
        size: const Size(14, 10),
        painter: _CrownPainter(const Color(0xFF3A2A00)),
      ),
    );
  }
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, h)
      ..lineTo(0, h * .25)
      ..lineTo(w * .25, h * .6)
      ..lineTo(w * .5, 0)
      ..lineTo(w * .75, h * .6)
      ..lineTo(w, h * .25)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_CrownPainter old) => old.color != color;
}

// ---------------------------------------------------------------------------
// Latar: lingkaran konsentris tipis
// ---------------------------------------------------------------------------

class LeaderRingsPainter extends CustomPainter {
  const LeaderRingsPainter({required this.centerY});

  final double centerY;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, centerY);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withOpacity(.07);
    for (final r in const [110.0, 180.0, 260.0, 350.0]) {
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(LeaderRingsPainter old) => old.centerY != centerY;
}

// ---------------------------------------------------------------------------
// Daftar peringkat 4 dan seterusnya
// ---------------------------------------------------------------------------

class LeaderRow extends StatelessWidget {
  const LeaderRow({super.key, required this.entry, this.onTap});

  final LeaderEntry entry;
  final VoidCallback? onTap;

  static const _pastels = [
    Color(0xFFE6F0F5),
    Color(0xFFCFE6F0),
    Color(0xFFF3E7C9),
    Color(0xFFDDEFE6),
  ];

  Color get _pastel =>
      _pastels[entry.username.runes.fold<int>(0, (a, b) => a + b) %
          _pastels.length];

  @override
  Widget build(BuildContext context) {
    final me = entry.isMe;
    return Material(
      color: me ? const Color(0xFFE3F4F6) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: me ? AppColors.teal : AppColors.border,
          width: me ? 1.4 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              SizedBox(
                width: 30,
                child: Text(
                  '${entry.rank}',
                  style: AppTheme.heading(
                    16,
                    color: me ? AppColors.teal : AppColors.muted,
                  ),
                ),
              ),
              LeaderAvatar(
                entry: entry,
                size: 44,
                fill: me ? AppColors.lightTeal : _pastel,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            entry.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: AppColors.ink,
                            ),
                          ),
                        ),
                        if (me) ...[
                          const SizedBox(width: 8),
                          const LeaderMeBadge(),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${entry.title} · ${entry.countries} negara',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _pts(entry.points),
                    style: AppTheme.heading(
                      18,
                      color: AppColors.ink,
                      weight: FontWeight.w800,
                    ),
                  ),
                  const Text(
                    'poin',
                    style: TextStyle(fontSize: 11.5, color: AppColors.hint),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Keadaan: memuat, kosong, gagal
// ---------------------------------------------------------------------------

/// Kerangka baris yang berdenyut selama data pertama kali dimuat.
class LeaderSkeleton extends StatefulWidget {
  const LeaderSkeleton({super.key});

  @override
  State<LeaderSkeleton> createState() => _LeaderSkeletonState();
}

class _LeaderSkeletonState extends State<LeaderSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat(reverse: true);

  late final Animation<double> _opacity = Tween<double>(begin: .45, end: 1)
      .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Widget _bar(double w, double h) => Container(
        width: w,
        height: h,
        decoration: BoxDecoration(
          color: AppColors.border,
          borderRadius: BorderRadius.circular(6),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: Column(
        children: [
          for (var i = 0; i < 4; i++)
            Container(
              height: 70,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  _bar(18, 14),
                  const SizedBox(width: 12),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppColors.border,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [_bar(130, 14), const SizedBox(height: 8), _bar(90, 10)],
                  ),
                  const Spacer(),
                  _bar(40, 16),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class LeaderEmpty extends StatelessWidget {
  const LeaderEmpty({super.key, required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 18, 24, 8),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: const BoxDecoration(
              color: AppColors.sea,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.leaderboard_rounded,
              color: AppColors.teal,
              size: 26,
            ),
          ),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center, style: AppTheme.heading(16)),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.muted,
              fontSize: 13.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class LeaderErrorCard extends StatelessWidget {
  const LeaderErrorCard({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
      decoration: BoxDecoration(
        color: AppColors.error.withOpacity(.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.error.withOpacity(.25)),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off_rounded, color: AppColors.error, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: AppColors.ink,
                fontSize: 13,
                height: 1.35,
              ),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(foregroundColor: AppColors.teal),
            child: const Text(
              'Coba lagi',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
