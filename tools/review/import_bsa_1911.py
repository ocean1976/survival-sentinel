"""Boy Scouts of America Handbook (1911) -> 2 İngilizce rehber bölümü.

Sahip isteği (2026-12-13). 1911 ABD yayını, kamu malı (Project Gutenberg
#29558 metni; Gutenberg adı ve lisans metni alınmaz). Kararlar Claude ön
incelemesi, sahip yetkisiyle (Murattt).

Kitabın büyük kısmı izci örgütü, doğa bilgisi, oyunlar, vatandaşlık; sağlık,
ilk yardım ve suda kurtarma (tıbbi, eski), mantar ve bitki tanıma (zehirlenme
riski), avcılık alınmaz. Eski ve bugün uygunsuz dil içeren bölümler de
alınmaz. Yalnız zamansız iki kısım: saatle yön bulma ve ormanda kaybolunca
ne yapılır (anı kısmı hariç). Başlıkta "1911" yazar: model eski kaynak olduğunu
görsün; ATP / FEMA ile çelişirse onlar geçerlidir.

Kullanım: python3 -I tools/review/import_bsa_1911.py <metin.txt>
"""
import hashlib
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CHUNKS = ROOT / 'assets/haven/rag_chunks.json'
RECORD = ROOT / 'docs/haven_v2/review/bsa_1911_2026-12-13.json'
SOURCE_ID = 'BSA1911'
SOURCE_URL = 'https://www.gutenberg.org/ebooks/29558'
CHECKED = '2026-12-13'
REVIEWER = 'Claude ön incelemesi, sahip yetkisiyle (Murattt)'

# (başlık, başlangıç satırı, bitiş metni dahil, aşamalar)
PARTS = [
    ('Using a Watch as a Compass', 'The Watch for a Compass', 'unless the clouds are very heavy.',
     ['now']),
    ('What To Do When Lost in the Woods', 'What To Do When Lost in the Woods',
     'A good fire is the best friend of a lost man.', ['now']),
]


# Bugün uygunsuz sayılan kalıplaşmış ifadeler: cümle bütün olarak çıkarılır
# (metin değiştirilmez).
DROP_SENTENCES = [
    'Hunters, Indians, yes, birds and beasts, get lost at times.',
    'When you do miss your way, the first thing to remember is, like the Indian, '
    '"You are not lost; it is the teepee that is lost."',
    'The Pole or North Star, and the Great Bear (also called the Dipper and the Pointers), '
    'should be known to every boy as they are to every Indian.',
]


def main(path):
    raw = Path(path).read_text(encoding='utf-8', errors='replace')
    lines = [l for l in raw.split('\n')
             if 'gutenberg.org' not in l and 'AM Boy Scout Handbook' not in l
             and not l.strip().startswith('(From ') and not l.strip().startswith("(Ladies'")]
    text = '\n'.join(lines)
    chunks, rec = [], {'source_id': SOURCE_ID, 'reviewer': REVIEWER, 'checked': CHECKED,
                       'license': 'US publication 1911, public domain',
                       'kept_only': [p[0] for p in PARTS], 'chunks': []}
    for title_head, start, end, stages in PARTS:
        si = text.find('\n' + start + '\n')
        ei = text.find(end, si)
        if si < 0 or ei < 0:
            sys.exit(f'not found: {start}')
        body = text[si + len(start) + 2:ei + len(end)]
        body = re.sub(r'\{\d+\}\s*', '', body)
        paras, cur = [], ''
        for l in body.split('\n'):
            s = l.strip()
            if not s:
                continue
            cur = (cur + ' ' + s).strip()
            if s.endswith(('.', ':', '"')) and len(s) < 150:
                paras.append(cur)
                cur = ''
        if cur:
            paras.append(cur)
        body = '\n'.join(paras)
        for d in DROP_SENTENCES:
            if d in body:
                body = body.replace(d + ' ', '').replace(d, '')
                rec.setdefault('dropped_sentences', []).append(d)
        title = f'Boy Scout Handbook (1911): {title_head}'
        cid = 'bsa1911.' + re.sub(r'[^a-z0-9]+', '_', title_head.lower()).strip('_')
        chunks.append({
            'chunk_id': cid + '.en', 'canonical_chunk_id': cid, 'section_id': cid,
            'category': 'outdoor', 'locale': 'en', 'cross_locale': True,
            'title': title, 'body': body, 'word_count': len(body.split()),
            'scenario_keys': ['outdoor_lost'], 'card_ids': [], 'stages': stages,
            'source_id': SOURCE_ID, 'source_url': SOURCE_URL, 'source_checked_date': CHECKED,
            'sources': [{'source_id': SOURCE_ID, 'source_url': SOURCE_URL,
                         'title': 'Handbook for Boys (Boy Scouts of America, 1911)',
                         'publisher': 'Boy Scouts of America (1911)',
                         'source_checked_date': CHECKED, 'access_status': 'uploaded_text',
                         'reuse_status': 'public_domain'}],
            'content_sha256': hashlib.sha256(body.encode()).hexdigest(),
            'review_state': 'approved', 'publication_allowed': True,
            'clinical_review_required': False,
            'reviews': {'rights': True, 'editor': True, 'safety': True},
            'reviewer': REVIEWER, 'reviewed_at': CHECKED,
            'tier': 'public', 'tier_note': 'Tarihî kaynak (1911)',
            'urgent_display_rule': 'follow_existing_risk_gate',
            'scope': 'civilian_public_safety', 'section_kind': 'verbatim_public_domain_text',
            'index_allowed': True, 'retrieval_mode': 'lexical_index',
        })
        rec['chunks'].append({'chunk_id': cid + '.en', 'title': title, 'chars': len(body)})
    existing = json.loads(CHUNKS.read_text(encoding='utf-8'))
    existing = [c for c in existing if not c['chunk_id'].startswith('bsa1911.')]
    CHUNKS.write_text(json.dumps(existing + chunks, ensure_ascii=False, indent=2) + '\n',
                      encoding='utf-8')
    RECORD.write_text(json.dumps(rec, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print(f'{len(chunks)} chunks')


if __name__ == '__main__':
    main(sys.argv[1])
