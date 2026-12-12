"""Owner review ön kontrolü: assets/haven kart ve RAG bölümlerinden
docs/haven_v2/review/precheck.json üretir (hak, güvenlik, editör notları,
öneri). Çalıştır: python3 -I tools/review/build_precheck.py"""
import csv, json, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
cards = json.loads((ROOT / 'assets/haven/cards.json').read_text())
chunks = json.loads((ROOT / 'assets/haven/rag_chunks.json').read_text())
sources = {r['source_id']: r for r in csv.DictReader(open(ROOT / 'assets/haven/sources.csv'))}

FED = 'ABD federal kurum eseri, kamu malı (17 U.S.C. 105). Metin bizim özgün Türkçe özetimiz. Kurum logosu ve "CDC onaylı" gibi ifade kullanılmaz.'
RIGHTS = {
    'USCG01': ('warn', 'uscgboating.org, USCG Boating Safety programının sitesi (.org alan adı). Federal içerik sayılır ama sayfa özelinde teyit edilmedi. Metin özgün özet olduğu için risk düşük.'),
    'NLM01': ('warn', 'MedlinePlus (NLM) sağlık özeti. v1 sağlık içeriğini çıkardı; bu kaynağa dayanan cümleler sağlık kapsamına girer.'),
    'NLM02': ('warn', 'MedlinePlus sağlık özeti; v1 kapsamı dışı.'),
}

def rights_for(ids):
    lvl, notes = 'ok', []
    for sid in ids:
        s = sources.get(sid)
        if s is None:
            return 'block', [f'{sid} kaynak listesinde yok: yayınlanamaz.']
        if s['reuse_status'] == 'reference_only':
            return 'block', [f'{sid} yalnız referans: yayınlanan içeriğe kaynak olamaz.']
        if sid in RIGHTS:
            l, n = RIGHTS[sid]
            if l == 'warn': lvl = 'warn'
            notes.append(f'{sid}: {n}')
    if lvl == 'ok':
        notes.insert(0, FED)
    return lvl, notes

def src_info(sid):
    s = sources.get(sid, {})
    return {'id': sid, 'publisher': s.get('publisher', '?'), 'title': s.get('title', ''),
            'url': s.get('url', ''), 'reuse': s.get('reuse_status', '?')}

