"""FEMA P-2064 "Are You Ready? An In-Depth Guide to Citizen Preparedness" (Eylül 2020)
-> İngilizce rehber bölümleri.

Sahip isteği (2026-12-13): yüklenen PDF; ABD federal eseri (kamu malı).
Kararlar Claude ön incelemesi, sahip yetkisiyle (Murattt).
Metne dokunulmaz: iki sütunlu sayfalar pdfplumber ile sütun sütun okunur,
satırlar birleştirilir, madde işaretleri "- " olur. Sağlık (pandemi, sıcak
çarpması belirti/tedavi, ilaç, yaralı bakımı, ruh sağlığı danışmanlığı) ve
ABD'ye özgü sigorta / federal yardım / dolandırıcılık hattı bölümleri alınmaz.

Kullanım: python3 -I tools/review/import_fema_p2064.py <P-2064.pdf>
"""
import hashlib
import json
import re
import sys
from pathlib import Path

import pdfplumber

ROOT = Path(__file__).resolve().parents[2]
CHUNKS = ROOT / 'assets/haven/rag_chunks.json'
RECORD = ROOT / 'docs/haven_v2/review/fema_p2064_2026-12-13.json'
SOURCE_ID = 'FEMAP2064'
SOURCE_URL = 'https://www.ready.gov/sites/default/files/2021-11/are-you-ready-guide.pdf'
CHECKED = '2026-12-13'
REVIEWER = 'Claude ön incelemesi, sahip yetkisiyle (Murattt)'
MAX_CHARS = 2600

# (başlık, karar, kategori, senaryolar, aşamalar, neden)
S = 'disaster'
HEADS = [
    ('Prepare for Disasters', 'drop', S, [], [], 'giriş, içerik yok'),
    ('Basic Protective Actions for all Disasters', 'drop', S, [], [],
     'PDF sayfası üst üste binen vurgulu metin, temiz okunamıyor; genel giriş'),
    ('Key Protective Actions for Specific Hazards', 'drop', S, [], [], 'yalnız başlık'),
    ('Active Shooter', 'keep', S, [], ['now'], None),
    ('Avalanche', 'keep', 'outdoor', [], ['prep', 'now'], None),
    ('Cyberattack', 'keep', S, [], ['prep'], None),
    ('Earthquake', 'keep', 'earthquake', [], ['prep', 'now', 'after'], None),
    ('Extreme Heat', 'keep', 'severe_weather', [], ['prep', 'now'], None),
    ('Financial Preparedness', 'keep', S, [], ['prep'], None),
    ('Flood', 'keep', 'flood_tsunami', [], ['prep', 'now', 'after'], None),
    ('Hurricane', 'keep', 'severe_weather', [], ['prep', 'now'], None),
    ('Landslide', 'keep', 'outdoor', [], ['prep', 'now', 'after'], None),
    ('Nuclear Explosion', 'keep', 'nuclear', ['nuclear_safety'], ['prep', 'now', 'after'], None),
    ('Pandemics', 'drop', S, [], [], 'sağlık: pandemi v1 dışında'),
    ('Power Outage', 'keep', 'home_emergency', [], ['prep', 'now'], None),
    ('Thunderstorm, Lightning, and Hail', 'keep', 'severe_weather', [], ['prep', 'now'], None),
    ('Tornado', 'keep', 'severe_weather', [], ['prep', 'now', 'after'], None),
    ('Tsunami', 'keep', 'flood_tsunami', [], ['prep', 'now', 'after'], None),
    ('Volcano', 'keep', 'outdoor', [], ['prep', 'now'], None),
    ('Wildfire', 'keep', 'fire', [], ['prep', 'now', 'after'], None),
    ('Winter Storm', 'keep', 'severe_weather', [], ['prep', 'now'], None),
    ('Make a Plan', 'keep', S, [], ['prep'], None),
    ('Create a Family Emergency Communication Plan', 'keep', S, [], ['prep'], None),
    ('Know Local Plans and Resources', 'keep', S, [], ['prep'], None),
    ('Make an Evacuation and Shelter Plan', 'keep', S, [], ['prep', 'now'], None),
    ('Gather Emergency Supplies', 'keep', S, [], ['prep'], None),
    ('Prepare Your Critical Documents', 'keep', S, [], ['prep'], None),
    ('Take Action: Protect Yourself, Your Property, and Manage Risk', 'drop', S, [], [],
     'yalnız giriş'),
    ('Keep Informed: Alerts and Warnings', 'keep', S, [], ['prep'], None),
    ('Know Your Insurance Options and Document Your Property', 'drop', S, [], [],
     'ABD sigorta sistemi (NFIP); konu kaymasına yol açıyor'),
    ('Protect Your Property', 'keep', S, [], ['prep'], None),
    ('Practice Your Disaster Plans', 'keep', S, [], ['prep'], None),
    ('Recovering from a Disaster', 'drop', S, [], [], 'giriş: sigorta ve sağlık'),
    ('Before You Enter Your Home', 'keep', S, [], ['after'], None),
    ('Inside Your Home', 'keep', S, [], ['after'], None),
    ('File an Insurance Claim', 'drop', S, [], [], 'ABD sigorta talebi'),
    ('Coping with Disaster', 'drop', S, [], [], 'ruh sağlığı danışmanlığı ve salgın'),
    ('Disaster Assistance', 'drop', S, [], [], 'ABD federal yardım ve dolandırıcılık hattı'),
    ('Give Support', 'keep', S, [], ['after'], None),
]
# (başlık, başlangıç, bitiş dahil, neden)
CUTS = [
    ('Avalanche', 'Treat others for suffocation', 'or shock.', 'tıbbi: yaralı tedavisi'),
    ('Extreme Heat', 'Know and watch the signs of heat-related illnesses',
     'until emergency medical personnel arrive.', 'tıbbi: sıcak çarpması belirti ve tedavisi'),
    ('Power Outage', 'If the power is out for more than a day, discard any medication',
     'says otherwise.', 'ilaç'),
]


