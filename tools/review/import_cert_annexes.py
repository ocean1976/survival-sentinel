"""CERT Hazard Annexes (FEMA, Ağustos 2019) -> İngilizce rehber bölümleri.

Sahip isteği (2026-12-13): kitabı bölüm bölüm, metne dokunmadan ekle;
tıbbi kısımlar çıkarılsın; eğitimli gönüllüye yönelik kısımlar "DİKKAT"
etiketiyle yalnız ayrıntılı rehberde olsun. Kararlar Claude ön incelemesi,
sahip yetkisiyle (Murattt).

Kullanım:
  pdftotext <CERT_HazardAnnexes.pdf> /tmp/annex.txt
  python3 -I tools/review/import_cert_annexes.py /tmp/annex.txt

Metin değiştirilmez: yalnız satır sonları birleştirilir, madde işaretleri
"- " olur. Çıkarılanlar (tıbbi bloklar, tablolar, mit/gerçek tabloları)
kayıtta tek tek listelenir: docs/haven_v2/review/cert_annexes_2026-12-13.json
"""
import hashlib
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CHUNKS = ROOT / 'assets/haven/rag_chunks.json'
RECORD = ROOT / 'docs/haven_v2/review/cert_annexes_2026-12-13.json'
SOURCE_ID = 'CERTHA'
SOURCE_URL = ('https://www.ready.gov/sites/default/files/'
              '2019.CERT_.HazardAnnexes.PM_.FINAL_.508c.pdf')
CHECKED = '2026-12-13'
REVIEWER = 'Claude ön incelemesi, sahip yetkisiyle (Murattt)'
MAX_CHARS = 2600

HEADING = re.compile(
    r'^(INTRODUCTION|NUCLEAR [A-Z ]+|[A-Z][A-Za-z ]* Impacts|'
    r'[A-Z][A-Za-z ]* Facts|[A-Z][A-Za-z ]* Preparedness|'
    r'During (an? )?[A-Z][A-Za-z ]+|After (an? )?[A-Z][A-Za-z ]+|'
    r'During Extreme Heat|Home Fires|Wildfires|Types of Volcanoes|'
    r'Alerts and Warnings|Protecting Property|Tsunamis and Earthquakes|'
    r'Emergency Planning Zones|Minimizing Radiation Exposure|'
    r'Nuclear Emergency Terms|Hazards|What to do [A-Za-z]+: [A-Za-z ]+|'
    r'Take an Active Role in Your Safety|'
    r'Severe Thunderstorm Watches and Warnings|Flood Awareness|'
    r'Frequency of Hurricanes|Saffir-Simpson Hurricane Scale|'
    r'Enhanced Fujita Damage Scale|Eruptions|Accompanying Hazards|Myth)$')

# Bütünüyle alınmayan bölümler: tablo ya da mit/gerçek tablosu (PDF'ten
# düz metne bozuk çıkıyor, eylem içermiyor).
DROP_SECTIONS = {
    ('Hurricane', 'Saffir-Simpson Hurricane Scale'): 'tablo',
    ('Tornado', 'Enhanced Fujita Damage Scale'): 'tablo',
    ('Earthquake', 'Myth'): 'mit/gerçek tablosu',
    ('Extreme Heat', 'Myth'): 'mit/gerçek tablosu (sıcak çarpması satırı tıbbi)',
    ('Tornado', 'Myth'): 'mit/gerçek tablosu',
    ('Tsunami', 'Myth'): 'mit/gerçek tablosu',
}

