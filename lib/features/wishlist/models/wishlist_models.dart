/// Satu negara yang disimpan ke daftar Wishlist / Favorit pengguna.
class WishlistItem {
  const WishlistItem({
    required this.countryCode,
    this.note = '',
    required this.createdAt,
    required this.updatedAt,
  });

  final String countryCode;
  final String note;
  final DateTime createdAt;
  final DateTime updatedAt;

  bool get hasNote => note.trim().isNotEmpty;

  WishlistItem copyWith({
    String? note,
    DateTime? updatedAt,
  }) =>
      WishlistItem(
        countryCode: countryCode,
        note: note ?? this.note,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
      );

  factory WishlistItem.fromJson(Map<String, dynamic> j) {
    final now = DateTime.now();
    return WishlistItem(
      countryCode: ((j['country_code'] as String?) ?? '').trim().toUpperCase(),
      note: (j['note'] as String?) ?? '',
      createdAt:
          DateTime.tryParse((j['created_at'] as String?) ?? '')?.toLocal() ??
              now,
      updatedAt:
          DateTime.tryParse((j['updated_at'] as String?) ?? '')?.toLocal() ??
              now,
    );
  }

  Map<String, dynamic> toJson() => {
        'country_code': countryCode,
        'note': note,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };
}
