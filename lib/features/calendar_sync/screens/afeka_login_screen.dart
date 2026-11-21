import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:rocis_schedule/features/calendar_sync/services/calendar_source.dart';
import 'package:rocis_schedule/features/calendar_sync/services/sync_config.dart';
import 'package:rocis_schedule/shared/l10n/app_localizations.dart';

/// Opens the Afeka feed link in a browser so the user can sign in. Each time a
/// page finishes loading, the session cookies are tried against the feed; the
/// first time it returns a calendar they are saved and the screen closes with
/// `true`. Credentials are typed into Afeka's own page and never seen here.
///
/// If the page cannot load (bad server name, no connection, timeout), a
/// readable message naming the server replaces the browser's raw error page.
/// Only the host is ever shown or logged: the full link carries a token.
class AfekaLoginScreen extends StatefulWidget {
  final Uri feedUrl;
  final SyncConfig config;

  const AfekaLoginScreen({
    super.key,
    required this.feedUrl,
    required this.config,
  });

  @override
  State<AfekaLoginScreen> createState() => _AfekaLoginScreenState();
}

class _LoadError {
  final String host;
  final WebResourceErrorType type;
  const _LoadError(this.host, this.type);
}

class _AfekaLoginScreenState extends State<AfekaLoginScreen> {
  InAppWebViewController? _web;
  bool _checking = false;
  bool _done = false;
  _LoadError? _error;

  Future<void> _tryCapture() async {
    if (_checking || _done || _error != null) return;
    _checking = true;
    try {
      final cookies = await CookieManager.instance().getCookies(
        url: WebUri.uri(widget.feedUrl),
      );
      if (cookies.isEmpty) return;
      final header = cookies.map((c) => '${c.name}=${c.value}').join('; ');
      final result = await AfekaSource(
        widget.feedUrl,
        () async => header,
      ).fetch();
      if (result is FetchOk && mounted) {
        _done = true;
        await widget.config.saveCookieHeader(header);
        if (mounted) Navigator.of(context).pop(true);
      }
    } catch (_) {
      // Not signed in yet: keep the page open.
    } finally {
      _checking = false;
    }
  }

  void _onError(WebResourceRequest request, WebResourceError error) {
    // Sub-resources (images, trackers) failing must not hide a working page.
    if (request.isForMainFrame == false) return;
    final host = request.url.host.isNotEmpty
        ? request.url.host
        : widget.feedUrl.host;
    debugPrint('AfekaLogin: load failed host=$host type=${error.type}');
    if (mounted) setState(() => _error = _LoadError(host, error.type));
  }

  void _retry() {
    setState(() => _error = null);
    _web?.loadUrl(urlRequest: URLRequest(url: WebUri.uri(widget.feedUrl)));
  }

  String _message(AppLocalizations l10n, _LoadError e) {
    // The error types are static finals, not constants, so no switch.
    final t = e.type;
    final key = t == WebResourceErrorType.HOST_LOOKUP
        ? 'calendar_sync_error_host_lookup'
        : t == WebResourceErrorType.NOT_CONNECTED_TO_INTERNET
        ? 'calendar_sync_error_offline'
        : t == WebResourceErrorType.TIMEOUT
        ? 'calendar_sync_error_timeout'
        : 'calendar_sync_error_generic';
    return l10n.translate(key).replaceAll('{host}', e.host);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final error = _error;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.translate('calendar_sync_sign_in'))),
      body: Stack(
        children: [
          InAppWebView(
            initialUrlRequest: URLRequest(url: WebUri.uri(widget.feedUrl)),
            onWebViewCreated: (controller) => _web = controller,
            onLoadStop: (controller, url) => _tryCapture(),
            onDownloadStartRequest: (controller, request) => _tryCapture(),
            onReceivedError: (controller, request, error) =>
                _onError(request, error),
          ),
          if (error != null)
            Positioned.fill(
              child: ColoredBox(
                color: Theme.of(context).scaffoldBackgroundColor,
                child: _ErrorView(
                  title: l10n.translate('calendar_sync_error_title'),
                  host: error.host,
                  message: _message(l10n, error),
                  retryLabel: l10n.translate('calendar_sync_retry'),
                  editLabel: l10n.translate('calendar_sync_edit_link'),
                  onRetry: _retry,
                  onEdit: () => Navigator.of(context).pop(false),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String title;
  final String host;
  final String message;
  final String retryLabel;
  final String editLabel;
  final VoidCallback onRetry;
  final VoidCallback onEdit;

  const _ErrorView({
    required this.title,
    required this.host,
    required this.message,
    required this.retryLabel,
    required this.editLabel,
    required this.onRetry,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 56,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              host,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
              textDirection: TextDirection.ltr,
            ),
            const SizedBox(height: 12),
            Text(
              message,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                OutlinedButton(onPressed: onEdit, child: Text(editLabel)),
                FilledButton(onPressed: onRetry, child: Text(retryLabel)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