# Bölüm içinden çıkarılan aralıklar: (afet, başlık, başlangıç, bitiş dahil,
# neden). Başlangıç ve bitiş metinde tam geçmeli.
CUTS = [
    ('Avalanche', 'Avalanche Preparedness',
     'Table 1: North American Public Avalanche Danger Scale', 'Danger Level',
     'tablo'),
    ('Avalanche', 'After an Avalanche',
     'If an avalanche buries your partner', 'is commonly required for avalanche victims.',
     'tıbbi: kurtarılanın tedavisi; eğitimli kurtarma'),
    ('Earthquake', 'Earthquake Facts',
     'Table 2 below displays intensity levels',
     'Objects thrown into the air.', 'tablo (büyüklük, Mercalli)'),
    ('Earthquake', 'After an Earthquake',
     'Table 4 below reviews some common myths', 'Table 4: Earthquake Myths and Facts',
     'mit tablosu girişi'),
    ('Extreme Heat', 'During Extreme Heat',
     'Heat cramps: Heat cramps are often', 'open in case the victim begins vomiting.',
     'tıbbi: sıcak krampı, sıcak bitkinliği, sıcak çarpması belirti ve müdahale'),
    ('Extreme Heat', 'During Extreme Heat',
     'Table 5 below reviews some common myths', 'Table 5: Extreme Heat Myths and Facts',
     'mit tablosu girişi'),
    ('Hurricane', 'Frequency of Hurricanes', None, None, None),
    ('Tornado', 'After a Tornado',
     'Table 8 below reviews some common myths', 'Table 8: Tornado Myths and Facts',
     'mit tablosu girişi'),
    ('Tsunami', 'After a Tsunami',
     'Table 9 below reviews some common myths', 'Table 9: Tsunami Myths and Facts',
     'mit tablosu girişi'),
    ('Winter Storm', 'Winter Storm Facts',
     'Frostbite: Frostbite is a bodily injury',
     'Place an unconscious patient in the recovery position.',
     'tıbbi: donma ve hipotermi belirti ve müdahale'),
]

# Eğitim ve ekipman gerektiren bölümler: DİKKAT etiketi, yalnız ayrıntılı
# rehber (ilk cevap ya da acil ekran değil).
TRAINED = {
    ('Avalanche', 'During an Avalanche'):
        'Eğitim ve çığ ekipmanı (verici, sonda, kürek) gerektirir.',
}

# Afet -> (kategori, aşama -> senaryolar)
MAP = {
    'Avalanche': ('severe_weather', {'*': ['weather_winter']}),
    'Earthquake': ('earthquake', {'prep': ['quake_prep'], 'now': ['quake_shaking'],
                                  'after': ['quake_after', 'quake_trapped'],
                                  '*': ['quake_prep', 'quake_shaking', 'quake_after']}),
    'Extreme Heat': ('severe_weather', {'*': ['weather_heat']}),
    'Fire': ('fire', {'prep': ['fire_prep'], 'now': ['fire_escape'],
                      'after': ['fire_escape'], '*': ['fire_prep', 'fire_escape']}),
    'Floods': ('flood_tsunami', {'prep': ['flood_warning'], 'now': ['flood_water'],
                                 'after': ['flood_return'],
                                 '*': ['flood_warning', 'flood_water', 'flood_return']}),
    'Hurricane': ('severe_weather', {'*': []}),
    'Landslide': ('disaster', {'*': []}),
    'Nuclear Emergencies': ('nuclear', {'prep': ['nuclear_prepare'],
                                        'now': ['nuclear_safety'],
                                        'after': ['nuclear_safety'],
                                        '*': ['nuclear_warning', 'nuclear_safety']}),
    'Thunderstorms': ('severe_weather', {'*': ['weather_lightning']}),
    'Tornado': ('severe_weather', {'*': ['weather_tornado']}),
    'Tsunami': ('flood_tsunami', {'*': ['tsunami_warning']}),
    'Volcano': ('disaster', {'*': []}),
    'Winter Storm': ('severe_weather', {'*': ['weather_winter']}),
}
WILDFIRE = {'prep': ['wildfire_alert'], 'now': ['wildfire_alert', 'wildfire_smoke'],
            'after': ['wildfire_alert'], '*': ['wildfire_alert']}


def stage_of(heading):
    h = heading.lower()
    if 'preparedness' in h or 'awareness' in h or 'what to do now' in h \
            or 'protecting property' in h:
        return 'prep'
    if h.startswith('during') or 'survive' in h:
        return 'now'
    if h.startswith('after') or 'be safe' in h:
        return 'after'
    return None


