import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:html/parser.dart' as hp;

class SearchResult {
  final String title;
  final String snippet;
  final String url;
  const SearchResult({required this.title, required this.snippet, required this.url});

  Map<String, dynamic> toJson() => {'title': title, 'snippet': snippet, 'url': url};

  factory SearchResult.fromJson(Map<String, dynamic> j) => SearchResult(
        title: j['title'] ?? '',
        snippet: j['snippet'] ?? '',
        url: j['url'] ?? '',
      );
}

class ToolEngine {
  static const _searchUrl = 'https://html.duckduckgo.com/html/?q=';

  /// Performs a search on DuckDuckGo using its free HTML search endpoint.
  /// Standard User-Agent is sent to avoid scraping bans.
  static Future<List<SearchResult>> searchWeb(String query) async {
    try {
      final url = Uri.parse('$_searchUrl${Uri.encodeComponent(query)}');
      final resp = await http.get(url, headers: {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
        'Accept': 'text/html,application/xhtml+xml,application/xml;q=0.9,image/webp,*/*;q=0.8',
        'Accept-Language': 'en-US,en;q=0.5',
      });

      if (resp.statusCode != 200) {
        throw Exception('Server returned status code ${resp.statusCode}');
      }

      final html = resp.body;
      final results = <SearchResult>[];

      // Parse DuckDuckGo HTML results using html parser
      final document = hp.parse(html);
      final elements = document.querySelectorAll('.result');
      for (final el in elements) {
        final aTag = el.querySelector('.result__a');
        final snippetTag = el.querySelector('.result__snippet');
        if (aTag != null) {
          var rawUrl = aTag.attributes['href'] ?? '';
          var title = _cleanHtml(aTag.text);
          var snippet = snippetTag != null ? _cleanHtml(snippetTag.text) : '';

          // Resolve redirection links if any
          if (rawUrl.startsWith('//duckduckgo.com/l/?kh=-1&uddg=')) {
            final queryParam = rawUrl.split('uddg=').last;
            rawUrl = Uri.decodeComponent(queryParam);
          } else if (rawUrl.contains('uddg=')) {
            final queryParam = rawUrl.split('uddg=').last.split('&').first;
            rawUrl = Uri.decodeComponent(queryParam);
          }

          if (title.isNotEmpty && snippet.isNotEmpty) {
            results.add(SearchResult(
              title: title,
              snippet: snippet,
              url: rawUrl,
            ));
          }
        }
        if (results.length >= 5) break;
      }

      // Fallback: If scraping failed due to markup changes, try basic text parsing
      if (results.isEmpty) {
        return _searchFallback(html);
      }

      return results;
    } catch (e) {
      rethrow;
    }
  }

  static String _cleanHtml(String text) {
    return text
        .replaceAll(RegExp(r'<[^>]*>'), '') // Strip HTML tags
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&#x27;', "'")
        .replaceAll('&#39;', "'")
        .trim();
  }

  static List<SearchResult> _searchFallback(String html) {
    final results = <SearchResult>[];
    // Very simple fallback matching anchors with result__a class
    final simpleRegex = RegExp(
      r'<a class="result__a" href="([^"]*)">(.*?)</a>.*?<a class="result__snippet"[^>]*>(.*?)</a>',
      dotAll: true,
      caseSensitive: false,
    );

    for (final m in simpleRegex.allMatches(html)) {
      final url = Uri.decodeFull(m.group(1) ?? '').split('uddg=').last;
      final title = _cleanHtml(m.group(2) ?? '');
      final snippet = _cleanHtml(m.group(3) ?? '');
      if (title.isNotEmpty && snippet.isNotEmpty) {
        results.add(SearchResult(title: title, snippet: snippet, url: url));
      }
      if (results.length >= 5) break;
    }
    return results;
  }

  /// Searches Wikipedia using the official OpenSearch API.
  static Future<List<SearchResult>> searchWikipedia(String query) async {
    try {
      final url = Uri.parse(
          'https://en.wikipedia.org/w/api.php?action=opensearch&search=${Uri.encodeComponent(query)}&limit=5&namespace=0&format=json');
      final resp = await http.get(url, headers: {
        'User-Agent': 'BYOK-Client/1.0 (Contact: byok-app; Serverless AI Chat Client)',
      });

      if (resp.statusCode != 200) {
        throw Exception('Server returned status code ${resp.statusCode}');
      }

      final data = jsonDecode(resp.body);
      if (data is List && data.length >= 4) {
        final titles = data[1] as List;
        final snippets = data[2] as List;
        final urls = data[3] as List;

        final results = <SearchResult>[];
        for (int i = 0; i < titles.length; i++) {
          final title = titles[i]?.toString() ?? '';
          final snippet = snippets[i]?.toString() ?? '';
          final link = urls[i]?.toString() ?? '';

          if (title.isNotEmpty) {
            results.add(SearchResult(
              title: title,
              snippet: snippet.isNotEmpty ? snippet : 'Wikipedia article for $title.',
              url: link,
            ));
          }
        }
        return results;
      }
      return [];
    } catch (e) {
      rethrow;
    }
  }
}
