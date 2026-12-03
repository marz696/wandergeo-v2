import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wandergeo/features/explore/models/country.dart';
import 'package:wandergeo/features/explore/widgets/country_card.dart';
import 'package:wandergeo/features/leaderboard/models/leaderboard_models.dart';
import 'package:wandergeo/features/wishlist/models/wishlist_models.dart';

void main() {
  testWidgets('CountryCard renders recommended + favorite without overflow',
      (tester) async {
    const country = Country(
      code: 'ID',
      name: 'Indonesia',
      capital: 'Jakarta',
      language: 'Indonesia',
      lat: -6.2,
      lng: 106.8,
      region: CountryRegion.asean,
      currency: 'IDR',
      utcLabel: 'UTC+7 (WIB)',
      difficulty: 1,
      status: CountryStatus.terbuka,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 320,
            height: 108,
            child: CountryCard(
              country: country,
              distanceKm: 431,
              recommended: true,
              highlighted: true,
              isFavorite: true,
              onToggleFavorite: () {},
              onTap: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Indonesia'), findsOneWidget);
    expect(find.text('Rekomendasi AI'), findsOneWidget);
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('WishlistItem round-trips JSON cleanly', () {
    final now = DateTime.utc(2026, 12, 1, 12, 0);
    final item = WishlistItem(
      countryCode: 'JP',
      note: 'Kuliner ramen & paspor',
      createdAt: now,
      updatedAt: now,
    );
    final decoded = WishlistItem.fromJson(item.toJson());
    expect(decoded.countryCode, 'JP');
    expect(decoded.note, 'Kuliner ramen & paspor');
    expect(decoded.hasNote, isTrue);
  });

  test('PublicExplorerProfile parses completed countries', () {
    final profile = PublicExplorerProfile.fromJson({
      'name': 'Budi',
      'username': 'budi',
      'title': 'Penjelajah',
      'total_score': 350,
      'weekly_score': 120,
      'countries_done': 1,
      'countries_open': 2,
      'total_countries': 12,
      'is_me': false,
      'completed_countries': [
        {
          'code': 'ID',
          'name': 'Indonesia',
          'capital': 'Jakarta',
          'region': 'ASEAN',
          'best_score': 100,
        },
      ],
    });
    expect(profile.name, 'Budi');
    expect(profile.completedCountries, hasLength(1));
    expect(profile.completedCountries.first.code, 'ID');
    expect(profile.completedCountries.first.bestScore, 100);
  });
}
