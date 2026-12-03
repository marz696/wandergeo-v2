import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../explore/models/country.dart';

/// Bottom sheet untuk menulis atau mengubah catatan perjalanan pada negara
/// favorit.
class WishlistNoteSheet extends StatefulWidget {
  const WishlistNoteSheet({
    super.key,
    required this.country,
    required this.initialNote,
  });

  final Country country;
  final String initialNote;

  /// Mengembalikan teks catatan baru jika disimpan, atau `null` jika dibatalkan.
  static Future<String?> show(
    BuildContext context, {
    required Country country,
    required String initialNote,
  }) =>
      showModalBottomSheet<String>(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (_) => WishlistNoteSheet(
          country: country,
          initialNote: initialNote,
        ),
      );

  @override
  State<WishlistNoteSheet> createState() => _WishlistNoteSheetState();
}

class _WishlistNoteSheetState extends State<WishlistNoteSheet> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.initialNote);

  static const _quickTags = [
    'Wisata kuliner',
    'Siapkan paspor & visa',
    'Itinerary 3 hari',
    'Cek kurs & cuaca',
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _appendTag(String tag) {
    final cur = _ctrl.text.trim();
    final next = cur.isEmpty ? tag : '$cur\n• $tag';
    if (next.length > 500) return;
    _ctrl.text = next;
    _ctrl.selection = TextSelection.collapsed(offset: next.length);
  }

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).viewInsets.bottom +
        MediaQuery.of(context).padding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottom + 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 44,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'Catatan · ${widget.country.name}',
            style: AppTheme.heading(19),
          ),
          const SizedBox(height: 4),
          const Text(
            'Simpan target kunjungan, kuliner incaran, atau pengingat perjalanan.',
            style: TextStyle(fontSize: 12.5, color: AppColors.muted),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              for (final tag in _quickTags)
                ActionChip(
                  label: Text(
                    '+ $tag',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.teal,
                    ),
                  ),
                  backgroundColor: AppColors.sea,
                  side: BorderSide.none,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  onPressed: () => _appendTag(tag),
                ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _ctrl,
            maxLines: 4,
            maxLength: 500,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: 'Tulis catatan perjalananmu di sini…',
              hintStyle: const TextStyle(color: AppColors.hint, fontSize: 13.5),
              filled: true,
              fillColor: AppColors.field,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(18),
                borderSide:
                    const BorderSide(color: AppColors.teal, width: 1.5),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (widget.initialNote.trim().isNotEmpty)
                TextButton(
                  onPressed: () => Navigator.pop(context, ''),
                  style: TextButton.styleFrom(foregroundColor: AppColors.error),
                  child: const Text('Hapus Catatan'),
                ),
              const Spacer(),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Batal'),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () => Navigator.pop(context, _ctrl.text.trim()),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.teal,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: const Text('Simpan'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
