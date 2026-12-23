import 'package:denuanime/features/common/presentation/error_retry.dart';
import 'package:denuanime/theme/dark_mode.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class AppWebView extends StatefulWidget {
  final String url;

  const AppWebView({super.key, required this.url});

  @override
  State<AppWebView> createState() => _AppWebViewState();
}

class _AppWebViewState extends State<AppWebView> {
  late final WebViewController _controller;

  bool _isLoading = true;
  bool _hasError = false;

  // the page that failed, which may not be the first one
  late Uri _lastUri = _secure(Uri.parse(widget.url));

  // both phones block plain http pages, and some of the API's links use it
  static Uri _secure(Uri uri) =>
      uri.isScheme('http') ? uri.replace(scheme: 'https') : uri;

  @override
  void initState() {
    super.initState();

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..enableZoom(true)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            if (!mounted) return;
            _lastUri = _secure(Uri.tryParse(url) ?? _lastUri);
            setState(() {
              _isLoading = true;
              _hasError = false;
            });
          },
          onPageFinished: (_) {
            if (!mounted) return;
            setState(() {
              _isLoading = false;
            });
          },
          onWebResourceError: (error) {
            // a broken image or script shouldn't hide the whole page
            if (error.isForMainFrame == false || !mounted) return;
            setState(() {
              _isLoading = false;
              _hasError = true;
            });
          },
          onHttpError: (_) {
            // the site shows its own error page, so just stop the spinner
            if (mounted) setState(() => _isLoading = false);
          },
        ),
      )
      ..loadRequest(_lastUri);
  }

  @override
  Widget build(BuildContext context) {
    // Android back goes to the previous web page first, then closes the browser.
    // On iOS that would also block the swipe back, which just closes it.
    return PopScope(
      canPop: Theme.of(context).platform == TargetPlatform.iOS,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _controller.canGoBack()) {
          await _controller.goBack();
        } else if (context.mounted) {
          Navigator.pop(context);
        }
      },
      child: Scaffold(
        backgroundColor: secondary,
        appBar: AppBar(
          backgroundColor: secondary,
          title: const Text('In-app Browser'),
          leading: IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.pop(context),
          ),
        ),
        body: SafeArea(
          top: false,
          child: Stack(
            children: [
              WebViewWidget(controller: _controller),

              if (_isLoading) const Center(child: CircularProgressIndicator()),

              if (_hasError)
                ColoredBox(
                  color: secondary,
                  child: ErrorRetry(
                    message: 'Cannot load website',
                    // not reload(): on iOS that does nothing when no page has
                    // loaded yet
                    onRetry: () => _controller.loadRequest(_lastUri),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
