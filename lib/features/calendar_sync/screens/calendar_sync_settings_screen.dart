import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:rocis_schedule/features/calendar_sync/services/feed_differ.dart';
import 'package:rocis_schedule/features/calendar_sync/services/feed_parser.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:rocis_schedule/features/calendar_sync/models/feed_entry.dart';
import 'package:rocis_schedule/features/calendar_sync/screens/afeka_login_screen.dart';
import 'package:rocis_schedule/features/calendar_sync/services/calendar_sync_service.dart';
import 'package:rocis_schedule/features/calendar_sync/services/sync_config.dart';
import 'package:rocis_schedule/features/calendar_sync/services/sync_notifier.dart';
import 'package:rocis_schedule/features/calendar_sync/services/sync_scheduler.dart';
import 'package:rocis_schedule/features/calendar_sync/services/sync_store.dart';
import 'package:rocis_schedule/features/courses/course_provider.dart';
import 'package:rocis_schedule/shared/l10n/app_localizations.dart';
import 'package:rocis_schedule/features/calendar_sync/services/calendar_source.dart';
import 'package:rocis_schedule/features/calendar_sync/widgets/calendar_link_guide_sheet.dart';

class CalendarSyncSettingsScreen extends StatefulWidget {
  const CalendarSyncSettingsScreen({
    super.key,
    this.initialUrl,
    this.initialKind,
  });

  /// A link pasted on the first-launch welcome: filled in and synced at once.
  final String? initialUrl;

  /// Opens on this source (e.g. Afeka from the welcome) instead of the saved one.
  final SyncKind? initialKind;

  @override
  State<CalendarSyncSettingsScreen> createState() =>
      _CalendarSyncSettingsScreenState();
}

