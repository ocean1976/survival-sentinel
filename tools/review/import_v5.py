"""RAG v5 (22 konu) paketinden 12 yeni kategoriyi ekler ve sahibin devrettiği
yetkiyle (2026-12-12) Claude ön incelemesi kararlarını işler.

Kullanım: python3 -I tools/review/import_v5.py <açılmış v5 klasörü>

- Kaynak kaydı: v5 SOURCES_EXPANDED.csv (mevcut 25 satır aynen korunur).
- Kartlar: NEW_CARDS.json (48) docs'a, sağlık dışı olanlar assets'e.
- Karar ağacı: QUESTION_TREE_PATCH.json'daki 12 kategori eklenir.
- Rehber bölümleri: yalnız 12 yeni kategorinin rag_chunks kayıtları eklenir.
  Eski 8 kategorinin onaylı v3 bölümleri değişmez (v5'teki yeniden yazımları
  alınmaz). v3 ile aynı metinli ortak bölümler, v3 kararını ve düzeltilmiş
  metnini devralır.
- Ön kontrol ve kararlar: docs/haven_v2/review/precheck_v5.json.
"""
import csv, hashlib, io, json, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(Path(__file__).resolve().parent))
from review_text import strip_meta, META_TR, PRESCRIPT_TR, EXTRA_TR, META_EN, PRESCRIPT_EN, EXTRA_EN  # noqa: E402

SRC = Path(sys.argv[1])
NEW_CATS = ['earthquake', 'fire', 'flood_tsunami', 'severe_weather', 'home_emergency',
            'transport_emergency', 'special_care', 'mental_resilience', 'disaster_logistics',
            'pet_safety', 'financial_documents', 'recovery']
HEALTH_CATS = {'first_aid', 'pandemic', 'mental_resilience'}
REVIEWER = 'Claude ön incelemesi, sahip yetkisiyle (Murattt)'
DATE = '2026-12-12'

def load(p):
    return json.loads(Path(p).read_text())

def dump(p, data):
    Path(p).write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n')

# ---------------------------------------------------------------- kaynaklar
raw = (SRC / 'SOURCES_EXPANDED.csv').read_text(encoding='utf-8')
(ROOT / 'docs/haven_v2/knowledge_v3/SOURCES_EXPANDED.csv').write_text(raw, encoding='utf-8')
(ROOT / 'assets/haven/sources.csv').write_text(raw.lstrip('﻿'), encoding='utf-8')
sources = {r['source_id']: r for r in csv.DictReader(io.StringIO(raw.lstrip('﻿')))}

def rights(ids):
    notes, lvl = [], 'ok'
    for sid in ids:
        s = sources.get(sid)
        if s is None:
            return 'block', [f'{sid} kaynak kaydında yok']
        if s['reuse_status'] == 'reference_only':
            return 'block', [f'{sid} yalnız referans']
        if s['reuse_status'] != 'federal_candidate':
            lvl = 'warn'
            notes.append(f'{sid}: {s["reuse_status"]} ({s["publisher"]}), sağlık özeti kaynağı')
    if lvl == 'ok':
        notes.append('ABD federal kurum kaynakları; metin özgün Türkçe/İngilizce özet.')
    return lvl, notes

# ---------------------------------------------------------------- kartlar
REJECT_CARDS = {
    'fire_wildfire_smoke_01': 'Duman kaynaklı sağlık etkileri (solunum): v1 sağlık kapsamı dışı.',
    'severe_weather_weather_heat_01': 'Sıcak çarpması ve sıvı/ilaç konusu: v1 sağlık kapsamı dışı.',
    'transport_emergency_transport_collision_01': 'Yaralanma odaklı ve NLM01 sağlık kaynağına dayanıyor; acil ekranı karşılar.',
    'special_care_care_equipment_01': 'Tıbbi cihaz ve ilaç sürekliliği: sağlık kapsamı.',
    'special_care_care_children_01': 'Özel sağlık ihtiyacı olan çocuklar, tedavi/ilaç: sağlık kapsamı.',
}
for c in NEW_CATS:
    if c == 'mental_resilience':
        pass  # kategori olarak sağlık kapsamında; aşağıda bütün kartları reddedilir
