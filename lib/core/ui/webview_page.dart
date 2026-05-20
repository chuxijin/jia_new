import 'dart:async';

import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// 内置网页浏览器
class WebViewPage extends StatefulWidget {
  /// 创建页面
  const WebViewPage({
    required this.url,
    this.title,
    super.key,
  });

  /// 网页地址
  final String url;

  /// 页面标题
  final String? title;

  @override
  State<WebViewPage> createState() => _WebViewPageState();
}

class _WebViewPageState extends State<WebViewPage> {
  late final WebViewController _controller;
  var _progress = 0;
  var _canGoBack = false;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted) // ignore: discarded_futures, cascade中无法await
      ..setNavigationDelegate( // ignore: discarded_futures, cascade中无法await
        NavigationDelegate(
          onProgress: (progress) {
            setState(() => _progress = progress);
          },
          onPageStarted: (_) {
            setState(() => _progress = 0);
          },
          onPageFinished: (_) async {
            setState(() => _progress = 100);
            final canGoBack = await _controller.canGoBack();
            setState(() => _canGoBack = canGoBack);
          },
          onWebResourceError: (error) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('加载失败: ${error.description}')),
              );
            }
          },
        ),
      );
    unawaited(_controller.loadRequest(Uri.parse(widget.url)));
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: !_canGoBack,
      onPopInvokedWithResult: (didPop, _) async {
        if (!didPop && _canGoBack) {
          await _controller.goBack();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.title ?? '网页'),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () => unawaited(_controller.reload()),
            ),
            IconButton(
              icon: const Icon(Icons.open_in_browser),
              onPressed: () {
                // 可以用 url_launcher 在外部浏览器打开
              },
            ),
          ],
        ),
        body: Column(
          children: [
            // 进度条
            if (_progress < 100)
              LinearProgressIndicator(
                value: _progress / 100,
                backgroundColor: colorScheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation(colorScheme.primary),
              ),
            // WebView
            Expanded(
              child: WebViewWidget(controller: _controller),
            ),
          ],
        ),
      ),
    );
  }
}
