import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:skylight/ui/core/theme/skylight_theme.dart';
import 'package:skylight/ui/core/widgets/sky_widgets.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Official external Shard Eruption calendar integrated into SkyLight.
final Uri skyShardsCalendarUri = Uri.parse(
  'https://sky-shards.com/en/shard-calendar',
);

/// Opens `https://sky-shards.com/en/shard-calendar` in the device's external browser.
Future<bool> openSkyShardsInBrowser() async {
  return launchUrl(skyShardsCalendarUri, mode: LaunchMode.externalApplication);
}

/// Embedded in-app WebView for `sky-shards.com` on Android/iOS, with a clean
/// browser-launcher fallback on Web, Desktop, and headless widget tests.
class ShardCalendarPanel extends StatefulWidget {
  const ShardCalendarPanel({super.key});

  @override
  State<ShardCalendarPanel> createState() => _ShardCalendarPanelState();
}

class _ShardCalendarPanelState extends State<ShardCalendarPanel> {
  WebViewController? _controller;
  int _progress = 0;
  String? _loadError;

  bool get _supportsEmbeddedWebView {
    if (kIsWeb) return false;
    final isMobile =
        defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
    return isMobile && WebViewPlatform.instance != null;
  }

  @override
  void initState() {
    super.initState();
    if (_supportsEmbeddedWebView) {
      _initController();
    }
  }

  void _initController() {
    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(SkyColors.darkCanvas)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (progress) {
            if (!mounted) return;
            setState(() => _progress = progress);
          },
          onPageStarted: (_) {
            if (!mounted) return;
            setState(() => _loadError = null);
          },
          onWebResourceError: (error) {
            if (!mounted) return;
            if (error.isForMainFrame ?? true) {
              setState(() => _loadError = error.description);
            }
          },
        ),
      )
      ..loadRequest(skyShardsCalendarUri);
    _controller = controller;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = _controller;

    if (controller == null) {
      return _ExternalFallbackCard(theme: theme);
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          child: SkyCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              children: [
                const Icon(
                  Icons.diamond_outlined,
                  size: 18,
                  color: SkyColors.shardRed,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'sky-shards.com • Live Calendar',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Reload calendar',
                  icon: const Icon(Icons.refresh, size: 18),
                  onPressed: () {
                    setState(() => _loadError = null);
                    controller.reload();
                  },
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  tooltip: 'Open in browser',
                  icon: const Icon(Icons.open_in_new, size: 18),
                  onPressed: openSkyShardsInBrowser,
                ),
              ],
            ),
          ),
        ),
        if (_progress > 0 && _progress < 100)
          LinearProgressIndicator(value: _progress / 100.0, minHeight: 2),
        Expanded(
          child: _loadError != null
              ? _WebErrorFallback(
                  error: _loadError!,
                  onRetry: () {
                    setState(() => _loadError = null);
                    controller.loadRequest(skyShardsCalendarUri);
                  },
                )
              : ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(14),
                  ),
                  child: WebViewWidget(controller: controller),
                ),
        ),
      ],
    );
  }
}

/// Dedicated pushed page for opening the live Shard Calendar directly from Today.
class ShardCalendarPage extends StatelessWidget {
  const ShardCalendarPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shard Calendar'),
        actions: [
          IconButton(
            tooltip: 'Open in browser',
            icon: const Icon(Icons.open_in_new),
            onPressed: openSkyShardsInBrowser,
          ),
        ],
      ),
      body: const ShardCalendarPanel(),
    );
  }
}

class _ExternalFallbackCard extends StatelessWidget {
  const _ExternalFallbackCard({required this.theme});

  final ThemeData theme;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        SkyCard(
          borderColor: SkyColors.shardRed.withValues(alpha: 0.45),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const StatusPill(
                label: 'LIVE SHARD CALENDAR',
                color: SkyColors.shardRed,
                icon: Icons.diamond_outlined,
              ),
              const SizedBox(height: 12),
              Text(
                'Sky Shards Calendar',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Shard eruption schedules are powered directly by sky-shards.com '
                'so you always get accurate Black/Red shard dates, realms, and landing times.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                skyShardsCalendarUri.toString(),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: openSkyShardsInBrowser,
                  icon: const Icon(Icons.open_in_new, size: 18),
                  label: const Text('Open sky-shards.com'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WebErrorFallback extends StatelessWidget {
  const _WebErrorFallback({required this.error, required this.onRetry});

  final String error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SkyCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.wifi_off_rounded,
                size: 36,
                color: SkyColors.shardRed,
              ),
              const SizedBox(height: 12),
              Text(
                'Could not load sky-shards.com',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                error,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Retry'),
                  ),
                  FilledButton.icon(
                    onPressed: openSkyShardsInBrowser,
                    icon: const Icon(Icons.open_in_new, size: 18),
                    label: const Text('Open Browser'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
