import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_colors.dart';
import '../../../config/app_text_styles.dart';
import '../../../config/app_tokens.dart';
import '../../../services/haptic_service.dart';
import '../../../services/prayer_service.dart';

/// Searchable list of Pakistani cities for namaz times.
Future<PakCity?> showCityPicker(BuildContext context, PakCity current) => showModalBottomSheet<PakCity>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: Colors.transparent,
  builder: (_) => _CityPicker(current: current),
);

class _CityPicker extends StatefulWidget {
  const _CityPicker({required this.current});
  final PakCity current;

  @override
  State<_CityPicker> createState() => _CityPickerState();
}

class _CityPickerState extends State<_CityPicker> {
  final _query = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final q = _q.trim().toLowerCase();
    final cities = [
      for (final c in pakCities)
        if (q.isEmpty || c.name.toLowerCase().contains(q) || c.province.toLowerCase().contains(q)) c,
    ];
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scroll) => Material(
        color: p.surfaceRaised,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(Radii.xl))),
        child: Column(
          children: [
            const SizedBox(height: Space.xs),
            Container(
              width: 40,
              height: 5,
              decoration: BoxDecoration(color: p.borderStrong, borderRadius: BorderRadius.circular(3)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.md, Space.md, Space.md, Space.xs),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Aap ka sheher', style: AppTextStyles.title.copyWith(color: p.text)),
                  ),
                  Text('${pakCities.length} sheher', style: AppTextStyles.caption.copyWith(color: p.textTertiary)),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(Space.md, Space.xs, Space.md, Space.sm),
              child: TextField(
                key: const Key('citySearch'),
                controller: _query,
                onChanged: (v) => setState(() => _q = v),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Sheher dhoondein — Lahore, Quetta…',
                  prefixIcon: Icon(LucideIcons.search, size: 18, color: p.textTertiary),
                  filled: true,
                  fillColor: p.fill,
                  border: const OutlineInputBorder(borderRadius: Radii.mdAll, borderSide: BorderSide.none),
                  contentPadding: const EdgeInsets.symmetric(vertical: Space.sm),
                ),
              ),
            ),
            Expanded(
              child: cities.isEmpty
                  ? Center(
                      child: Text(
                        'Yeh sheher list mein nahi — qareeb wala chun lein',
                        style: AppTextStyles.body.copyWith(color: p.textSecondary),
                      ),
                    )
                  : ListView.builder(
                      controller: scroll,
                      padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + Space.md),
                      itemCount: cities.length,
                      itemBuilder: (context, i) {
                        final c = cities[i];
                        final selected = c.id == widget.current.id;
                        return ListTile(
                          key: Key('city_${c.id}'),
                          leading: Icon(LucideIcons.mapPin, size: 18, color: selected ? p.primaryText : p.textTertiary),
                          title: Text(c.name, style: AppTextStyles.bodyStrong.copyWith(color: p.text)),
                          subtitle: Text(c.province, style: AppTextStyles.caption.copyWith(color: p.textSecondary)),
                          trailing: selected ? Icon(LucideIcons.check, size: 18, color: p.primaryText) : null,
                          onTap: () {
                            HapticService.selection();
                            Navigator.pop(context, c);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
