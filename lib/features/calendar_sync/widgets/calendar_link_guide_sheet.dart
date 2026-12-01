import 'package:flutter/material.dart';
import 'package:rocis_schedule/shared/l10n/app_localizations.dart';
import 'package:rocis_schedule/shared/widgets/glass_container.dart';

/// Where to find a subscribable calendar link in common school systems and
/// calendar apps. Platform names are brands and stay untranslated.
class CalendarLinkGuideSheet extends StatelessWidget {
  const CalendarLinkGuideSheet({super.key});

  /// (brand name, l10n key of its steps, one step per line).
  static const platforms = [
    ('Canvas', 'cal_guide_canvas'),
    ('Moodle', 'cal_guide_moodle'),
    ('Google Classroom', 'cal_guide_classroom'),
    ('Blackboard', 'cal_guide_blackboard'),
    ('Brightspace (D2L)', 'cal_guide_brightspace'),
    ('Google Calendar', 'cal_guide_google'),
    ('Outlook', 'cal_guide_outlook'),
    ('Apple iCloud', 'cal_guide_icloud'),
  ];

  static Future<void> show(BuildContext context) => showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const CalendarLinkGuideSheet(),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.75,
      maxChildSize: 0.95,
      builder: (context, controller) => GlassContainer(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: SafeArea(
          top: false,
          child: ListView(
            controller: controller,
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 24),
            children: [
              Text(
                l10n.translate('cal_guide_title'),
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n.translate('cal_guide_intro'),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              for (final (name, key) in platforms)
                ExpansionTile(
                  title: Text(name),
                  // The default expand_more glyph is not in the released
                  // icon font; a Shorebird patch cannot add it.
                  trailing: const Icon(Icons.keyboard_arrow_down_rounded),
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (i, step)
                        in l10n.translate(key).split('\n').indexed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text('${i + 1}. $step'),
                      ),
                  ],
                ),
              const SizedBox(height: 12),
              Text(
                l10n.translate('cal_guide_footer'),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
