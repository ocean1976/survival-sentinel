import 'dart:convert';

import 'content_card.dart';

/// docs/haven_v2/QUESTION_TREES.json ayrıştırıcı ve şema doğrulayıcı.
///
/// Akış: risk kapısı -> aşama -> konu (en çok 3 seçim). Model gerekmez.
class TreeOption {
  final String id;
  final LocalizedText label;

  /// retrieval | urgent_static | clarify_once | stage | topic
  final String route;
  final String? scenarioKey;
  final List<String> sourceIds;
  final String? reviewState;

  const TreeOption({
    required this.id,
    required this.label,
    required this.route,
    this.scenarioKey,
    this.sourceIds = const [],
    this.reviewState,
  });

  factory TreeOption.fromJson(Map<String, dynamic> j) => TreeOption(
        id: j['id'].toString(),
        label: LocalizedText.read(j, 'label'),
        route: (j['route'] ?? '').toString(),
        scenarioKey: j['scenario_key']?.toString(),
        sourceIds:
            (j['source_ids'] as List?)?.map((e) => e.toString()).toList() ??
                const [],
        reviewState: j['review_state']?.toString(),
      );
}

class TreePrompt {
  final LocalizedText prompt;
  final List<TreeOption> options;
  const TreePrompt(this.prompt, this.options);

  factory TreePrompt.fromJson(Map<String, dynamic> j) => TreePrompt(
        LocalizedText.read(j, 'prompt'),
        (j['options'] as List)
            .map((o) => TreeOption.fromJson(Map<String, dynamic>.from(o)))
            .toList(),
      );
}

class TreeCategory {
  final String id;
  final LocalizedText label;
  final TreePrompt topic;
  const TreeCategory(this.id, this.label, this.topic);

  TreeOption? optionForScenario(String scenarioKey) {
    for (final o in topic.options) {
      if (o.scenarioKey == scenarioKey) return o;
    }
    return null;
  }
}

class QuestionTreeSet {
  final String version;
  final TreePrompt riskGate;
  final TreePrompt stage;
  final List<TreeCategory> categories;
  final bool requiresModel;

  const QuestionTreeSet({
    required this.version,
    required this.riskGate,
    required this.stage,
    required this.categories,
    required this.requiresModel,
  });

  static const allowedRoutes = {
    'retrieval',
    'urgent_static',
    'clarify_once',
    'stage',
    'topic',
  };

  TreeCategory? category(String id) {
    for (final c in categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Senaryo anahtarından kategori ve seçenek.
  (TreeCategory, TreeOption)? findScenario(String scenarioKey) {
    for (final c in categories) {
      final o = c.optionForScenario(scenarioKey);
      if (o != null) return (c, o);
    }
    return null;
  }

  /// Şema hatalarını döndürür; boşsa geçerlidir.
  static List<String> validate(Map<String, dynamic> j) {
    final e = <String>[];
    void bilingual(dynamic v, String where) {
      if (v is! Map ||
          (v['tr'] ?? '').toString().isEmpty ||
          (v['en'] ?? '').toString().isEmpty) {
        e.add('$where: needs tr and en');
      }
    }

    if (j['requires_model'] != false) e.add('requires_model must be false');
    final sm = j['state_machine'];
    if (sm is! Map) {
      e.add('state_machine missing');
      return e;
    }
    if (sm['emergency_button']?['always_visible'] != true) {
      e.add('emergency_button.always_visible must be true');
    }
    for (final key in ['risk_gate', 'stage']) {
      final p = sm[key];
      if (p is! Map || p['options'] is! List) {
        e.add('$key missing');
        continue;
      }
      bilingual(p['prompt'], '$key.prompt');
      for (final o in p['options']) {
        bilingual(o['label'], '$key.${o['id']}');
      }
    }
    // Risk kapısında "evet" ve "emin değilim" acil ekrana gitmeli.
    final risk = (sm['risk_gate']?['options'] as List?) ?? const [];
    for (final id in ['yes', 'unsure']) {
      final o = risk.cast<Map>().where((o) => o['id'] == id);
      if (o.isEmpty || o.first['route'] != 'urgent_static') {
        e.add('risk_gate.$id must route to urgent_static');
      }
    }
    if (sm['urgent_static']?['llm_allowed'] != false) {
      e.add('urgent_static.llm_allowed must be false');
    }
    if (sm['retrieval']?['never_index_drafts'] != true) {
      e.add('retrieval.never_index_drafts must be true');
    }

    final cats = j['categories'];
    if (cats is! List || cats.isEmpty) {
      e.add('categories missing');
      return e;
    }
    final ids = <String>{};
    final scenarios = <String>{};
    for (final c in cats) {
      final id = c['id']?.toString() ?? '?';
      if (!ids.add(id)) e.add('duplicate category $id');
      bilingual(c['label'], 'category $id');
      final opts = c['topic']?['options'];
      if (opts is! List || opts.isEmpty) {
        e.add('category $id: topic.options missing');
        continue;
      }
      bilingual(c['topic']['prompt'], 'category $id prompt');
      var hasUnknown = false;
      for (final o in opts) {
        final oid = o['id']?.toString() ?? '?';
        final route = o['route']?.toString() ?? '';
        bilingual(o['label'], '$id.$oid');
        if (!allowedRoutes.contains(route)) e.add('$id.$oid: bad route $route');
        if (route == 'retrieval') {
          final sk = o['scenario_key']?.toString();
          if (sk == null || sk.isEmpty) e.add('$id.$oid: scenario_key missing');
          if (sk != null && !scenarios.add(sk)) {
            e.add('$id.$oid: duplicate scenario $sk');
          }
          if ((o['source_ids'] as List?)?.isEmpty ?? true) {
            e.add('$id.$oid: source_ids missing');
          }
        }
        if (route == 'clarify_once') hasUnknown = true;
      }
      if (!hasUnknown) e.add('category $id: needs a "not sure" option');
    }
    return e;
  }

  /// Doğrular ve ayrıştırır. Geçersizse [FormatException].
  factory QuestionTreeSet.parse(String raw) {
    final j = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    final errors = validate(j);
    if (errors.isNotEmpty) {
      throw FormatException('QUESTION_TREES invalid: ${errors.join('; ')}');
    }
    final sm = Map<String, dynamic>.from(j['state_machine']);
    return QuestionTreeSet(
      version: j['version'].toString(),
      requiresModel: j['requires_model'] == true,
      riskGate: TreePrompt.fromJson(Map<String, dynamic>.from(sm['risk_gate'])),
      stage: TreePrompt.fromJson(Map<String, dynamic>.from(sm['stage'])),
      categories: (j['categories'] as List).map((c) {
        final m = Map<String, dynamic>.from(c);
        return TreeCategory(
          m['id'].toString(),
          LocalizedText.read(m, 'label'),
          TreePrompt.fromJson(Map<String, dynamic>.from(m['topic'])),
        );
      }).toList(),
    );
  }

  /// Bütün kaynak id'leri kayıtta var mı (SOURCES.csv ile çapraz kontrol).
  List<String> missingSources(Iterable<String> registry) {
    final known = registry.toSet();
    final out = <String>[];
    for (final c in categories) {
      for (final o in c.topic.options) {
        for (final s in o.sourceIds) {
          if (!known.contains(s)) out.add('${c.id}.${o.id}: $s');
        }
      }
    }
    return out;
  }
}
