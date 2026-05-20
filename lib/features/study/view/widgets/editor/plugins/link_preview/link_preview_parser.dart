import 'package:flutter/rendering.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

/// 链接预览数据
class LinkPreviewData {
  const LinkPreviewData({this.title, this.description, this.imageUrl});

  final String? title;
  final String? description;
  final String? imageUrl;
}

/// 轻量级 OG 标签解析器
class LinkPreviewParser {
  LinkPreviewParser({required this.url});

  final String url;
  LinkPreviewData? data;

  Future<void> fetch() async {
    try {
      final uri = Uri.parse(url);
      final response = await http.get(uri, headers: {
        'User-Agent': 'Mozilla/5.0 (compatible; LinkPreview/1.0)',
      }).timeout(const Duration(seconds: 8));

      if (response.statusCode != 200) {
        data = null;
        return;
      }

      final document = html_parser.parse(response.body);
      final metaTags = document.getElementsByTagName('meta');

      String? ogTitle;
      String? ogDescription;
      String? ogImage;
      String? htmlTitle;

      for (final meta in metaTags) {
        final property = meta.attributes['property'] ?? '';
        final name = meta.attributes['name'] ?? '';
        final content = meta.attributes['content'] ?? '';

        if (property == 'og:title' || name == 'og:title') {
          ogTitle = content;
        } else if (property == 'og:description' || name == 'og:description') {
          ogDescription = content;
        } else if (property == 'og:image' || name == 'og:image') {
          ogImage = content;
        } else if (name == 'description' && ogDescription == null) {
          ogDescription = content;
        }
      }

      // fallback title from <title> tag
      final titleElement = document.getElementsByTagName('title');
      if (titleElement.isNotEmpty) {
        htmlTitle = titleElement.first.text.trim();
      }

      data = LinkPreviewData(
        title: ogTitle ?? htmlTitle,
        description: ogDescription,
        imageUrl: ogImage,
      );
    } catch (e) {
      debugPrint('LinkPreviewParser error: $e');
      data = null;
    }
  }
}