FIX_CARDS = {
    'earthquake_quake_shaking_01': ('Çök-kapan-tutun adımında "çök" eksikti; masa yoksa ne yapılacağı eklendi (Ready.gov/USGS).', {
        'steps.tr.1': 'Yere çökün; mümkünse sağlam bir masanın altına girip baş ve boynunuzu koruyun ve tutunun. Masa yoksa iç duvar dibinde baş ve boynunuzu kollarınızla koruyun.',
        'steps.en.1': 'Drop to the ground; where possible take cover under a sturdy table, protect your head and neck and hold on. If there is no table, protect your head and neck with your arms next to an interior wall.',
    }),
    'fire_fire_escape_01': ('Dumanın altında yere yakın ilerleme adımı eklendi (USFA).', {
        'steps.tr.+1': 'Duman varsa yere yakın, eğilerek ilerleyin.',
        'steps.en.+1': 'If there is smoke, stay low and move under it.',
    }),
    'severe_weather_weather_winter_01': ('"Yakıtla çalışan araçlar" taşıt gibi okunuyordu.', {
        'do_not.tr.0': 'Jeneratör, mangal veya yakıtlı ısıtıcıyı kapalı alanda kullanmayın.',
    }),
    'home_emergency_home_co_01': ('"Yakıtla çalışan araçlar" taşıt gibi okunuyordu.', {
        'do_not.tr.1': 'Jeneratör, mangal veya yakıtlı ısıtıcıyı kapalı alanda kullanmayın.',
    }),
}
SAFETY_NOTE = {
    'earthquake_quake_shaking_01': 'Çök-kapan-tutun, içeride kal, asansör yok: Ready.gov/USGS ile uyumlu.',
    'flood_tsunami_flood_warning_01': 'Su basmış yola girme, bariyeri aşma: NWS "Turn Around Don\'t Drown" ile uyumlu.',
    'flood_tsunami_tsunami_warning_01': 'Önce sarsıntıdan korun, sonra yüksek/iç kesime git, ilk dalga son değildir: NWS ile uyumlu.',
    'fire_fire_escape_01': 'Hemen çık, dışarıdan ara, geri girme: USFA ile uyumlu.',
    'home_emergency_home_gas_01': 'Ortamdan çık, kıvılcım yapma, dışarıdan haber ver: genel kabul görmüş.',
    'severe_weather_weather_lightning_01': 'Gök gürültüsünde kapalı alana gir, tek ağaç altı güvenli değil: NWS ile uyumlu.',
    'severe_weather_weather_tornado_01': 'Sağlam binada pencereden uzak iç alan: NWS ile uyumlu.',
}

def set_path(card, path, value):
    field, lang, idx = path.split('.')
    lst = card[field][lang]
    if idx.startswith('+'):
        lst.insert(int(idx[1:]), value)
    else:
        lst[int(idx)] = value

new_cards = load(SRC / 'NEW_CARDS.json')
pre_items = []
card_dec = {}
for c in new_cards:
    cid = c['card_id']
    r_lvl, r_notes = rights([c['source_id']])
    if c['category'] in HEALTH_CATS:
        d, why = 'reject', 'Ruh sağlığı kategorisi: v1 sağlık kapsamı dışı (HealthPolicy).'
    elif cid in REJECT_CARDS:
        d, why = 'reject', REJECT_CARDS[cid]
    elif r_lvl == 'block':
        d, why = 'reject', 'Kaynak uygun değil.'
    elif cid in FIX_CARDS:
        d, why = 'fix', FIX_CARDS[cid][0]
    else:
        d, why = 'approve', SAFETY_NOTE.get(cid, 'Genel sivil hazırlık; riskli adım yok, yetkili yönlendirmeye bağlı.')
    card_dec[cid] = d
    pre_items.append({'id': 'card:' + cid, 'kind': 'card', 'category': c['category'],
                      'title': c['title']['tr'], 'rights': {'level': r_lvl, 'notes': r_notes},
                      'decision': d, 'note': why, 'fix': FIX_CARDS.get(cid, (None, None))[1]})

