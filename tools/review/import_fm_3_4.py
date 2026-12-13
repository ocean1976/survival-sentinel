"""ABD Ordusu FM 3-4 NBC Protection (1992, Change 1-2 işlenmiş) -> İngilizce rehber bölümleri.

Sahip isteği (2026-12-13): yüklenen iki el kitabından bu (Dist A doğrulandı:
"Approved for public release; distribution is unlimited."). FM 3-25.26 Map
Reading (2005/C1) "U.S. Government agencies and their contractors only"
olduğu için ALINMADI.
Kararlar Claude ön incelemesi, sahip yetkisiyle (Murattt).

Kitabın çoğu askerî (MOPP teçhizatı, birlik analizi, toplu koruma sistemi
SOP'u): yalnız 4. bölümden sivile uygun nükleer korunma kısımları alınır.
Biyolojik bölüm (hijyen, aşı: sağlık, v1 dışında), tıbbi kısımlar, araç ve
uçak, sis perdesi ve çadır (sahra hastanesi) alınmaz.

Kullanım: python3 -I tools/review/import_fm_3_4.py <pdf'ten_metin.txt>
Metin değiştirilmez: satırlar birleştirilir, madde işareti -> "- ".
"""
import hashlib
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CHUNKS = ROOT / 'assets/haven/rag_chunks.json'
RECORD = ROOT / 'docs/haven_v2/review/fm_3_4_2026-12-13.json'
SOURCE_ID = 'FM34NBC'
SOURCE_URL = 'https://www.globalsecurity.org/wmd/library/policy/army/fm/3-4/index.html'
CHECKED = '2026-12-13'
REVIEWER = 'Claude ön incelemesi, sahip yetkisiyle (Murattt)'
MAX_CHARS = 2600

# 4. bölüm alt başlıkları sırayla: (başlık, karar, neden). Başlık bir sonraki
# başlığa kadar olan metni kapsar.
HEADS = [
    ('Terrain Use', 'keep', None),
    ('Hills and Mountains', 'keep', None),
    ('Depressions and Obstructions', 'keep', None),
    ('Obscuration', 'drop', 'askerî sis perdesi birlikleri'),
    ('Actions Before an Attack', 'keep', None),
    ('Shelter Selection', 'keep', None),
    ('Foxholes', 'keep', None),
    ('Field-Expedient Overhead Cover', 'keep', None),
    ('Earth-Shielded Positions', 'keep', None),
    ('Buildings', 'keep', None),
    ('Tents', 'drop', 'sahra hastanesi ve hasta yatağı (tıbbi ortam)'),
    ('Armored Vehicles', 'drop', 'tank ve zırhlı araç (askerî)'),
    ('Wheeled Vehicles', 'drop', 'askerî araç operasyonu'),
    ('Aircraft Ground Operations', 'drop', 'askerî uçak'),
    ('Electromagnetic Pulse', 'keep', None),
    ('Actions During an Attack', 'keep', None),
    ('Immediate Actions', 'keep', None),
    ('Nuclear Casualties', 'drop', 'tıbbi: yaralı bakımı ve radyasyon yaralıları'),
    ('Actions After an Attack', 'keep', None),
    ('Nuclear Effects in Special Environments', 'drop', 'yalnız eke yönlendirme'),
]
# Bir bölüm grubu tek başlık altında toplanır (modelin bağlamı bütün kalsın).
GROUPS = [
    ('Terrain Use', ['prep', 'now'], ['Terrain Use', 'Hills and Mountains', 'Depressions and Obstructions']),
    ('Shelter Selection', ['prep', 'now'], ['Actions Before an Attack', 'Shelter Selection', 'Foxholes',
                           'Field-Expedient Overhead Cover']),
    ('Earth Shielding', ['prep'], ['Earth-Shielded Positions']),
    ('Buildings as Shelter', ['prep', 'now'], ['Buildings']),
    ('Electromagnetic Pulse', ['prep'], ['Electromagnetic Pulse']),
    ('Actions During and After a Nuclear Blast', ['now', 'after'], ['Actions During an Attack',
                                                  'Immediate Actions', 'Actions After an Attack']),
]
DROPPED_CHAPTERS = [
    ('Introduction, Chapter 1-3', 'askerî teçhizat (MOPP, maske, antidot), birlik MOPP analizi, '
     'kimyasal zafiyet değerlendirmesi, misilleme'),
    ('Chapter 5 Biological Protection', 'sağlık (aşı, hijyen, ilk yardım): v1 sağlık kapsamı dışında'),
    ('Chapter 6, Appendix A-B', 'askerî toplu koruma sistemleri ve SOP, özel ortam operasyonları'),
]


def blocks_of(lines):
    out = []
    prev_blank = False
    for l in short_lines(lines):
        s = l.replace('\x01\x02', '-').strip()
        if not s:
            prev_blank = True
            continue
        if s.startswith('- ') or not out or out[-1].endswith(':') or prev_blank:
            out.append(s)
            prev_blank = False
            continue
        elif out[-1].startswith('- ') and out[-1].endswith('.') and s[0].isupper():
            out.append(s)
        else:
            out[-1] += ' ' + s
        prev_blank = False
    return blocks_split([re.sub(r'\s+', ' ', b) for b in out])


