import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/config/app_config.dart';
import '../../core/data/coin_prices.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/round_icon_button.dart';
import '../auth/auth_repository.dart';
import '../explore/data/country_repository.dart';
import '../explore/data/visa_repository.dart';
import '../explore/models/country.dart';
import '../explore/widgets/country_photo.dart';
import '../mission/mission_hub_page.dart';
import '../tools/alat_perjalanan_page.dart';
import 'data/wishlist_repository.dart';
import 'models/wishlist_models.dart';
import 'widgets/wishlist_note_sheet.dart';

enum _WishlistFilter { all, todo, done }

/// Halaman daftar negara favorit dan catatan perjalanan pengguna.
class WishlistPage extends StatefulWidget {
  const WishlistPage({super.key});

  static Route<void> route() => PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 380),
        reverseTransitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (_, __, ___) => const WishlistPage(),
        transitionsBuilder: (_, anim, __, child) {
          final c = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
          return FadeTransition(
            opacity: c,
            child: SlideTransition(
              position:
                  Tween<Offset>(begin: const Offset(0, .06), end: Offset.zero)
                      .animate(c),
              child: child,
            ),
          );
        },
      );

  @override
  State<WishlistPage> createState() => _WishlistPageState();
}

class _WishlistPageState extends State<WishlistPage> {
  final _countryRepo = CountryRepository();
  List<Country> _countries = const [];
  _WishlistFilter _filter = _WishlistFilter.all;
  bool _loadingCountries = true;
  String? _buyingCode;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<WishlistRepository>().ensureLoaded();
      _loadCountries();
    });
  }

  Future<void> _loadCountries() async {
    final auth = context.read<AuthRepository>();
    final uid = auth.currentUser?.id ?? 'guest';
    final local = await _countryRepo.loadLocal(uid);
    if (!mounted) return;
    setState(() {
      _countries = local;
      _loadingCountries = false;
    });

    if (AppConfig.useMock || auth.session == null) return;
    final progress = await auth.fetchProgress();
    final fresh = await _countryRepo.refresh(userId: uid, progress: progress);
    if (!mounted || fresh == null) return;
    setState(() => _countries = fresh);
  }

  void _toast(String msg, {SnackBarAction? action}) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(msg),
          action: action,
          behavior: SnackBarBehavior.floating,
          backgroundColor: AppColors.ink,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      );
  }

  Future<void> _editNote(Country c, String currentNote) async {
    HapticFeedback.selectionClick();
    final updated = await WishlistNoteSheet.show(
      context,
      country: c,
      initialNote: currentNote,
    );
    if (updated == null || !mounted) return;
    await context.read<WishlistRepository>().saveNote(c.code, updated);
    if (!mounted) return;
    _toast(updated.isEmpty
        ? 'Catatan ${c.name} dihapus.'
        : 'Catatan ${c.name} disimpan.');
  }

  Future<void> _removeFavorite(Country c, String previousNote) async {
    HapticFeedback.selectionClick();
    final repo = context.read<WishlistRepository>();
    await repo.remove(c.code);
    if (!mounted) return;
    _toast(
      '${c.name} dihapus dari favorit.',
      action: SnackBarAction(
        label: 'Urungkan',
        textColor: AppColors.lightTeal,
        onPressed: () => repo.saveNote(c.code, previousNote),
      ),
    );
  }

  Future<void> _openMission(Country c) async {
    HapticFeedback.selectionClick();
    await Navigator.of(context).push(MissionHubPage.route(c));
    if (mounted) _loadCountries();
  }

  Future<void> _buyVisa(Country c) async {
    final auth = context.read<AuthRepository>();
    final price = visaCostFor(c.difficulty);
    final coins = auth.currentUser?.coins ?? 0;
    HapticFeedback.selectionClick();
    if (coins < price) {
      _toast(
          'Koin belum cukup. Visa ${c.name} butuh $price koin, kamu punya $coins.');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('Buka visa ${c.name}?'),
        content: Text(
          'Kamu membayar $price koin untuk membuka ${c.name}. Sisa koin: ${coins - price}.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Buka Visa')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _buyingCode = c.code);
    try {
      await VisaRepository(auth).buy(c.code);
      if (!mounted) return;
      _toast('Visa ${c.name} aktif! Negara terbuka.');
      await _loadCountries();
    } on VisaException catch (e) {
      if (mounted) _toast(e.message);
    } finally {
      if (mounted) setState(() => _buyingCode = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wishlist = context.watch<WishlistRepository>();
    final byCode = {for (final c in _countries) c.code: c};
    final entries = <(Country, WishlistItem)>[];
    for (final item in wishlist.items) {
      final c = byCode[item.countryCode];
      if (c != null) entries.add((c, item));
    }

    final doneCount =
        entries.where((e) => e.$1.status == CountryStatus.selesai).length;
    final notesCount = entries.where((e) => e.$2.hasNote).length;
    final filtered = entries.where((e) {
      return switch (_filter) {
        _WishlistFilter.all => true,
        _WishlistFilter.todo => e.$1.status != CountryStatus.selesai,
        _WishlistFilter.done => e.$1.status == CountryStatus.selesai,
      };
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.teal,
          onRefresh: () async {
            await Future.wait([
              wishlist.ensureLoaded(force: true),
              _loadCountries(),
            ]);
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          RoundIconButton(
                            icon: Icons.arrow_back_rounded,
                            label: 'Kembali',
                            onTap: () => Navigator.of(context).pop(),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Wishlist & Favorit',
                                    style: AppTheme.heading(22)),
                                const Text(
                                  'Negara tujuan dan catatan perjalananmu',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.muted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _summaryCard(
                        total: entries.length,
                        done: doneCount,
                        notes: notesCount,
                      ),
                      const SizedBox(height: 14),
                      _filterRow(entries.length, entries.length - doneCount,
                          doneCount),
                    ],
                  ),
                ),
              ),
              if (_loadingCountries || (wishlist.loading && entries.isEmpty))
                const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (entries.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _emptyState(context, isFiltered: false),
                )
              else if (filtered.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _emptyState(context, isFiltered: true),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, i) {
                        final (c, item) = filtered[i];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _WishlistCountryCard(
                            country: c,
                            item: item,
                            buyingVisa: _buyingCode == c.code,
                            onEditNote: () => _editNote(c, item.note),
                            onRemove: () => _removeFavorite(c, item.note),
                            onMission: () => _openMission(c),
                            onBuyVisa: () => _buyVisa(c),
                            onTools: () => Navigator.of(context).push(
                              AlatPerjalananPage.route(currency: c.currency),
                            ),
                          ),
                        );
                      },
                      childCount: filtered.length,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryCard({
    required int total,
    required int done,
    required int notes,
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
            color: AppColors.ink.withOpacity(.16),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          _summaryStat(Icons.favorite_rounded, AppColors.error, '$total',
              'Negara favorit'),
          _divider(),
          _summaryStat(
              Icons.note_alt_rounded, AppColors.gold, '$notes', 'Ada catatan'),
          _divider(),
          _summaryStat(Icons.verified_rounded, AppColors.lightTeal, '$done',
              'Sudah selesai'),
        ],
      ),
    );
  }

  Widget _divider() => Container(
        width: 1,
        height: 36,
        color: Colors.white.withOpacity(.14),
      );

  Widget _summaryStat(IconData icon, Color color, String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: color),
              const SizedBox(width: 6),
              Text(
                value,
                style: AppTheme.heading(19, color: Colors.white),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: Colors.white.withOpacity(.78),
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterRow(int all, int todo, int done) {
    final defs = [
      (_WishlistFilter.all, 'Semua · $all'),
      (_WishlistFilter.todo, 'Belum selesai · $todo'),
      (_WishlistFilter.done, 'Selesai · $done'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (f, label) in defs)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(label),
                selected: _filter == f,
                selectedColor: AppColors.ink,
                backgroundColor: Colors.white,
                labelStyle: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: _filter == f ? Colors.white : AppColors.deepNavy,
                ),
                side: BorderSide(
                  color: _filter == f ? AppColors.ink : AppColors.border,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
                showCheckmark: false,
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() => _filter = f);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _emptyState(BuildContext context, {required bool isFiltered}) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: const BoxDecoration(
              color: AppColors.sea,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.favorite_border_rounded,
              size: 34,
              color: AppColors.teal,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isFiltered
                ? 'Tidak ada negara di filter ini'
                : 'Belum ada negara favorit',
            textAlign: TextAlign.center,
            style: AppTheme.heading(18),
          ),
          const SizedBox(height: 6),
          Text(
            isFiltered
                ? 'Coba pilih filter lain untuk melihat daftar negara yang kamu simpan.'
                : 'Ketuk ikon hati pada kartu atau panel negara di tab Eksplorasi untuk menambah wishlist.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13.5,
              color: AppColors.muted,
              height: 1.45,
            ),
          ),
          if (!isFiltered) ...[
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.teal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              icon: const Icon(Icons.explore_rounded, size: 18),
              label: const Text('Jelajahi Peta'),
            ),
          ],
        ],
      ),
    );
  }
}