def apply_card(c):
    c = json.loads(json.dumps(c))
    d = card_dec[c['card_id']]
    if d == 'reject':
        c['review_state'] = 'rejected'
        return c
    if d == 'fix':
        for p, v in FIX_CARDS[c['card_id']][1].items():
            set_path(c, p, v)
    c['review_state'] = 'approved'
    c['reviews'] = {'rights': True, 'editor': True, 'safety': True}
    c['reviewer'] = REVIEWER
    c['reviewed_at'] = DATE
    return c

for rel, keep in (('docs/haven_v2/cards.json', lambda c: True),
                  ('assets/haven/cards.json', lambda c: c['category'] not in HEALTH_CATS)):
    cards = load(ROOT / rel)
    have = {c['card_id'] for c in cards}
    cards += [apply_card(c) for c in new_cards if keep(c) and c['card_id'] not in have]
    dump(ROOT / rel, cards)

# ---------------------------------------------------------------- ağaç
patch = load(SRC / 'QUESTION_TREE_PATCH.json')
for rel in ('docs/haven_v2/QUESTION_TREES.json', 'assets/haven/question_trees.json'):
    trees = load(ROOT / rel)
    have = {c['id'] for c in trees['categories']}
    trees['categories'] += [c for c in patch['categories'] if c['id'] not in have]
    dump(ROOT / rel, trees)

# ---------------------------------------------------------------- bölümler
chunks = [c for c in load(SRC / 'rag_chunks.json') if c['category'] in NEW_CATS]
orig_v3 = json.loads(subprocess.check_output(
    ['git', '-C', str(ROOT), 'show', 'b171127:docs/haven_v2/knowledge_v3/rag_chunks.json']))
v3_canon_by_sha = {c['content_sha256']: (c['canonical_chunk_id'].rsplit('.', 1)[0], c['locale']) for c in orig_v3}
cur_v3 = load(ROOT / 'docs/haven_v2/knowledge_v3/rag_chunks.json')
v3_state = {}
for c in cur_v3:
    v3_state[(c['canonical_chunk_id'].rsplit('.', 1)[0], c['locale'])] = c
REJECT_SECTIONS = {
    'wildfire_smoke': 'Duman ve sağlık etkileri: v1 sağlık kapsamı dışı.',
    'weather_heat': 'Sıcak ve sağlık: v1 sağlık kapsamı dışı.',
    'care_equipment': 'Tıbbi cihaz ve ilaç: sağlık kapsamı.',
    'care_children': 'Çocuk sağlık bakımı: sağlık kapsamı.',
    'health': 'v3 sağlık bölümü: v1 sağlık kapsamı dışı.',
}

