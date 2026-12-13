import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/content_card.dart';
import 'content_store.dart';

/// Ülkeye göre acil numara. Ülke yalnız kullanıcının seçiminden gelir;
/// cihaz dili, bölge ayarı veya metin asla ülke sayılmaz (T01, T11).
class EmergencyContact {
  final String country;
  final LocalizedText name;
  final String number;
  final ReviewState reviewState;

  /// Hizmetleri ayrı numaralı ülkeler (ör. BR, CL): fire / ambulance /
  /// police. Boşsa tek numara [number] geçerlidir.
  final Map<String, String> numbers;
  const EmergencyContact(
      this.country, this.name, this.number, this.reviewState,
      [this.numbers = const {}]);

  static const _labels = {
    'tr': {'fire': 'itfaiye', 'ambulance': 'ambulans', 'police': 'polis'},
    'en': {'fire': 'fire', 'ambulance': 'ambulance', 'police': 'police'},
  };

  /// Gösterim: tek numara ya da "193 (itfaiye) / 192 (ambulans) / ...".
  /// Aynı numaralı hizmetler birleştirilir: "911 (ambulans, polis)".
  String display(String lang) {
    if (numbers.isEmpty) return number;
    final l = _labels[lang] ?? _labels['en']!;
    final groups = <String, List<String>>{};
    for (final k in const ['fire', 'ambulance', 'police']) {
      final n = numbers[k];
      if (n != null) groups.putIfAbsent(n, () => []).add(l[k]!);
    }
    return groups.entries
        .map((e) => '${e.key} (${e.value.join(', ')})')
        .join(' / ');
  }
}

class EmergencyContacts {
  static const prefsKey = 'haven_country';

  final ContentGate gate;
  final Map<String, EmergencyContact> _byCountry = {};

  EmergencyContacts({ContentGate? gate}) : gate = gate ?? defaultContentGate();

  List<EmergencyContact> get all => _byCountry.values.toList();

  void loadJson(String raw) {
    final j = jsonDecode(raw);
    for (final c in (j['countries'] as List)) {
      final m = Map<String, dynamic>.from(c);
      final code = m['country'].toString().toUpperCase();
      _byCountry[code] = EmergencyContact(
        code,
        LocalizedText.read(m, 'name'),
        m['number'].toString(),
        parseReviewState(m['review_state']?.toString()),
        m['numbers'] is Map
            ? (m['numbers'] as Map)
                .map((k, v) => MapEntry(k.toString(), v.toString()))
            : const {},
      );
    }
  }

  Future<void> loadFromAssets({AssetBundle? bundle}) async {
    try {
      loadJson(await (bundle ?? rootBundle)
          .loadString('assets/haven/emergency_numbers.json'));
    } catch (_) {
      // Bozuk tablo: hiçbir numara gösterilmez (tahmin yok).
    }
  }

  /// Gösterilecek numara. Ülke seçilmemişse veya numara doğrulanmamışsa
  /// (production) null; review kapısında taslak da döner.
  EmergencyContact? numberFor(String? country) {
    if (country == null) return null;
    final c = _byCountry[country.toUpperCase()];
    if (c == null) return null;
    if (c.reviewState == ReviewState.approved) return c;
    if (gate == ContentGate.review &&
        (c.reviewState == ReviewState.draft ||
            c.reviewState == ReviewState.inReview)) {
      return c;
    }
    return null;
  }

  static Future<String?> savedCountry() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(prefsKey);
  }

  static Future<void> saveCountry(String? code) async {
    final p = await SharedPreferences.getInstance();
    if (code == null) {
      await p.remove(prefsKey);
    } else {
      await p.setString(prefsKey, code);
    }
  }
}
