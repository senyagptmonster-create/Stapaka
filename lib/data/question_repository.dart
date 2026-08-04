import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/difficulty.dart';
import '../models/question.dart';
import '../models/quiz_category.dart';
import 'import_outcome.dart';

/// Loads the bundled packs and any packs the player imported. Everything is
/// local: no network call is ever made from here.
class QuestionRepository extends ChangeNotifier {
  static const List<String> _bundledPacks = [
    'athletics',
    'tennis',
    'motorsport',
    'cycling',
  ];
  static const String _customPacksKey = 'custom_packs_v1';

  final List<QuizCategory> _categories = [];
  bool _loaded = false;
  String? _loadError;

  List<QuizCategory> get categories => List.unmodifiable(_categories);
  bool get isLoaded => _loaded;
  String? get loadError => _loadError;

  List<Question> get allQuestions => [
    for (final category in _categories) ...category.questions,
  ];

  bool get hasQuestions => _categories.any((c) => c.questions.isNotEmpty);

  Future<void> load() async {
    _categories.clear();
    _loadError = null;

    for (final packId in _bundledPacks) {
      try {
        final raw = await rootBundle.loadString('assets/json/$packId.json');
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          final category = QuizCategory.tryParse(decoded);
          if (category != null) _categories.add(category);
        }
      } catch (error) {
        debugPrint('Could not load pack "$packId": $error');
      }
    }

    await _loadCustomPacks();

    if (_categories.isEmpty) {
      _loadError = 'No question packs could be loaded.';
    }

    _loaded = true;
    notifyListeners();
  }

  Future<void> _loadCustomPacks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_customPacksKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          final category = QuizCategory.tryParse(item, isCustom: true);
          if (category != null && !_categories.any((c) => c.id == category.id)) {
            _categories.add(category);
          }
        }
      }
    } catch (error) {
      debugPrint('Could not restore custom packs: $error');
    }
  }

  QuizCategory? categoryById(String id) {
    for (final category in _categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  Question? questionById(String id) {
    for (final category in _categories) {
      for (final question in category.questions) {
        if (question.id == id) return question;
      }
    }
    return null;
  }

  /// Pool for a round. A `null` [categoryId] means every category, and a
  /// difficulty with too few questions falls back to the full pool so a round
  /// never starts empty.
  List<Question> pool({String? categoryId, Difficulty? difficulty}) {
    final base = categoryId == null
        ? allQuestions
        : (categoryById(categoryId)?.questions ?? const <Question>[]);

    if (difficulty == null) return List.of(base);

    final filtered = base.where((q) => q.difficulty == difficulty).toList();
    return filtered.length >= 5 ? filtered : List.of(base);
  }

  /// Accepts a single pack object or a list of packs.
  Future<ImportOutcome> importPacks(String rawJson) async {
    if (rawJson.trim().isEmpty) {
      return const ImportOutcome.failure('Nothing to import — the text is empty.');
    }

    Object? decoded;
    try {
      decoded = jsonDecode(rawJson);
    } catch (_) {
      return const ImportOutcome.failure('That is not valid JSON.');
    }

    final incoming = <QuizCategory>[];
    final rawList = decoded is List ? decoded : [decoded];
    for (final item in rawList) {
      if (item is Map<String, dynamic>) {
        final category = QuizCategory.tryParse(item, isCustom: true);
        if (category != null) incoming.add(category);
      }
    }

    if (incoming.isEmpty) {
      return const ImportOutcome.failure(
        'No usable pack found. A pack needs an id, a name and a questions list.',
      );
    }

    var added = 0;
    var replaced = 0;
    for (final category in incoming) {
      final index = _categories.indexWhere((c) => c.id == category.id);
      if (index >= 0) {
        _categories[index] = category;
        replaced++;
      } else {
        _categories.add(category);
        added++;
      }
    }

    await _persistCustomPacks();
    notifyListeners();

    final questionCount = incoming.fold<int>(
      0,
      (sum, c) => sum + c.questions.length,
    );
    return ImportOutcome.success(
      'Imported $questionCount questions '
      '($added new ${added == 1 ? 'pack' : 'packs'}, $replaced replaced).',
    );
  }

  Future<void> removeCustomPack(String id) async {
    _categories.removeWhere((c) => c.id == id && c.isCustom);
    await _persistCustomPacks();
    notifyListeners();
  }

  Future<void> _persistCustomPacks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final custom = _categories.where((c) => c.isCustom).map(_packToJson);
      await prefs.setString(_customPacksKey, jsonEncode(custom.toList()));
    } catch (error) {
      debugPrint('Could not save custom packs: $error');
    }
  }

  /// Exports every pack currently loaded, so a player can move their content
  /// to another device by hand.
  String exportPacks() {
    final packs = _categories.map(_packToJson).toList();
    return const JsonEncoder.withIndent('  ').convert(packs);
  }

  Map<String, dynamic> _packToJson(QuizCategory category) => {
    'id': category.id,
    'name': category.name,
    'tagline': category.tagline,
    'questions': category.questions.map(_questionToJson).toList(),
  };

  Map<String, dynamic> _questionToJson(Question question) {
    final base = <String, dynamic>{
      'id': question.id,
      'type': question.type.name,
      'difficulty': question.difficulty.id,
      'prompt': question.prompt,
      'explanation': question.explanation,
    };

    switch (question) {
      case SingleChoiceQuestion(:final options, :final answerIndex):
        base['options'] = options;
        base['answer'] = answerIndex;
      case MultiChoiceQuestion(:final options, :final answerIndexes):
        base['options'] = options;
        base['answer'] = (answerIndexes.toList()..sort());
      case OrderQuestion(:final ordered):
        base['ordered'] = ordered;
      case PairQuestion(:final pairs):
        base['pairs'] = pairs.map((p) => [p.left, p.right]).toList();
    }

    return base;
  }
}