def short_lines(lines):
    """PDF'te paragraf işareti yok: kısa ve noktayla biten satır paragrafı bitirir."""
    out = []
    for l in lines:
        s = l.replace('\r', '').rstrip()
        out.append(s)
        if s.strip().endswith('.') and len(s.strip()) < 60:
            out.append('')
    return out


def blocks_split(blocks):
    out = []
    for b in blocks:
        while len(b) > MAX_CHARS:
            cut = b.rfind('. ', 0, MAX_CHARS) + 1
            out.append(b[:cut])
            b = b[cut:].strip()
        out.append(b)
    return out


def pieces(blocks):
    heads = {h[0] for h in HEADS}
    parts, cur = [], []
    for b in blocks:
        size = sum(len(x) + 1 for x in cur)
        if cur and size + len(b) > MAX_CHARS and not all(x in heads for x in cur):
            parts.append(cur)
            cur = []
        cur.append(b)
    if cur:
        parts.append(cur)
    return parts


def main(path):
    lines = Path(path).read_text(encoding='utf-8', errors='replace').split('\n')
    starts = [i for i, l in enumerate(lines) if l.strip() == 'Chapter 4']
    ends = [i for i, l in enumerate(lines) if l.strip() == 'Chapter 5']
    ch = lines[starts[-1]:ends[-1]]
    names = [h[0] for h in HEADS]
    sec, cur = {}, None
    for l in ch:
        s = l.strip()
        if s in names and s not in sec:
            cur = s
            sec[cur] = []
            continue
        if cur:
            sec[cur].append(l)
    missing = [n for n in names if n not in sec]
    if missing:
        sys.exit(f'headings not found: {missing}')
    rec = {'source_id': SOURCE_ID, 'reviewer': REVIEWER, 'checked': CHECKED,
           'distribution': 'Approved for public release; distribution is unlimited.',
           'not_imported': {'FM 3-25.26 Map Reading and Land Navigation (2005, C1 2006)':
                            'Distribution authorized to U.S. Government agencies and their '
                            'contractors only'},
           'dropped_chapters': [{'part': p, 'reason': r} for p, r in DROPPED_CHAPTERS],
           'dropped': [{'heading': h, 'reason': w, 'chars': sum(len(x) for x in sec[h])}
                       for h, d, w in HEADS if d == 'drop'],
           'chunks': []}
    chunks = []
    for title_head, stages, heads in GROUPS:
        blocks = []
        for h in heads:
            blocks.append(h)
            blocks += blocks_of(sec[h])
        parts = pieces(blocks)
        for n, part in enumerate(parts, 1):
            body = '\n'.join(part)
            title = f'Army NBC Protection, Nuclear: {title_head}'
            if len(parts) > 1:
                title += f' ({n}/{len(parts)})'
            cid = 'fm34.nuclear.' + re.sub(r'[^a-z0-9]+', '_', title_head.lower()).strip('_') \
                + (f'.{n}' if len(parts) > 1 else '')
            chunks.append({
                'chunk_id': cid + '.en', 'canonical_chunk_id': cid, 'section_id': cid,
                'category': 'nuclear', 'locale': 'en', 'cross_locale': True,
                'title': title, 'body': body, 'word_count': len(body.split()),
                'scenario_keys': ['nuclear_safety', 'nuclear_prepare'], 'card_ids': [], 'stages': stages,
                'source_id': SOURCE_ID, 'source_url': SOURCE_URL,
                'source_checked_date': CHECKED,
                'sources': [{'source_id': SOURCE_ID, 'source_url': SOURCE_URL,
                             'title': 'FM 3-4 NBC Protection (US Army / USMC, 1992, C2 1996)',
                             'publisher': 'US Army', 'source_checked_date': CHECKED,
                             'access_status': 'uploaded_text',
                             'reuse_status': 'federal_candidate'}],
                'content_sha256': hashlib.sha256(body.encode()).hexdigest(),
                'review_state': 'approved', 'publication_allowed': True,
                'clinical_review_required': False,
                'reviews': {'rights': True, 'editor': True, 'safety': True},
                'reviewer': REVIEWER, 'reviewed_at': CHECKED,
                'tier': 'public', 'tier_note': '',
                'urgent_display_rule': 'follow_existing_risk_gate',
                'scope': 'civilian_public_safety', 'section_kind': 'verbatim_federal_text',
                'index_allowed': True, 'retrieval_mode': 'lexical_index',
            })
            rec['chunks'].append({'chunk_id': cid + '.en', 'title': title, 'chars': len(body)})
    existing = json.loads(CHUNKS.read_text(encoding='utf-8'))
    existing = [c for c in existing if not c['chunk_id'].startswith('fm34.')]
    CHUNKS.write_text(json.dumps(existing + chunks, ensure_ascii=False, indent=2) + '\n',
                      encoding='utf-8')
    RECORD.write_text(json.dumps(rec, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print(f'{len(chunks)} chunks, dropped {len(rec["dropped"])} headings')


if __name__ == '__main__':
    main(sys.argv[1])
