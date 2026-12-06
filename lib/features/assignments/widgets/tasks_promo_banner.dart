import 'package:flutter/material.dart';
import 'package:rocis_schedule/shared/l10n/app_localizations.dart';
import 'package:rocis_schedule/shared/services/cross_app_bridge_service.dart';
import 'package:rocis_schedule/shared/widgets/glass_container.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A one-time card suggesting ROCIs Tasks for the to-dos that are not
/// schoolwork. Hidden once dismissed, opened, or when Tasks is installed.
class TasksPromoBanner extends StatefulWidget {
  const TasksPromoBanner({super.key});

  static const dismissedKey = 'tasks_promo_dismissed';

  @override
  State<TasksPromoBanner> createState() => _TasksPromoBannerState();
}

class _TasksPromoBannerState extends State<TasksPromoBanner> {
  bool _show = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(TasksPromoBanner.dismissedKey) ?? false) return;
      if (await CrossAppBridgeService.isRocisTasksInstalled()) return;
      if (mounted) setState(() => _show = true);
    } catch (_) {}
  }

  Future<void> _dismiss() async {
    setState(() => _show = false);
    try {
      (await SharedPreferences.getInstance()).setBool(
        TasksPromoBanner.dismissedKey,
        true,
      );
    } catch (_) {}
  }

  Future<void> _open() async {
    await _dismiss();
    await CrossAppBridgeService.openRocisTasks();
  }

  @override
  Widget build(BuildContext context) {
    if (!_show) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: GlassContainer(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.translate('tasks_promo_title'),
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              l10n.translate('tasks_promo_body'),
              style: theme.textTheme.bodySmall,
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: _dismiss,
                  child: Text(l10n.translate('tasks_promo_later')),
                ),
                TextButton(
                  onPressed: _open,
                  child: Text(l10n.translate('tasks_promo_cta')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
