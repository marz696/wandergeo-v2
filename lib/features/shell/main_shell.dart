import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/theme/app_colors.dart';
import '../explore/explore_page.dart';
import '../feedback/feedback_page.dart';
import '../leaderboard/leaderboard_page.dart';
import '../passport/passport_page.dart';
import '../profile/profile_page.dart';
import 'floating_nav_bar.dart';

/// Kerangka utama setelah login: 5 tab (Eksplorasi, Paspor Digital, Profil,
/// Kesan & Saran, Leaderboard). Logout ada di halaman Profil.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  static const _passportIndex = 1;
  static const _leaderboardIndex = 4;

  static const _items = [
    NavItemData(
      icon: Icons.explore_rounded,
      label: 'Eksplorasi',
      shortLabel: 'Eksplorasi',
    ),
    NavItemData(
      icon: Icons.badge_rounded,
      label: 'Paspor Digital',
      shortLabel: 'Paspor',
    ),
    NavItemData(
      icon: Icons.person_rounded,
      label: 'Profil',
      shortLabel: 'Profil',
    ),
    NavItemData(
      icon: Icons.chat_bubble_rounded,
      label: 'Kesan dan Saran',
      shortLabel: 'Kesan',
    ),
    NavItemData(
      icon: Icons.leaderboard_rounded,
      label: 'Leaderboard',
      shortLabel: 'Leaderboard',
    ),
  ];

  // Dinaikkan tiap tab Paspor / Leaderboard dibuka, supaya datanya selalu baru
  // (stempel baru, peringkat terbaru).
  final _passportTick = ValueNotifier<int>(0);
  final _leaderboardTick = ValueNotifier<int>(0);

  late final List<Widget> _pages = <Widget>[
    const ExplorePage(),
    PassportPage(refresh: _passportTick),
    const ProfilePage(),
    const FeedbackPage(),
    LeaderboardPage(refresh: _leaderboardTick),
  ];

  @override
  void dispose() {
    _passportTick.dispose();
    _leaderboardTick.dispose();
    super.dispose();
  }

  int _index = 0;

  void _onTap(int i) {
    if (i == _index) return;
    if (i == _passportIndex) _passportTick.value++;
    if (i == _leaderboardIndex) _leaderboardTick.value++;
    HapticFeedback.selectionClick();
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _index == 0,
      onPopInvoked: (didPop) {
        if (!didPop) setState(() => _index = 0);
      },
      child: Scaffold(
        body: Stack(
          children: [
            // Semua tab tetap hidup (peta tidak dimuat ulang); yang aktif
            // muncul dengan fade, yang lain berhenti beranimasi.
            for (var i = 0; i < _pages.length; i++)
              Positioned.fill(
                child: IgnorePointer(
                  ignoring: i != _index,
                  child: ExcludeSemantics(
                    excluding: i != _index,
                    // AnimatedOpacity harus DI LUAR TickerMode: kalau tidak,
                    // animasi fade-out tab yang ditinggalkan ikut terhenti dan
                    // tab itu menutupi tab yang baru dibuka.
                    child: AnimatedOpacity(
                      opacity: i == _index ? 1 : 0,
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOut,
                      child: TickerMode(
                        enabled: i == _index,
                        child: _pages[i],
                      ),
                    ),
                  ),
                ),
              ),
            // Pudar di belakang nav agar daftar tidak terpotong kasar.
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 130,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        AppColors.background.withOpacity(0),
                        AppColors.background,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: FloatingNavBar(
                items: _items,
                currentIndex: _index,
                onTap: _onTap,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