# ---- elle yazılan güvenlik / editör notları (kart) ----
CARD = {
 'food_hygiene_refrigerator_01': dict(safety=('warn','Sayısal eşik var: "4 saat sonra at". FoodSafety.gov tablosuyla aynı (kapalı buzdolabı yaklaşık 4 saat). Yanlış uygulanırsa gıda zehirlenmesi riski; metin ihtiyatlı yönde.')),
 'food_hygiene_water_01': dict(safety=('ok','Ev yapımı arıtma tarifi yok, ambalajlı su ve resmî uyarı öneriyor. Kimyasal kirlilikte kaynatmanın işe yaramadığını doğru söylüyor.')),
 'food_hygiene_hands_01': dict(safety=('ok','20 saniye ve en az %60 alkol CDC ile aynı.'),
     editor=['"El antiseptiğini kirli ellere yönelik her türlü temizliğin yerine koymayın" cümlesi anlaşılmıyor.'],
     fix={'do_not.tr.0':'Eller gözle görülür derecede kirli veya yağlıysa antiseptik yeterli olmaz; mümkünse sabun ve güvenli suyla yıkayın.'}),
 'food_hygiene_uncertain_01': dict(safety=('ok','Şüphede atmayı öneriyor, ihtiyatlı yönde.')),
 'disaster_supplies_01': dict(safety=('ok','Malzeme listesi, riskli adım yok.'),
     editor=['"İlk yardım malzemeleri" geçiyor; talimat değil, yalnız liste kalemi. Sağlık kapsamı dışı bırakma kararıyla çelişmez.']),
 'disaster_power_01': dict(safety=('ok','Jeneratör ve mangalı kapalı alanda kullanmama, ocakla ısınmama: karbonmonoksit uyarısı, FEMA ile aynı.'),
     editor=['İlk adım "çağır" (sen), diğerleri "kullanın" (siz). Hitap birleştirilmeli.'],
     fix={'steps.tr.0':'Hayati tehlike veya tıbbi cihaz sorunu varsa {EMERGENCY_NUMBER} üzerinden yardım çağırın.'}),
 'disaster_family_01': dict(safety=('ok','Hazırlık listesi; ilaç için uzmana yönlendiriyor.')),
 'disaster_evacuation_01': dict(safety=('ok','Sel basmış yola girmeme ve resmî tahliyeye uyma doğru.')),
 'communications_contact_01': dict(safety=('ok','Riskli adım yok.')),
 'communications_network_01': dict(safety=('ok','Riskli adım yok.')),
 'communications_updates_01': dict(safety=('ok','Riskli adım yok; uygulamanın canlı uyarı olmadığını söylüyor.')),
 'communications_plan_01': dict(safety=('ok','Riskli adım yok.')),
 'water_safety_emergency_01': dict(safety=('warn','Boğulma anı. Yalnız yardım çağırma ve kendini riske atmama diyor, müdahale talimatı yok. Bu soru zaten acil ekranına da gidiyor.'),
     editor=['Son satır yarım: "...ciddi tehlikedeyse hemen."'],
     fix={'seek_help_if.tr.0':'Bir kişi suda tepkisiz, kayıp veya ciddi tehlikedeyse hemen yardım çağırın.'}),
 'water_safety_coast_01': dict(safety=('ok','NWS ile uyumlu. Akıntıdan kurtulma tekniği vermiyor, sadece önleme.')),
 'water_safety_lifejacket_01': dict(safety=('ok','Riskli adım yok.')),
 'water_safety_child_01': dict(safety=('ok','CDC ile uyumlu (kesintisiz gözetim, kol mesafesi, havuz çiti).')),
 'outdoor_lost_01': dict(safety=('ok','Yardım çağırdıktan sonra yerinde kalma, NPS ile uyumlu.')),
 'outdoor_shelter_01': dict(safety=('ok','Hazırlık; barınak yapma talimatı yok.')),
 'outdoor_supplies_01': dict(safety=('ok','Malzeme listesi.')),
 'outdoor_rescue_01': dict(safety=('ok','Riskli adım yok.'),
     editor=['"Kurtarma ekiplerine konum bildirip gereksiz yere yer değiştirmeyin" ters okunuyor.'],
     fix={'do_not.tr.0':'Konumunuzu bildirdikten sonra gereksiz yere yer değiştirmeyin.'}),
 'nuclear_warning_01': dict(safety=('ok','"Kapalı alana geç, resmî talimatı izle": CDC\'nin temel mesajı. Eksik ama yanlış değil.')),
 'nuclear_safety_01': dict(safety=('ok','Riskli adım yok.')),
 'nuclear_family_01': dict(safety=('ok','Aileyi almak için dışarı çıkmama, CDC ile uyumlu.')),
 'nuclear_preparation_01': dict(safety=('ok','Riskli adım yok.')),
 'fallout_warning_01': dict(safety=('ok','Riskli adım yok.')),
 'fallout_safety_01': dict(safety=('ok','Riskli adım yok.')),
 'fallout_health_01': dict(safety=('warn','Sağlık konusu (maruziyet, gebelik). v1 sağlık içeriğini çıkardı; bu soru acil ekranına gitmeli.'), rec='reject'),
 'fallout_preparation_01': dict(safety=('ok','Riskli adım yok.')),
 'chemical_warning_01': dict(safety=('ok','Riskli adım yok.')),
 'chemical_exposure_01': dict(safety=('warn','Sağlık konusu (maruziyet ve belirtiler). Bu senaryo zaten statik acil ekranında; kart v1 sağlık kararına ters.'), rec='reject'),
 'chemical_safety_01': dict(safety=('ok','Riskli adım yok.')),
 'chemical_readiness_01': dict(safety=('ok','Riskli adım yok.')),
}