def columns(pdf_path):
    """İki sütunlu sayfa: ortayı kesen satırlar tam genişlik bant, aradakiler
    önce sol sonra sağ sütun. Bantlar çakışmaz (within_bbox)."""
    out = []
    for page in pdfplumber.open(pdf_path).pages:
        mid, W, H = page.width / 2, page.width, page.height
        words = sorted(page.extract_words(x_tolerance=1.5), key=lambda w: w['top'])
        rows = []
        for w in words:
            if rows and w['top'] - rows[-1]['top'] < 2:
                r = rows[-1]
                r['bottom'] = max(r['bottom'], w['bottom'])
            else:
                r = {'top': w['top'], 'bottom': w['bottom'], 'full': False, 'ws': []}
                rows.append(r)
            if w['x0'] < mid - 4 and w['x1'] > mid + 4:
                r['full'] = True
            r['ws'].append(w)
        for r in rows:
            left = [w['x1'] for w in r['ws'] if w['x1'] <= mid + 4]
            right = [w['x0'] for w in r['ws'] if w['x0'] >= mid - 4]
            if left and right and min(right) - max(left) < 10:
                r['full'] = True  # tam genişlik satır, ortada boşluk denk gelmiş
        bands = []
        for r in rows:
            if bands and bands[-1]['full'] == r['full']:
                bands[-1]['bottom'] = max(bands[-1]['bottom'], r['bottom'])
            else:
                bands.append({k: r[k] for k in ('top', 'bottom', 'full')})
        for k, bd in enumerate(bands):
            t0 = 0 if k == 0 else (bands[k - 1]['bottom'] + bd['top']) / 2
            b0 = H if k == len(bands) - 1 else (bd['bottom'] + bands[k + 1]['top']) / 2
            t0, b0 = max(0, min(t0, bd['top'] - 0.5)), min(H, max(b0, bd['bottom'] + 0.5))
            boxes = [(0, t0, W, b0)] if bd['full'] else [(0, t0, mid, b0), (mid, t0, W, b0)]
            for box in boxes:
                out.append(page.within_bbox(box).extract_text(use_text_flow=True) or '')
                out.append('')
    return '\n'.join(out).split('\n')


def blocks_of(lines):
    out = []
    for l in lines:
        s = l.strip()
        if not s or re.match(r'^([ivx]+|\d+) Ready\.gov$', s):
            continue
        if s in ('•', '−'):
            out.append('- ' if s == '•' else '  - ')
            continue
        if out and out[-1] in ('- ', '  - '):
            out[-1] += s
        elif s.startswith('• '):
            out.append('- ' + s[2:])
        elif s.startswith('− '):
            out.append('  - ' + s[2:])
        elif out and not out[-1].endswith(('.', ':')) or (out and out[-1].startswith(('- ', '  - ')) and s[:1].islower()):
            out[-1] += ' ' + s
        else:
            out.append(s)
    return [re.sub(r'(?<=\S)\s+', ' ', b).replace('- ', '- ', 1) for b in out]