class _WishlistCountryCard extends StatelessWidget {
  const _WishlistCountryCard({
    required this.country,
    required this.item,
    required this.buyingVisa,
    required this.onEditNote,
    required this.onRemove,
    required this.onMission,
    required this.onBuyVisa,
    required this.onTools,
  });

  final Country country;
  final WishlistItem item;
  final bool buyingVisa;
  final VoidCallback onEditNote;
  final VoidCallback onRemove;
  final VoidCallback onMission;
  final VoidCallback onBuyVisa;
  final VoidCallback onTools;

  @override
  Widget build(BuildContext context) {
    final c = country;
    final locked = c.status == CountryStatus.terkunci;
    final done = c.status == CountryStatus.selesai;
    final visaPrice = visaCostFor(c.difficulty);
    final (statusLabel, statusBg, statusFg) = switch (c.status) {
      CountryStatus.selesai => ('Selesai', AppColors.success, Colors.white),
      CountryStatus.terbuka => ('Terbuka', AppColors.gold, AppColors.ink),
      CountryStatus.terkunci => ('Terkunci', AppColors.sea, AppColors.muted),
    };

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
            color: AppColors.ink.withOpacity(.06),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CountryPhoto(country: c, width: 64, height: 64, radius: 16),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            c.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.heading(17),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 3),
                          decoration: BoxDecoration(
                            color: statusBg,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            statusLabel,
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: statusFg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${c.capital} · ${c.currency} · ${c.utcLabel}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Hapus dari favorit',
                onPressed: onRemove,
                icon: const Icon(
                  Icons.favorite_rounded,
                  color: AppColors.error,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          InkWell(
            onTap: onEditNote,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.field,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border.withOpacity(.7)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    item.hasNote
                        ? Icons.sticky_note_2_rounded
                        : Icons.edit_note_rounded,
                    size: 18,
                    color: item.hasNote ? AppColors.teal : AppColors.hint,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.hasNote
                          ? item.note
                          : 'Tambah catatan perjalanan untuk ${c.name}…',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.4,
                        color: item.hasNote ? AppColors.ink : AppColors.hint,
                        fontStyle:
                            item.hasNote ? FontStyle.normal : FontStyle.italic,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.edit_outlined,
                    size: 15,
                    color: AppColors.muted,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 42,
                  child: FilledButton(
                    onPressed:
                        locked ? (buyingVisa ? null : onBuyVisa) : onMission,
                    style: FilledButton.styleFrom(
                      backgroundColor: locked ? AppColors.ink : AppColors.gold,
                      foregroundColor: locked ? Colors.white : AppColors.ink,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                    child: locked
                        ? (buyingVisa
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text('Buka Visa · $visaPrice koin'))
                        : Text(done ? 'Main Lagi' : 'Mulai Misi'),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              RoundIconButton(
                icon: Icons.currency_exchange_rounded,
                label: 'Alat Perjalanan',
                size: 42,
                elevated: false,
                onTap: onTools,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