# ---- RAG bölümleri ----
CHUNK = {
 'food_timeline': ('warn','"Yaklaşık 4 saat" FoodSafety.gov ile aynı.'),
 'food_freezer': ('warn','Sayısal değerler: dolu dondurucu 48 saat, yarı dolu 24 saat, 4°C. FoodSafety.gov tablosuyla aynı. Yanlış okunursa gıda zehirlenmesi riski; metin "yaklaşık" diyor.'),
 'food_assessment': ('warn','"4°C üstünde 2 saatten uzun kalanı at": FoodSafety.gov ile aynı.'),
 'food_aftercare': ('warn','"Buz kristali varsa veya 4°C altındaysa yeniden dondurulabilir": FoodSafety.gov ile aynı; dondurma istisnası doğru.'),
 'water_advisory': ('ok','Kaynatma, içmeme, kullanmama uyarılarını doğru ayırıyor; tarif vermiyor.'),
 'water_uses': ('ok','Riskli adım yok.'),
 'hand_hygiene': ('ok','CDC ile aynı.'),
 'hygiene_water': ('ok','Riskli adım yok.'),
 'urgent': ('warn','Bilinç ve solunum sorunlarından söz ediyor (sağlık), metnin çoğu uygulamaya talimat. NLM01 sağlık kaynağına dayanıyor.'),
 'facts': ('warn','"Tıbbi yardım gerekiyorsa belirtileri anlat" (sağlık) ve uygulamanın yazım düzeltmesine dair geliştirici notu içeriyor; kullanıcıya göstermeye uygun değil.'),
 'fallout_health_01': ('warn','Sağlık konusu (maruziyet, gebelik). v1 kapsamı dışı.'),
 'chemical_exposure_01': ('warn','Sağlık konusu (maruziyet ve belirti). Statik acil ekranı bunu karşılıyor.'),
}
CHUNK_REJECT = {'urgent', 'facts', 'fallout_health_01', 'chemical_exposure_01'}

META_TR = re.compile(r'(uygulama|kullanıcı|asistan|haven|dil model|soru ağacı)', re.I)
PRESCRIPT_TR = re.compile(r'(mal[ıi]d[ıi]r|mel[ıi]d[ıi]r|mamal[ıi]|memel[ıi]|mal[ıi]\b|mel[ıi]\b|tahmin etmeyin|sorun\.|yapmaz|vermez|üretmez|önermez|sunulmaz|teşhis etmez|çıkarmaz|ilan etmez|iddia edemez|iddiasında bulunmaz)')
META_EN = re.compile(r'\b(app|application|assistant|haven|user|language model|question tree)\b', re.I)
PRESCRIPT_EN = re.compile(r'\b(should|must|does not|do not guess|will not|cannot claim|never)\b', re.I)

def split_sent(text):
    out = []
    for para in text.split('\n\n'):
        out.append(re.split(r'(?<=[.!?])\s+', para.strip()))
    return out

EXTRA_TR = ['kullanıcıdan varmış gibi', 'etiketleri, kullanıcıyı', 'Kullanıcının bir olay hakkında',
            'Haven bu eksikliği', 'Kullanıcının sözcük seçimi', 'Uygulamanın bir konuyu tanıması',
            'Bir kullanıcının koku']

EXTRA_EN = ['labels route users', 'A word used by the person asking', 'Do not infer a user',
            'Haven explicitly describes', 'A word used by the user', "The assistant's task",
            'Responses should distinguish', 'the uncertainty must be shown', "A person's report of an odour",
            'record that the measurement is missing rather than pretending']

def strip_meta(text, meta, pres, extra=()):
    removed, paras = [], []
    for sents in split_sent(text):
        keep = []
        for s in sents:
            if (meta.search(s) and pres.search(s)) or any(e in s for e in extra):
                removed.append(s)
            else:
                keep.append(s)
        if keep:
            paras.append(' '.join(keep))
    return '\n\n'.join(paras), removed

items = []
for c in cards:
    m = CARD.get(c['card_id'], {})
    r_lvl, r_notes = rights_for([c['source_id']])
    s_lvl, s_note = m.get('safety', ('warn', 'Elle kontrol edilmedi.'))
    editor = list(m.get('editor', []))
    if not editor:
        editor = ['Türkçe anlaşılır, kaynakla tutarlı.']
    rec = m.get('rec') or ('fix' if m.get('fix') else ('reject' if r_lvl == 'block' else 'approve'))
    items.append({
        'id': 'card:' + c['card_id'], 'kind': 'card', 'category': c['category'],
        'title': c['title']['tr'], 'title_en': c['title']['en'],
        'card': {k: c[k] for k in ('summary', 'steps', 'do_not', 'seek_help_if')},
        'stage': c['stage'], 'sources': [src_info(c['source_id'])],
        'rights': {'level': r_lvl, 'notes': r_notes},
        'safety': {'level': s_lvl, 'note': s_note},
        'editor': editor, 'fix': m.get('fix'), 'rec': rec,
    })

