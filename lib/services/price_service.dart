import 'dart:convert';
import 'package:http/http.dart' as http;

class HistoricalPricePoint {
  final DateTime date;
  final double close;

  HistoricalPricePoint({required this.date, required this.close});
}

class PriceService {
  static const int _cacheTtlSeconds = 300;
  final Map<String, _CacheEntry> _currentPriceCache = {};
  final Map<String, List<HistoricalPricePoint>> _historicalCache = {};

  Future<double?> fetchCurrentPrice(String ticker) async {
    final cached = _currentPriceCache[ticker.toUpperCase()];
    if (cached != null && !cached.isExpired) {
      return cached.price;
    }

    try {
      final uri = Uri.parse(
        'https://query1.finance.yahoo.com/v8/finance/chart/$ticker?range=1d&interval=1d',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) return null;

      final data = json.decode(response.body) as Map<String, dynamic>;
      final result = data['chart']?['result'] as List?;
      if (result == null || result.isEmpty) return null;

      final meta = result[0]['meta'] as Map<String, dynamic>?;
      final price = meta?['regularMarketPrice'];
      if (price == null) return null;

      final doublePrice = (price as num).toDouble();
      _currentPriceCache[ticker.toUpperCase()] = _CacheEntry(
        price: doublePrice,
        timestamp: DateTime.now(),
      );
      return doublePrice;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, double>> fetchCurrentPrices(List<String> tickers) async {
    final result = <String, double>{};
    for (final ticker in tickers) {
      final price = await fetchCurrentPrice(ticker);
      if (price != null) {
        result[ticker.toUpperCase()] = price;
      }
    }
    return result;
  }

  Future<List<HistoricalPricePoint>> fetchHistoricalPrices(
    String ticker,
    DateTime from,
    DateTime to,
  ) async {
    final key = ticker.toUpperCase();
    if (_historicalCache.containsKey(key)) {
      return _historicalCache[key]!;
    }

    try {
      final fromUnix = from.millisecondsSinceEpoch ~/ 1000;
      final toUnix = to.millisecondsSinceEpoch ~/ 1000;

      final uri = Uri.parse(
        'https://query1.finance.yahoo.com/v8/finance/chart/$key'
        '?period1=$fromUnix&period2=$toUnix&interval=1d',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) return [];

      final data = json.decode(response.body) as Map<String, dynamic>;
      final result = data['chart']?['result'] as List?;
      if (result == null || result.isEmpty) return [];

      final timestamps = result[0]['timestamp'] as List? ?? [];
      final quote = result[0]['indicators']?['quote'] as List?;
      if (quote == null || quote.isEmpty) return [];

      final closes = quote[0]['close'] as List? ?? [];

      final points = <HistoricalPricePoint>[];
      for (int i = 0; i < timestamps.length && i < closes.length; i++) {
        final ts = timestamps[i] as int;
        final close = closes[i];
        if (close != null) {
          points.add(HistoricalPricePoint(
            date: DateTime.fromMillisecondsSinceEpoch(ts * 1000, isUtc: true),
            close: (close as num).toDouble(),
          ));
        }
      }

      _historicalCache[key] = points;
      return points;
    } catch (_) {
      return [];
    }
  }

  double? getCachedPrice(String ticker) {
    final cached = _currentPriceCache[ticker.toUpperCase()];
    if (cached != null && !cached.isExpired) {
      return cached.price;
    }
    return null;
  }

  void clearCache() {
    _currentPriceCache.clear();
    _historicalCache.clear();
  }
}

class _CacheEntry {
  final double price;
  final DateTime timestamp;

  _CacheEntry({required this.price, required this.timestamp});

  bool get isExpired =>
      DateTime.now().difference(timestamp).inSeconds > PriceService._cacheTtlSeconds;
}