def split_annexes(raw):
    out, order = {}, []
    for page in raw.split('\f'):
        lines = page.split('\n')
        name = None
        for l in lines[:3]:
            m = re.match(r'^CERT Hazard Annex: (.+)$', l.strip())
            if m:
                name = m.group(1).strip()
                break
        if not name:
            continue
        body = []
        for l in lines:
            s = l.strip()
            if s.startswith('CERT Hazard Annex: ') or s == 'Participant Manual':
                continue
            if s == 'August 2019' or re.match(r'^Page [A-Z]{2}-\d+$', s):
                continue
            if s == '[This page intentionally left blank]':
                continue
            body.append(l.rstrip())
        if name not in out:
            out[name] = []
            order.append(name)
        out[name].append('\n'.join(body))
    return [(n, '\n'.join(out[n])) for n in order]


def sections(annex, text):
    cur, buf, res = 'INTRODUCTION', [], []
    for l in text.split('\n'):
        s = l.strip()
        if HEADING.match(s) and cur != 'Myth':
            if '\n'.join(buf).strip():
                res.append([annex, cur, '\n'.join(buf).strip()])
            cur, buf = s, []
            continue
        buf.append(l)
    if '\n'.join(buf).strip():
        res.append([annex, cur, '\n'.join(buf).strip()])
    return res


def reflow(text):
    """Satırları paragraflara birleştirir; kelimelere dokunmaz."""
    items, cur = [], []
    for l in text.split('\n'):
        s = l.strip()
        if not s:
            continue
        if s == '•':
            if cur:
                items.append(' '.join(cur))
            cur = ['-']
            continue
        if s.startswith('- '):
            if cur:
                items.append(' '.join(cur))
            cur = ['  ' + s]
            continue
        cur.append(s)
    if cur:
        items.append(' '.join(cur))
    out = []
    for it in items:
        it = re.sub(r'\s+', ' ', it).strip()
        if it.startswith('- ') or it == '-':
            out.append(it)
        elif it.startswith('-'):
            out.append(it)
        else:
            out.append(it)
    # "  - x" alt maddeleri girintili kalsın
    res = []
    for it, orig in zip(out, items):
        res.append(('  ' + it) if orig.startswith('  - ') else it)
    return '\n'.join(r for r in res if r.strip() not in ('-', ''))


def pieces(body):
    """Uzun bölümü madde sınırından MAX_CHARS altına böler."""
    lines = body.split('\n')
    parts, cur = [], []
    for l in lines:
        size = sum(len(x) + 1 for x in cur)
        if cur and size + len(l) > MAX_CHARS and not l.startswith('  '):
            parts.append('\n'.join(cur))
            cur = []
        cur.append(l)
    if cur:
        parts.append('\n'.join(cur))
    return parts


def slug(s):
    return re.sub(r'[^a-z0-9]+', '_', s.lower()).strip('_')