class _CalendarSyncSettingsScreenState
    extends State<CalendarSyncSettingsScreen> {
  final _config = SyncConfig();
  final _store = SyncStore();
  final _url = TextEditingController();
  SyncKind _kind = SyncKind.publicIcs;
  bool _busy = false;
  bool _hasCookie = false;

  /// The feed link carries a personal token, so it stays hidden in every mode
  /// until the user asks to see it.
  bool _showUrl = false;
  DateTime? _last;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  bool _initialHandled = false;

  Future<void> _load() async {
    final provider = context.read<CourseProvider>();
    // The setup is per device; it belongs to whoever saved it. Another
    // account on the same phone starts from a blank form.
    final owner = await _config.userId();
    final mine = owner == null || owner == provider.userId;
    final kind = mine ? await _config.kind() : SyncKind.off;
    final url = mine ? await _config.feedUrl() : null;
    final cookie = mine ? await _config.cookieHeader() : null;
    final source = mine ? await _config.buildSource() : null;
    final last = source == null ? null : await _store.lastSync(source.id);
    if (!mounted) return;
    setState(() {
      if (kind != SyncKind.off) _kind = kind;
      if (widget.initialKind != null) _kind = widget.initialKind!;
      _url.text = url ?? '';
      _hasCookie = cookie != null;
      _last = last;
    });
    final initial = widget.initialUrl;
    if (initial != null && !_initialHandled) {
      _initialHandled = true;
      setState(() {
        _kind = SyncKind.publicIcs;
        _url.text = initial;
      });
      await _syncNow(provider);
    }
  }

  Future<bool> _save(CourseProvider provider) async {
    final url = normalizeFeedUrl(_url.text);
    if (url == null) return false;
    if (_url.text.trim() != url.toString()) _url.text = url.toString();
    await _config.enable(
      kind: _kind,
      userId: provider.userId,
      feedUrl: url.toString(),
    );
    return true;
  }

  Future<void> _signIn(CourseProvider provider) async {
    if (!await _save(provider) || !mounted) return;
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => AfekaLoginScreen(
          feedUrl: normalizeFeedUrl(_url.text)!,
          config: _config,
        ),
      ),
    );
    if (ok == true) {
      await SyncScheduler.registerPeriodic();
      await _load();
      if (mounted) await _syncNow(provider);
    }
  }

  Future<void> _syncNow(CourseProvider provider) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    if (!await _save(provider)) return;
    setState(() => _busy = true);
    try {
      final source = await _config.buildSource();
      if (source == null) return;
      final service = CalendarSyncService(
        provider,
        _store,
        cancelledLabel: l10n.translate('calendar_sync_cancelled'),
        autoCreateCourses: false,
      );
      final result = await service.run(
        source,
        LocalSyncNotifier(l10n.translate),
      );
      if (_kind == SyncKind.publicIcs) await SyncScheduler.registerPeriodic();
      final first = result.summary;
      if (first != null) {
        await _finishApply(
          provider,
          service,
          source.id,
          first,
          () async =>
              (await service.run(source, _SilentNotifier())).summary ?? first,
        );
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(switch (result.status) {
            SyncRunStatus.ok => l10n.translate('calendar_sync_done'),
            SyncRunStatus.needsLogin => l10n.translate(
              'calendar_sync_needs_login',
            ),
            SyncRunStatus.failed => l10n.translate('calendar_sync_failed'),
          }),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
      await _load();
    }
  }

  /// After an apply: lets the user match calendar courses that matched none of
  /// theirs (then re-applies via [rerun]) and offers to replace their weekly
  /// sessions once. Returns the summary of the last apply.
  Future<SyncSummary> _finishApply(
    CourseProvider provider,
    CalendarSyncService service,
    String sourceId,
    SyncSummary summary,
    Future<SyncSummary> Function() rerun,
  ) async {
    var s = summary;
    if (s.unmappedCourses.isNotEmpty && mounted) {
      final chosen = await _mapCourses(provider, s.unmappedCourses);
      if (chosen != null) {
        final map = await _store.loadCourseMap(sourceId)
          ..addAll(chosen);
        await _store.saveCourseMap(sourceId, map);
        s = await rerun();
      }
    }
    if (s.replaceCandidates.isNotEmpty && mounted) {
      await _offerReplace(
        service,
        s.replaceCandidates.map((e) => e.id).toList(),
      );
      await _store.setReplaceHandled(sourceId);
    }
    return s;
  }

  /// Web: there is no in-app sign-in, so the user imports the calendar file
  /// they downloaded from Afeka (or any .ics). Same matching and change
  /// handling as the phone's sync; uses the Afeka source id so ids agree with
  /// a phone that syncs the same calendar.
  Future<void> _importFile(CourseProvider provider) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['ics'],
    );
    if (files.isEmpty) return;
    final bytes = await files.first.readAsBytes();
    final body = utf8.decode(bytes, allowMalformed: true);
    if (!FeedParser.looksLikeCalendar(body)) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.translate('calendar_sync_failed'))),
      );
      return;
    }
    final entries = FeedParser.parse(body);
    const sourceId = 'afeka';
    setState(() => _busy = true);
    try {
      final service = CalendarSyncService(
        provider,
        _store,
        cancelledLabel: l10n.translate('calendar_sync_cancelled'),
        autoCreateCourses: false,
      );
      final first = await service.applyEntries(sourceId, entries);
      await _finishApply(
        provider,
        service,
        sourceId,
        first,
        () => service.applyEntries(sourceId, entries),
      );
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.translate('calendar_sync_done'))),
      );
    } on FeedLooksEmpty {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.translate('calendar_sync_failed'))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
      await _load();
    }
  }

  /// Asks which of the user's courses each calendar course belongs to.
  /// Returns calendar name -> course id ('' = new course), or null if dismissed.
  Future<Map<String, String>?> _mapCourses(
    CourseProvider provider,
    List<String> names,
  ) {
    final l10n = AppLocalizations.of(context)!;
    final chosen = {for (final n in names) n: ''};
    return showDialog<Map<String, String>>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(l10n.translate('calendar_sync_map_title')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.translate('calendar_sync_map_body')),
                for (final n in names) ...[
                  const SizedBox(height: 12),
                  Text(n, style: const TextStyle(fontWeight: FontWeight.w600)),
                  DropdownButton<String>(
                    isExpanded: true,
                    value: chosen[n],
                    items: [
                      DropdownMenuItem(
                        value: '',
                        child: Text(l10n.translate('calendar_sync_map_new')),
                      ),
                      for (final c in provider.courses)
                        DropdownMenuItem(
                          value: c.id,
                          child: Text(c.name, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) => setLocal(() => chosen[n] = v ?? ''),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx, chosen),
              child: Text(l10n.translate('apply')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _offerReplace(CalendarSyncService svc, List<String> ids) async {
    final l10n = AppLocalizations.of(context)!;
    final replace = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.translate('calendar_sync_replace_title')),
        content: Text(l10n.translate('calendar_sync_replace_body')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.translate('calendar_sync_keep')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.translate('calendar_sync_replace')),
          ),
        ],
      ),
    );
    if (replace == true) await svc.applyReplacement(ids);
  }

  Future<void> _turnOff() async {
    await _config.disable();
    await SyncScheduler.cancel();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final provider = context.read<CourseProvider>();
    final last = _last == null
        ? l10n.translate('calendar_sync_never')
        : DateFormat('d/M/y HH:mm').format(_last!);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.translate('calendar_sync'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (kIsWeb)
            ..._webBody(l10n, provider, last)
          else ...[
            SegmentedButton<SyncKind>(
              segments: [
                ButtonSegment(
                  value: SyncKind.publicIcs,
                  label: Text(l10n.translate('calendar_sync_public')),
                ),
                ButtonSegment(
                  value: SyncKind.afeka,
                  label: Text(l10n.translate('calendar_sync_afeka')),
                ),
              ],
              selected: {_kind},
              onSelectionChanged: (s) => setState(() => _kind = s.first),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _url,
              keyboardType: TextInputType.url,
              autocorrect: false,
              obscureText: !_showUrl,
              decoration: InputDecoration(
                labelText: l10n.translate('calendar_sync_feed_url'),
                border: const OutlineInputBorder(),
                suffixIcon: IconButton(
                  tooltip: l10n.translate(
                    _showUrl
                        ? 'calendar_sync_hide_link'
                        : 'calendar_sync_show_link',
                  ),
                  icon: Icon(
                    _showUrl
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                  ),
                  onPressed: () => setState(() => _showUrl = !_showUrl),
                ),
              ),
            ),
            if (_kind == SyncKind.publicIcs)
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: TextButton.icon(
                  onPressed: () => CalendarLinkGuideSheet.show(context),
                  icon: const Icon(Icons.info_outline_rounded, size: 18),
                  label: Text(l10n.translate('cal_guide_title')),
                ),
              ),
            const SizedBox(height: 16),
            if (_kind == SyncKind.afeka)
              FilledButton.icon(
                onPressed: _busy ? null : () => _signIn(provider),
                icon: const Icon(Icons.login_rounded),
                label: Text(l10n.translate('calendar_sync_sign_in')),
              ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: _busy || (_kind == SyncKind.afeka && !_hasCookie)
                  ? null
                  : () => _syncNow(provider),
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded),
              label: Text(l10n.translate('calendar_sync_now')),
            ),
            const SizedBox(height: 16),
            Text('${l10n.translate('calendar_sync_last')}: $last'),
            const SizedBox(height: 16),
            TextButton(
              onPressed: _turnOff,
              child: Text(l10n.translate('calendar_sync_off')),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _webBody(
    AppLocalizations l10n,
    CourseProvider provider,
    String last,
  ) => [
    Text(l10n.translate('calendar_sync_web_hint')),
    const SizedBox(height: 16),
    FilledButton.icon(
      onPressed: _busy ? null : () => _importFile(provider),
      icon: _busy
          ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.upload_file_rounded),
      label: Text(l10n.translate('calendar_sync_import_file')),
    ),
    const SizedBox(height: 16),
    Text('${l10n.translate('calendar_sync_last')}: $last'),
  ];
}

/// Used for the re-run after the user maps courses: nothing to announce.
class _SilentNotifier implements SyncNotifier {
  @override
  Future<void> changes(List<SyncChange> changes) async {}

  @override
  Future<void> loginExpired() async {}
}
