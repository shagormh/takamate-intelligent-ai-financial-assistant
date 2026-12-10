import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/services.dart';

/// On-device ML intent classifier (TF-IDF + Logistic Regression).
/// Trained on the synthetic mentor dataset (scripts/mentor_dataset),
/// weights exported to assets/ml/mentor_model.json. No network/key needed.
class MlIntentClassifier {
  MlIntentClassifier._();
  static final MlIntentClassifier instance = MlIntentClassifier._();

  static const _asset = 'assets/ml/mentor_model.json';
  static const _minConfidence = 0.50;

  List<String> _classes = const [];
  Map<String, int> _vocab = const {};
  List<double> _idf = const [];
  List<List<double>> _coef = const [];
  List<double> _intercept = const [];
  bool _loaded = false;
  Future<void>? _loading;

  Future<void> load() async {
    if (_loaded) return;
    _loading ??= _load();
    await _loading;
  }

  Future<void> _load() async {
    try {
      final raw = await rootBundle.loadString(_asset);
      final json = jsonDecode(raw) as Map<String, dynamic>;
      _classes = (json['classes'] as List<dynamic>)
          .map((e) => e.toString())
          .toList();
      _vocab = (json['vocab'] as Map<String, dynamic>).map(
        (k, v) => MapEntry(k, (v as num).toInt()),
      );
      _idf = (json['idf'] as List<dynamic>)
          .map((e) => (e as num).toDouble())
          .toList();
      _coef = (json['coef'] as List<dynamic>)
          .map(
            (row) => (row as List<dynamic>)
                .map((e) => (e as num).toDouble())
                .toList(),
          )
          .toList();
      _intercept = (json['intercept'] as List<dynamic>)
          .map((e) => (e as num).toDouble())
          .toList();
      _loaded = _classes.isNotEmpty && _coef.length == _classes.length;
    } catch (_) {
      _loaded = false;
    }
  }

  static String _normalize(String q) => q
      .toLowerCase()
      .replaceAll('kharcha', 'khoroch')
      .replaceAll('kharch', 'khoroch')
      .replaceAll('khorch', 'khoroch')
      .replaceAll('ajk', 'ajke');

  /// Returns predicted intent id, or null when confidence is too low.
  String? predict(String input) {
    if (!_loaded) return null;
    final tokens = RegExp(
      r'[a-z0-9\u0980-\u09FF]+',
    ).allMatches(_normalize(input)).map((m) => m.group(0)!).toList();
    if (tokens.isEmpty) return null;

    final counts = <String, int>{};
    for (final t in tokens) {
      counts[t] = (counts[t] ?? 0) + 1;
    }
    for (var i = 0; i + 1 < tokens.length; i++) {
      final bg = '${tokens[i]} ${tokens[i + 1]}';
      counts[bg] = (counts[bg] ?? 0) + 1;
    }

    final features = <int, double>{};
    var normSq = 0.0;
    counts.forEach((term, count) {
      final idx = _vocab[term];
      if (idx == null || idx >= _idf.length) return;
      final value = (1 + math.log(count)) * _idf[idx];
      features[idx] = value;
      normSq += value * value;
    });
    if (features.isEmpty || normSq == 0) return null;
    final norm = math.sqrt(normSq);
    features.updateAll((_, v) => v / norm);

    var bestIndex = 0;
    var bestScore = double.negativeInfinity;
    final scores = <double>[];
    for (var c = 0; c < _classes.length; c++) {
      var score = c < _intercept.length ? _intercept[c] : 0.0;
      final row = _coef[c];
      features.forEach((idx, value) {
        if (idx < row.length) score += row[idx] * value;
      });
      scores.add(score);
      if (score > bestScore) {
        bestScore = score;
        bestIndex = c;
      }
    }

    final maxScore = scores.reduce(math.max);
    var sumExp = 0.0;
    for (final s in scores) {
      sumExp += math.exp(s - maxScore);
    }
    final confidence = sumExp == 0 ? 0.0 : 1.0 / sumExp;
    if (confidence < _minConfidence) return null;
    return _classes[bestIndex];
  }
}