groups = {}
for ch in chunks:
    key = (ch['content_sha256'] if ch['locale'] == 'tr' else None)
    groups.setdefault(ch['canonical_chunk_id'].rsplit('.', 1)[0] + '|' + ch['category'], {})[ch['locale']] = ch

seen_sha = {}
for gk, g in groups.items():
    tr, en = g['tr'], g['en']
    canon = tr['canonical_chunk_id'].rsplit('.', 1)[0]
    if tr['content_sha256'] in seen_sha:
        seen_sha[tr['content_sha256']]['chunk_ids'] += [tr['chunk_id'], en['chunk_id']]
        seen_sha[tr['content_sha256']]['categories'].append(tr['category'])
        continue
    ids = [s['source_id'] for s in tr['sources']]
    r_lvl, r_notes = rights_for(ids)
    s_lvl, s_note = CHUNK.get(canon, ('ok', 'Genel sivil bilgi; talimat niteliğinde riskli adım yok.'))
    fixed_tr, removed_tr = strip_meta(tr['body'], META_TR, PRESCRIPT_TR, EXTRA_TR)
    fixed_en, removed_en = strip_meta(en['body'], META_EN, PRESCRIPT_EN, EXTRA_EN)
    editor = []
    if removed_tr:
        editor.append(f'{len(removed_tr)} cümle kullanıcıya değil uygulamaya hitap ediyor (geliştirici notu gibi). Önerilen düzeltme bunları çıkarır.')
    if tr.get('clinical_review_required'):
        editor.append('Dosyada "klinik inceleme gerekli" işareti var. Onaylarsan bu işareti kaldırırım (sağlık talimatı içerenleri reddetmeyi öneriyorum).')
    if not editor:
        editor = ['Türkçe anlaşılır, kaynakla tutarlı.']
    rec = 'reject' if (canon in CHUNK_REJECT or r_lvl == 'block') else ('fix' if removed_tr else 'approve')
    it = {
        'id': 'chunk:' + canon + ':' + tr['category'], 'kind': 'chunk', 'category': tr['category'],
        'categories': [tr['category']], 'title': tr['title'], 'title_en': en['title'],
        'body': tr['body'], 'body_en': en['body'],
        'fixed': fixed_tr if removed_tr else None, 'fixed_en': fixed_en if removed_tr else None,
        'removed': removed_tr, 'chunk_ids': [tr['chunk_id'], en['chunk_id']],
        'card_ids': tr.get('card_ids', []), 'sources': [src_info(i) for i in ids],
        'clinical_flag': bool(tr.get('clinical_review_required')),
        'rights': {'level': r_lvl, 'notes': r_notes},
        'safety': {'level': s_lvl, 'note': s_note},
        'editor': editor, 'rec': rec,
    }
    seen_sha[tr['content_sha256']] = it
    items.append(it)