def pieces(blocks):
    parts, cur = [], []
    for b in blocks:
        size = sum(len(x) + 1 for x in cur)
        if cur and size + len(b) > MAX_CHARS:
            parts.append(cur)
            cur = []
        cur.append(b)
    if cur:
        parts.append(cur)
    return parts


def main(pdf_path):
    lines = columns(pdf_path)
    start = [i for i, l in enumerate(lines) if l.strip() == 'Prepare for Disasters'][-1]
    lines = lines[start:]
    names = [h[0] for h in HEADS]
    sec, cur, i = {}, None, 0
    while i < len(lines):
        hit = None
        if lines[i].strip():
            parts, k = [], i
            while k < len(lines) and len(parts) < 3:
                if lines[k].strip():
                    parts.append(lines[k].strip())
                    j = ' '.join(parts)
                    if j in names and j not in sec:
                        hit = (j, k + 1 - i)
                        break
                elif k > i + 4:
                    break
                k += 1
            if not hit:
                for nm in names:
                    if nm not in sec and lines[i].strip().startswith(nm + ' ') \
                            and not lines[i].strip().endswith(tuple('0123456789')):
                        cur = nm
                        sec[cur] = [lines[i].strip()[len(nm) + 1:]]
                        i += 1
                        break
                else:
                    nm = None
                if nm:
                    continue
        if hit:
            cur = hit[0]
            sec[cur] = []
            i += hit[1]
            continue
        if cur:
            sec[cur].append(lines[i])
        i += 1
    for h in HEADS:  # okunamayan düşük öncelikli başlık: önceki (atılan) bölüme karışır
        if h[0] not in sec and h[1] == 'drop':
            sec[h[0]] = []
    missing = [n for n in names if n not in sec]
    if missing:
        sys.exit(f'headings not found: {missing}')
    rec = {'source_id': SOURCE_ID, 'reviewer': REVIEWER, 'checked': CHECKED,
           'dropped': [], 'cuts': [], 'chunks': []}
    chunks = []
    for name, decision, cat, scen, stages, why in HEADS:
        if decision == 'drop':
            rec['dropped'].append({'heading': name, 'reason': why,
                                   'chars': sum(len(x) for x in sec[name])})
            continue
        text = '\n'.join(blocks_of(sec[name]))
        for (m, a, b, reason) in CUTS:
            if m != name:
                continue
            si = text.find(a)
            ei = text.find(b, si)
            if si < 0 or ei < 0:
                sys.exit(f'cut not found: {m} {a!r}')
            si = text.rfind('\n', 0, si) + 1
            ei += len(b)
            rec['cuts'].append({'heading': m, 'reason': reason,
                                'removed': ' '.join(text[si:ei].split())})
            text = (text[:si] + text[ei:]).replace('\n\n', '\n').strip()
        parts = pieces(text.split('\n'))
        for n, part in enumerate(parts, 1):
            body = '\n'.join(part)
            title = f'FEMA Are You Ready: {name}'
            if len(parts) > 1:
                title += f' ({n}/{len(parts)})'
            cid = 'fema2064.' + re.sub(r'[^a-z0-9]+', '_', name.lower()).strip('_') \
                + (f'.{n}' if len(parts) > 1 else '')
            chunks.append({
                'chunk_id': cid + '.en', 'canonical_chunk_id': cid, 'section_id': cid,
                'category': cat, 'locale': 'en', 'cross_locale': True,
                'title': title, 'body': body, 'word_count': len(body.split()),
                'scenario_keys': scen, 'card_ids': [], 'stages': stages,
                'source_id': SOURCE_ID, 'source_url': SOURCE_URL,
                'source_checked_date': CHECKED,
                'sources': [{'source_id': SOURCE_ID, 'source_url': SOURCE_URL,
                             'title': 'FEMA P-2064 Are You Ready? (September 2020)',
                             'publisher': 'FEMA', 'source_checked_date': CHECKED,
                             'access_status': 'uploaded_pdf',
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
    existing = [c for c in existing if not c['chunk_id'].startswith('fema2064.')]
    CHUNKS.write_text(json.dumps(existing + chunks, ensure_ascii=False, indent=2) + '\n',
                      encoding='utf-8')
    RECORD.write_text(json.dumps(rec, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print(f'{len(chunks)} chunks, dropped {len(rec["dropped"])}, cuts {len(rec["cuts"])}')


if __name__ == '__main__':
    main(sys.argv[1])
