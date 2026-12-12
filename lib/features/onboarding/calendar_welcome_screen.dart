import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:rocis_schedule/shared/widgets/max_width_body.dart';
import 'package:go_router/go_router.dart';
import 'package:rocis_schedule/features/calendar_sync/screens/calendar_sync_settings_screen.dart';
import 'package:rocis_schedule/features/calendar_sync/services/calendar_source.dart';
import 'package:rocis_schedule/features/calendar_sync/services/sync_config.dart';
import 'package:rocis_schedule/features/calendar_sync/widgets/calendar_link_guide_sheet.dart';
import 'package:rocis_schedule/features/onboarding/first_run.dart';
import 'package:rocis_schedule/shared/l10n/app_localizations.dart';
import 'package:rocis_schedule/shared/widgets/app_button.dart';

/// First screen on a new install: paste the school calendar link and the
/// timetable fills itself. The import runs through the Calendar sync screen,
/// so course matching and the "replace your weekly sessions" step are the
/// same as in Settings. On the web, where browsers block fetching another
/// site's feed, it offers the calendar file import instead. Afeka sign-in and
/// the Moodle assignment import are offered as other ways to start.
class CalendarWelcomeScreen extends StatefulWidget {
  const CalendarWelcomeScreen({super.key});

  @override
  State<CalendarWelcomeScreen> createState() => _CalendarWelcomeScreenState();
}

class _CalendarWelcomeScreenState extends State<CalendarWelcomeScreen> {
  final _url = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  Future<void> _import() async {
    final l10n = AppLocalizations.of(context)!;
    final url = normalizeFeedUrl(_url.text);
    if (url == null) {
      setState(() => _error = l10n.translate('welcome_cal_invalid'));
      return;
    }
    setState(() => _error = null);
    await FirstRun.complete();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CalendarSyncSettingsScreen(initialUrl: url.toString()),
      ),
    );
    if (mounted) context.go('/schedule');
  }

  /// Opens the Calendar sync screen (file import on the web, Afeka sign-in
  /// with [kind]), then the timetable.
  Future<void> _openSync({SyncKind? kind}) async {
    await FirstRun.complete();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CalendarSyncSettingsScreen(initialKind: kind),
      ),
    );
    if (mounted) context.go('/schedule');
  }

  Future<void> _moodle() async {
    await FirstRun.complete();
    if (!mounted) return;
    context.go('/schedule');
    context.push('/assignments/moodle');
  }

  Future<void> _skip() async {
    await FirstRun.complete();
    if (mounted) context.go('/schedule');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Scaffold(
      body: MaxWidthBody(
        maxWidth: 560,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
            children: [
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    'assets/images/logo.png',
                    width: 72,
                    height: 72,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Text(
                l10n.translate('welcome_cal_title'),
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                l10n.translate(
                  kIsWeb ? 'welcome_cal_web_body' : 'welcome_cal_body',
                ),
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.outline,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
              if (!kIsWeb)
                TextField(
                  controller: _url,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _import(),
                  decoration: InputDecoration(
                    labelText: l10n.translate('welcome_cal_hint'),
                    errorText: _error,
                    border: const OutlineInputBorder(),
                  ),
                ),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton(
                  onPressed: () => CalendarLinkGuideSheet.show(context),
                  child: Text(l10n.translate('cal_guide_title')),
                ),
              ),
              const SizedBox(height: 16),
              AppButton(
                text: l10n.translate(
                  kIsWeb ? 'calendar_sync_import_file' : 'welcome_cal_import',
                ),
                onPressed: kIsWeb ? _openSync : _import,
              ),
              const SizedBox(height: 24),
              Text(
                l10n.translate('welcome_cal_more'),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.outline,
                ),
                textAlign: TextAlign.center,
              ),
              TextButton(
                onPressed: _moodle,
                child: Text(l10n.translate('welcome_cal_moodle')),
              ),
              // Afeka sign-in reads the college's own timetable system; offered
              // where it's relevant (Hebrew), and always reachable in Settings.
              if (!kIsWeb &&
                  Localizations.localeOf(context).languageCode == 'he')
                TextButton(
                  onPressed: () => _openSync(kind: SyncKind.afeka),
                  child: Text(l10n.translate('welcome_cal_afeka')),
                ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _skip,
                child: Text(l10n.translate('welcome_cal_skip')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