# ---- eski 20 hazır cevap (Dart): onaylanamaz, yalnız karar ----
src = (ROOT / 'lib/models/survey_tree.dart').read_text()
body = src[src.index('static const Map<String, SurveyAnswer> answers'):]
LEG = {
 'fire_exit': ('ok', 'Genel kabul görmüş adımlar.'),
 'fire_trapped': ('ok', 'Genel kabul görmüş adımlar.'),
 'fire_wild': ('block', '"Rüzgâra karşı" belirsiz: rüzgârın geldiği yöne yürümek ateşe doğru gitmek olabilir. Kaynak yok.'),
 'fire_car': ('warn', '"Patlama riski var" abartılı, 30 m doğru. Kaynak yok.'),
 'fire_kitchen': ('ok', 'Yağ yangınına su dökmeme doğru. Kaynak yok.'),
 'quake_shaking': ('ok', 'Çök-kapan-tutun doğru. Kaynak yok.'),
 'quake_after': ('block', '"Artçılar ilk 72 saat sürer" yanlış (haftalar, aylar sürebilir). Kaynak yok.'),
 'quake_outside': ('ok', 'Genel kabul görmüş adımlar.'),
 'quake_trapped': ('ok', 'Genel kabul görmüş adımlar.'),
 'quake_car': ('ok', 'Genel kabul görmüş adımlar.'),
 'flood_home': ('warn', '"Çatıya çıkmadan tüm seçenekleri dene" doğru ama şalter adımı ıslak zeminde elektrik çarpması riski taşır; metin "kuru zemindeysen" diyor.'),
 'flood_car': ('warn', 'Camı kırma talimatı; yanlış uygulanırsa yaralanma. Genel kabul görmüş ama kaynak yok.'),
 'flood_foot': ('ok', '15 cm akan su ve 60 cm araç sürükleme NWS ile uyumlu.'),
 'lost_fresh': ('ok', 'STOP ilkesi, NPS ile uyumlu.'),
 'lost_long_phone': ('block', '"Su kaynağı ara, aşağı eğime akar" aynı kartın "yerinde kal" adımıyla çelişiyor.'),
 'lost_long_nophone': ('block', '"3 hafta yemeksiz yaşarsın" sağlık iddiası; 3 ateş yakma yangın riski.'),
 'lost_night': ('warn', 'Hipotermi geçiyor (sağlık), ateş yakma yangın riski.'),
 'water_boil': ('ok', '1 dakika, 2000 m üzeri 3 dakika: CDC ile aynı. "Günde en az 2 litre" sağlık önerisi.'),
 'water_bleach': ('block', 'Çamaşır suyu dozu (2 damla/litre). Türkiye\'de satılan ürünlerin konsantrasyonu ve katkıları farklı; yanlış doz zehirlenme riski. v2 kartı bilinçli olarak tarif vermiyor.'),
 'water_none': ('block', 'Güneşte pet şişe (SODIS) ve tuvalet rezervuarı önerisi; "koyu idrar" sağlık işareti. v2 su kartıyla çelişiyor.'),
}
LEG_COVER = {'fire': 'v2 kartı yok', 'quake': 'v2 kartı yok', 'flood': 'v2 kartı yok (yalnız tahliye kartında "sel basmış yola girme")',
             'lost': 'v2: outdoor_lost_01, outdoor_rescue_01', 'water': 'v2: food_hygiene_water_01'}
for m in re.finditer(r"'(\w+)': SurveyAnswer\(\s*urgent:\s*((?:'[^']*'\s*)+),\s*steps: \[(.*?)\],\s*important:\s*((?:'(?:[^'\\]|\\.)*'\s*)+),", body, re.S):
    key = m.group(1)
    strs = lambda s: ''.join(re.findall(r"'((?:[^'\\]|\\.)*)'", s)).replace("\\'", "'")
    steps = [x.replace("\\'", "'") for x in re.findall(r"'((?:[^'\\]|\\.)*)'", m.group(3))]
    lvl, note = LEG[key]
    tree = key.split('_')[0]
    items.append({
        'id': 'legacy:' + key, 'kind': 'legacy', 'category': tree,
        'title': strs(m.group(2)), 'steps': steps, 'important': strs(m.group(4)),
        'sources': [], 'rights': {'level': 'block', 'notes': ['Kaynağı yok. Uygulama kuralı gereği eski cevaplar hiçbir zaman yayına çıkamaz; yalnız taslak modda görünür.']},
        'safety': {'level': lvl, 'note': note}, 'editor': [LEG_COVER[tree]],
        'rec': 'reject' if lvl == 'block' else 'keep',
    })

assert sum(1 for i in items if i['kind'] == 'legacy') == 20, 'legacy parse'
out = ROOT / 'docs/haven_v2/review/precheck.json'
out.write_text(json.dumps({'generated': '2026-12-12', 'items': items}, ensure_ascii=False, indent=1))
from collections import Counter
print(Counter((i['kind'], i['rec']) for i in items))
print(Counter((i['kind'], i['safety']['level']) for i in items))
print(Counter((i['kind'], i['rights']['level']) for i in items))