sec_dec = {}
out = []
for c in chunks:
    c = json.loads(json.dumps(c))
    canon = c['canonical_chunk_id'].rsplit('.', 1)[0].removeprefix('v5.')
    ids = [s['source_id'] for s in c.get('sources', [])] or [c['source_id']]
    r_lvl, r_notes = rights(ids)
    v3 = v3_canon_by_sha.get(c['content_sha256'])
    if c['category'] in HEALTH_CATS:
        d, why, body = 'reject', 'Ruh sağlığı kategorisi: v1 kapsamı dışı.', None
    elif v3:
        prev = v3_state.get(v3)
        if prev and prev['review_state'] == 'approved':
            d, why, body = 'approve', f'v3 ile aynı metin ({v3[0]}): önceki onay ve düzeltilmiş metin kullanıldı.', prev['body']
        else:
            d, why, body = 'reject', f'v3 ile aynı metin ({v3[0]}): v3\'te reddedilmişti (sağlık veya geliştirici notu).', None
    elif canon in REJECT_SECTIONS:
        d, why, body = 'reject', REJECT_SECTIONS[canon], None
    elif r_lvl == 'block':
        d, why, body = 'reject', 'Kaynak uygun değil.', None
    else:
        meta, pres, extra = (META_TR, PRESCRIPT_TR, EXTRA_TR) if c['locale'] == 'tr' else (META_EN, PRESCRIPT_EN, EXTRA_EN)
        fixed, removed = strip_meta(c['body'], meta, pres, extra)
        if removed:
            d, why, body = 'fix', f'{len(removed)} cümle uygulamaya hitap ediyordu, çıkarıldı.', fixed
        else:
            d, why, body = 'approve', 'Genel sivil bilgi; riskli adım yok.', None
    if d == 'reject':
        c['review_state'] = 'rejected'
        c['publication_allowed'] = False
    else:
        if body is not None and body != c['body']:
            old = len(c['body'].split())
            c['word_count'] = round(c['word_count'] * len(body.split()) / old)
            c['body'] = body
            c['content_sha256'] = hashlib.sha256((c['title'] + '\n' + body).encode()).hexdigest()
        c['review_state'] = 'approved'
        c['publication_allowed'] = True
        c['clinical_review_required'] = False
        c['reviews'] = {'rights': True, 'editor': True, 'safety': True}
        c['reviewer'] = REVIEWER
        c['reviewed_at'] = DATE
    sec_dec[c['chunk_id']] = d
    if c['locale'] == 'tr':
        pre_items.append({'id': 'chunk:' + c['chunk_id'], 'kind': 'chunk', 'category': c['category'],
                          'title': c['title'], 'rights': {'level': r_lvl, 'notes': r_notes},
                          'decision': d, 'note': why})
    out.append(c)

# Elle bulunan, uygulamaya hitap eden TR cümleleri (onaylı tüm kayıtlarda).
TR_SENT_FIX = {
    ' Yanıtlar hazırlığa yönelik genel bilgiyi ve resmî olay yönlendirmesini ayrı göstermelidir.': '',
    ' Canlı bilgi yoksa belirsizlik açıkça belirtilmelidir.': '',
    'Kişisel ilaç ve tıbbi cihazlar için doğaçlama kullanım veya doz değişikliği önermeyin.':
        'Afet nedeniyle ilaç kullanımını veya dozunu kendi başınıza değiştirmeyin.',
    'Asistan canlı yol durumuna erişemediğinde bunu açıkça belirtir ve belirli bir rotanın güvenli olduğunu iddia etmez.':
        'Çevrimdışı rehber canlı yol durumunu bilemez; belirli bir rotanın güvenli olduğunu varsaymayın.',
}


def post_fix(c):
    if c.get('locale') != 'tr' or c.get('review_state') != 'approved':
        return
    body = c['body']
    for a, b in TR_SENT_FIX.items():
        body = body.replace(a, b)
    if body != c['body']:
        old = len(c['body'].split())
        c['word_count'] = round(c['word_count'] * len(body.split()) / old)
        c['body'] = body
        c['content_sha256'] = hashlib.sha256((c['title'] + '\n' + body).encode()).hexdigest()


for rel, keep in (('docs/haven_v2/knowledge_v3/rag_chunks.json', lambda c: True),
                  ('assets/haven/rag_chunks.json', lambda c: c['category'] not in HEALTH_CATS)):
    data = load(ROOT / rel)
    have = {c['chunk_id'] for c in data}
    data += [c for c in out if keep(c) and c['chunk_id'] not in have]
    for c in data:
        post_fix(c)
    dump(ROOT / rel, data)

dump(ROOT / 'docs/haven_v2/review/precheck_v5.json',
     {'generated': DATE, 'package': 'Haven_Protocol_RAG_v5_22_Topics', 'reviewer': REVIEWER,
      'basis': 'Sahip, Claude önerilerinin kendi kararı sayılmasını istedi (2026-12-12).',
      'items': pre_items})
from collections import Counter
print(Counter((i['kind'], i['decision']) for i in pre_items))
print(Counter((c['category'], c['review_state']) for c in out if c['locale'] == 'tr'))
