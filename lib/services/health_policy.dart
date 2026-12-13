/// v1 sağlık politikası (karar: 2026-12-12, "Sağlığı tamamen çıkar").
///
/// Uygulama v1'de ilk yardım, pandemi ve başka hiçbir sağlık / tıbbi
/// uygulama talimatı göstermez ve model sağlık sorusuna cevap üretmez.
/// Sağlık sorusu gelirse statik ACİL YARDIM ekranı açılır (ülke bazlı numara).
///
/// Klinik inceleme tamamlanıp içerik onaylandığında [enabled] true yapılır;
/// o zaman bile kartlar ContentStore onay kapısından (klinik inceleme dahil)
/// geçmeden görünmez.
class HealthPolicy {
  HealthPolicy._();

  /// v1: kapalı.
  static const bool enabled = false;

  /// Kapatılan v2 kategorileri (kartlar, rehber bölümleri, akış).
  /// v5 (2026-12-12): ruh sağlığı (mental_resilience) da kapsam dışı.
  static const Set<String> categories = {
    'first_aid',
    'pandemic',
    'mental_resilience',
  };

  /// Kapatılan eski anket ağaçları (CPR, kanama / turnike).
  static const Set<String> legacyTrees = {'breath', 'blood'};

  /// Modele bağlam olarak hiç verilmeyecek eski skill dosyaları.
  static const Set<String> skills = {
    'first_aid',
    'pandemic',
    'fracture',
    'heatstroke',
    'drowning',
  };

  static bool categoryOff(String? category) =>
      !enabled && category != null && categories.contains(category);

  static bool legacyTreeOff(String? treeId) =>
      !enabled && treeId != null && legacyTrees.contains(treeId);

  static bool skillOff(String? skillId) =>
      !enabled && skillId != null && skills.contains(skillId);
}
