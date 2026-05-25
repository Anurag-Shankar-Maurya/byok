import 'package:http/http.dart' as http;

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
        return [];
      }

      final html = resp.body;
      final results = <SearchResult>[];

      // Parse DuckDuckGo HTML results using RegExp.
      // DuckDuckGo HTML format:
      // <div class="result results_links results_links_deep web-result ">
      //   <a class="result__a" href="URL">Title</a>
      //   <a class="result__snippet" href="...">Snippet</a>
      // </div>
      
      final resultBlockRegex = RegExp(
        r'<div[^>]*class="[^"]*web-result[^"]*"[^>]*>(.*?)</div>\s*</div>',
        dotAll: true,
        caseSensitive: false,
      );

      final titleRegex = RegExp(
        r'<a[^>]*class="result__a"[^>]*href="([^"]*)"[^>]*>(.*?)</a>',
        dotAll: true,
        caseSensitive: false,
      );

      final snippetRegex = RegExp(
        r'<a[^>]*class="result__snippet"[^>]*>(.*?)</a>',
        dotAll: true,
        caseSensitive: false,
      );

      for (final blockMatch in resultBlockRegex.allMatches(html)) {
        final blockContent = blockMatch.group(1) ?? '';

        final titleMatch = titleRegex.firstMatch(blockContent);
        final snippetMatch = snippetRegex.firstMatch(blockContent);

        if (titleMatch != null) {
          var rawUrl = titleMatch.group(1) ?? '';
          var title = _cleanHtml(titleMatch.group(2) ?? '');
          var snippet = _cleanHtml(snippetMatch?.group(1) ?? '');

          // Resolve redirection links if any
          if (rawUrl.startsWith('//duckduckgo.com/l/?kh=-1&uddg=')) {
            final queryParam = rawUrl.split('uddg=').last;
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

        if (results.length >= 5) break; // Limit to top 5 results for optimal context limits
      }

      // Fallback: If scraping failed due to markup changes, try basic text parsing
      if (results.isEmpty) {
        return _searchFallback(html);
      }

      return results;
    } catch (_) {
      return [];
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
}
