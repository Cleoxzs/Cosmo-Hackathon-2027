import 'dart:convert';
import 'package:http/http.dart' as http;

/// Hasil pencarian sejarah dalam bahasa Inggris dari Wikipedia.
class HistoricalRecord {
  const HistoricalRecord({
    required this.found,
    required this.title,
    required this.subtitle,
    required this.summary,
    this.thumbnailUrl,
    this.sourceUrl,
  });

  final bool found;
  final String title;
  final String subtitle;
  final String summary;
  final String? thumbnailUrl;
  final String? sourceUrl;

  factory HistoricalRecord.notKnown([String? searchedQuery]) {
    final suffix = searchedQuery != null && searchedQuery.trim().isNotEmpty
        ? ' for "${searchedQuery.trim()}".'
        : '.';
    return HistoricalRecord(
      found: false,
      title: 'History Not Known',
      subtitle: 'Unverified or uncatalogued subject',
      summary:
          'History not known$suffix Try entering a historical figure, artwork, or monument name (e.g., Leonardo da Vinci, Mona Lisa, Great Wall of China, Terracotta Army) to load its English historical record.',
    );
  }
}

/// Mengambil informasi sejarah asli dalam bahasa Inggris dari Wikipedia REST API.
class HistoryLookupService {
  static const Map<String, String> _headers = {
    'User-Agent': 'ArtifactTone/1.0 (CosmoHackathon2027)',
    'Accept': 'application/json',
  };

  /// Mencari artikel sejarah berbahasa Inggris berdasarkan [query].
  /// Mengembalikan [HistoricalRecord.notKnown] jika tidak ditemukan atau offline.
  Future<HistoricalRecord> lookupHistory(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return HistoricalRecord.notKnown();
    }

    try {
      final searchUri = Uri.https('en.wikipedia.org', '/w/api.php', {
        'action': 'query',
        'list': 'search',
        'srsearch': trimmed,
        'srlimit': '1',
        'format': 'json',
      });

      final searchRes = await http
          .get(searchUri, headers: _headers)
          .timeout(const Duration(seconds: 8));
      if (searchRes.statusCode != 200) {
        return HistoricalRecord.notKnown(trimmed);
      }

      final searchJson = jsonDecode(searchRes.body) as Map<String, dynamic>;
      final queryObj = searchJson['query'] as Map<String, dynamic>?;
      final results = queryObj?['search'] as List<dynamic>?;
      if (results == null || results.isEmpty) {
        return HistoricalRecord.notKnown(trimmed);
      }

      final topTitle = (results.first as Map<String, dynamic>)['title'] as String?;
      if (topTitle == null || topTitle.isEmpty) {
        return HistoricalRecord.notKnown(trimmed);
      }

      final encodedTitle = Uri.encodeComponent(topTitle.replaceAll(' ', '_'));
      final summaryUri = Uri.parse(
        'https://en.wikipedia.org/api/rest_v1/page/summary/$encodedTitle',
      );
      final summaryRes = await http
          .get(summaryUri, headers: _headers)
          .timeout(const Duration(seconds: 8));
      if (summaryRes.statusCode != 200) {
        return HistoricalRecord.notKnown(trimmed);
      }

      final data = jsonDecode(summaryRes.body) as Map<String, dynamic>;
      final extract = (data['extract'] as String?)?.trim();
      if (extract == null || extract.isEmpty) {
        return HistoricalRecord.notKnown(trimmed);
      }

      final thumbnail =
          (data['thumbnail'] as Map<String, dynamic>?)?['source'] as String?;
      final contentUrls = data['content_urls'] as Map<String, dynamic>?;
      final desktopUrl =
          (contentUrls?['desktop'] as Map<String, dynamic>?)?['page'] as String?;

      return HistoricalRecord(
        found: true,
        title: (data['title'] as String?) ?? topTitle,
        subtitle:
            (data['description'] as String?) ?? 'Historical Archive Record',
        summary: extract,
        thumbnailUrl: thumbnail,
        sourceUrl: desktopUrl,
      );
    } catch (_) {
      return HistoricalRecord.notKnown(trimmed);
    }
  }
}
