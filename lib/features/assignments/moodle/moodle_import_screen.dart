import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:rocis_schedule/features/assignments/assignment_provider.dart';
import 'package:rocis_schedule/features/assignments/moodle/moodle_import.dart';
import 'package:rocis_schedule/features/assignments/moodle/moodle_import_provider.dart';
import 'package:rocis_schedule/features/courses/course_provider.dart';
import 'package:rocis_schedule/shared/l10n/app_localizations.dart';
import 'package:rocis_schedule/shared/widgets/glass_container.dart';

/// Connect a Moodle calendar link (or, on web, import its file) and say yes
/// or no to each assignment found in it.
class MoodleImportScreen extends StatefulWidget {
  const MoodleImportScreen({super.key});

  @override
  State<MoodleImportScreen> createState() => _MoodleImportScreenState();
}

class _MoodleImportScreenState extends State<MoodleImportScreen> {
  final _url = TextEditingController();
  bool _editingUrl = false;
  bool _saving = false;

  /// Choices per event uid: ticked, and the course it goes to.
  final Map<String, bool> _ticked = {};
  final Map<String, String?> _course = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final moodle = context.read<MoodleImportProvider>();
      moodle.load().then((_) {
        if (!mounted || kIsWeb) return;
        if (moodle.hasUrl && !moodle.checkedOnce && !moodle.checking) {
          moodle.check(context.read<AssignmentProvider>());
        }
      });
    });
  }

  @override
  void dispose() {
    _url.dispose();
    super.dispose();
  }

  String _fill(String text, Map<String, String> values) {
    values.forEach((k, v) => text = text.replaceAll('{$k}', v));
    return text;
  }

  Future<void> _saveUrl() async {
    final moodle = context.read<MoodleImportProvider>();
    final assignments = context.read<AssignmentProvider>();
    setState(() => _saving = true);
    final ok = await moodle.setUrl(_url.text, assignments);
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (ok) {
        _editingUrl = false;
        _url.clear();
      }
    });
  }

  Future<void> _removeUrl() async {
    await context.read<MoodleImportProvider>().setUrl(
      null,
      context.read<AssignmentProvider>(),
    );
    if (mounted) setState(() => _editingUrl = false);
  }

  Future<void> _importFile() async {
    final moodle = context.read<MoodleImportProvider>();
    final assignments = context.read<AssignmentProvider>();
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['ics'],
    );
    if (files.isEmpty) return;
    final bytes = await files.first.readAsBytes();
    await moodle.checkFile(
      utf8.decode(bytes, allowMalformed: true),
      assignments,
    );
  }

  Future<void> _decide(List<MoodleCandidate> offered) async {
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final accepted = <String, String>{
      for (final c in offered)
        if (_isTicked(c) && _courseOf(c) != null) c.uid: _courseOf(c)!,
    };
    setState(() => _saving = true);
    final added = await context.read<MoodleImportProvider>().decide(
      offered: offered,
      accepted: accepted,
      assignments: context.read<AssignmentProvider>(),
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      _ticked.clear();
      _course.clear();
    });
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          _fill(l10n.translate('moodle_added'), {'count': '$added'}),
        ),
      ),
    );
  }

  bool _isTicked(MoodleCandidate c) =>
      _ticked[c.uid] ?? (c.isDeadline && c.courseId != null);

  String? _courseOf(MoodleCandidate c) =>
      _course.containsKey(c.uid) ? _course[c.uid] : c.courseId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final moodle = context.watch<MoodleImportProvider>();
    final courses = context.watch<CourseProvider>().courses;
    final assignments = context.watch<AssignmentProvider>().assignments;
    final offered = moodle.pending(courses, assignments);
    final locale = Localizations.localeOf(context).toString();
    final chosen = offered
        .where((c) => _isTicked(c) && _courseOf(c) != null)
        .length;

    final setup = <Widget>[
      if (kIsWeb) ...[
        Text(l10n.translate('moodle_web_hint')),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _importFile,
          icon: const Icon(Icons.upload_file_rounded),
          label: Text(l10n.translate('moodle_import_file')),
        ),
      ] else if (!moodle.hasUrl || _editingUrl) ...[
        Text(l10n.translate('moodle_setup_steps')),
        const SizedBox(height: 12),
        TextField(
          controller: _url,
          keyboardType: TextInputType.url,
          autocorrect: false,
          obscureText: true,
          decoration: InputDecoration(
            labelText: l10n.translate('moodle_url'),
            border: const OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: _saving ? null : _saveUrl,
          child: Text(l10n.translate('moodle_save_check')),
        ),
      ] else
        Row(
          children: [
            FilledButton.tonalIcon(
              onPressed: moodle.checking
                  ? null
                  : () => moodle.check(context.read<AssignmentProvider>()),
              icon: moodle.checking
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.sync_rounded),
              label: Text(l10n.translate('moodle_check_now')),
            ),
            const Spacer(),
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'change') setState(() => _editingUrl = true);
                if (v == 'remove') _removeUrl();
                if (v == 'again') moodle.resetDismissed();
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'change',
                  child: Text(l10n.translate('moodle_url')),
                ),
                PopupMenuItem(
                  value: 'again',
                  child: Text(l10n.translate('moodle_show_dismissed')),
                ),
                PopupMenuItem(
                  value: 'remove',
                  child: Text(l10n.translate('moodle_disconnect')),
                ),
              ],
            ),
          ],
        ),
      if (moodle.error != null) ...[
        const SizedBox(height: 12),
        Text(
          l10n.translate(
            moodle.error == MoodleError.notCalendar
                ? 'moodle_error_not_calendar'
                : 'moodle_error_network',
          ),
          style: TextStyle(color: theme.colorScheme.error),
        ),
      ],
      if (moodle.lastDueUpdates > 0) ...[
        const SizedBox(height: 12),
        Text(
          _fill(l10n.translate('moodle_due_updated'), {
            'count': '${moodle.lastDueUpdates}',
          }),
        ),
      ],
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.translate('moodle_import'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ...setup,
          const SizedBox(height: 16),
          if (moodle.checkedOnce && offered.isEmpty && moodle.error == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Center(child: Text(l10n.translate('moodle_none'))),
            ),
          for (final c in offered)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassContainer(
                padding: const EdgeInsets.fromLTRB(4, 4, 12, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CheckboxListTile(
                      value: _isTicked(c),
                      onChanged: (v) =>
                          setState(() => _ticked[c.uid] = v ?? false),
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(
                        c.title,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        [
                          DateFormat.MMMEd(locale).add_Hm().format(c.due),
                          if (c.courseHint.isNotEmpty) c.courseHint,
                        ].join('  ·  '),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.only(start: 56),
                      child: DropdownButton<String>(
                        value: _courseOf(c),
                        isExpanded: true,
                        hint: Text(l10n.translate('moodle_choose_course')),
                        items: [
                          for (final course in courses)
                            DropdownMenuItem(
                              value: course.id,
                              child: Text(
                                course.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (id) => setState(() {
                          _course[c.uid] = id;
                          _ticked[c.uid] = true;
                        }),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (offered.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              l10n.translate('moodle_unticked_note'),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _saving ? null : () => _decide(offered),
              child: Text(
                _fill(l10n.translate('moodle_import_n'), {'count': '$chosen'}),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