def main(txt_path):
    raw = Path(txt_path).read_text(encoding='utf-8')
    record = {'source_id': SOURCE_ID, 'source_url': SOURCE_URL,
              'reviewer': REVIEWER, 'checked': CHECKED,
              'dropped_sections': [], 'cuts': [], 'trained': [], 'chunks': []}
    secs = []
    for name, text in split_annexes(raw):
        secs.extend(sections(name, text))
    used_cuts = set()
    chunks = []
    fire_part = 'home'
    for annex, heading, text in secs:
        if annex == 'Fire' and heading.startswith('Wildfire'):
            fire_part = 'wild'
        key = (annex, heading)
        if key in DROP_SECTIONS:
            record['dropped_sections'].append(
                {'annex': annex, 'heading': heading, 'reason': DROP_SECTIONS[key],
                 'chars': len(text)})
            continue
        for i, (a, h, start, end, why) in enumerate(CUTS):
            if (a, h) != key or start is None:
                continue
            si = text.find(start)
            ei = text.find(end, si)
            if si < 0 or ei < 0:
                sys.exit(f'cut not found: {a} / {h} / {start!r}')
            ei += len(end)
            # Kesilen kısım bir madde başlıyorsa önceki "•" da gitsin.
            pre = text[:si].rstrip()
            if pre.endswith('•'):
                pre = pre[:-1]
            record['cuts'].append({'annex': a, 'heading': h, 'reason': why,
                                   'removed': ' '.join(text[si:ei].split())})
            text = pre + '\n' + text[ei:]
            used_cuts.add(i)
        body = reflow(text)
        if len(body) < 40:
            continue
        stage = stage_of(heading)
        cat, smap = MAP[annex]
        if annex == 'Fire' and fire_part == 'wild':
            smap = WILDFIRE
        scen = smap.get(stage or '*', smap['*'])
        title_head = 'Overview' if heading == 'INTRODUCTION' else heading.title() \
            if heading.isupper() else heading
        trained = TRAINED.get(key)
        parts = pieces(body)
        for n, part in enumerate(parts, 1):
            title = f'CERT {annex}: {title_head}'
            if len(parts) > 1:
                title += f' ({n}/{len(parts)})'
            if trained:
                title = f'DİKKAT, eğitimli kişiler için: {title}'
            cid = f'cert.{slug(annex)}.{slug(title_head)}' + (f'.{n}' if len(parts) > 1 else '')
            sha = hashlib.sha256(part.encode('utf-8')).hexdigest()
            chunks.append({
                'chunk_id': cid + '.en',
                'canonical_chunk_id': cid,
                'section_id': cid,
                'category': cat,
                'locale': 'en',
                'cross_locale': True,
                'title': title,
                'body': part,
                'word_count': len(part.split()),
                'scenario_keys': scen,
                'card_ids': [],
                'stages': [stage] if stage else [],
                'source_id': SOURCE_ID,
                'source_url': SOURCE_URL,
                'source_checked_date': CHECKED,
                'sources': [{
                    'source_id': SOURCE_ID, 'source_url': SOURCE_URL,
                    'title': 'CERT Basic Training: Hazard Annexes, Participant Manual (2019)',
                    'publisher': 'FEMA', 'source_checked_date': CHECKED,
                    'access_status': 'uploaded_pdf', 'reuse_status': 'federal_candidate'}],
                'content_sha256': sha,
                'review_state': 'approved',
                'publication_allowed': True,
                'clinical_review_required': False,
                'reviews': {'rights': True, 'editor': True, 'safety': True},
                'reviewer': REVIEWER,
                'reviewed_at': CHECKED,
                'tier': 'trained' if trained else 'public',
                'tier_note': trained or '',
                'urgent_display_rule': 'detail_only' if trained else 'follow_existing_risk_gate',
                'scope': 'civilian_public_safety',
                'section_kind': 'verbatim_federal_text',
                'index_allowed': True,
                'retrieval_mode': 'lexical_index',
            })
            if trained:
                record['trained'].append({'chunk_id': cid + '.en', 'note': trained})
            record['chunks'].append({'chunk_id': cid + '.en', 'title': title,
                                     'chars': len(part)})
    missing = [c for i, c in enumerate(CUTS) if c[2] is not None and i not in used_cuts]
    if missing:
        sys.exit(f'unused cuts: {missing}')
    existing = json.loads(CHUNKS.read_text(encoding='utf-8'))
    existing = [c for c in existing if not c['chunk_id'].startswith('cert.')]
    ids = [c['chunk_id'] for c in chunks]
    assert len(ids) == len(set(ids)), 'duplicate chunk ids'
    CHUNKS.write_text(json.dumps(existing + chunks, ensure_ascii=False, indent=2) + '\n',
                      encoding='utf-8')
    RECORD.write_text(json.dumps(record, ensure_ascii=False, indent=1) + '\n',
                      encoding='utf-8')
    print(f'{len(chunks)} chunks, {len(record["cuts"])} cuts, '
          f'{len(record["dropped_sections"])} dropped sections')


if __name__ == '__main__':
    main(sys.argv[1])
