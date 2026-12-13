"""ABD Ordusu ATP 3-50.21 Survival (Eylül 2018) -> İngilizce rehber bölümleri.

Sahip isteği (2026-12-13): CERT gibi, metne dokunmadan; tıbbi kısımlar
çıkarılsın; riskli kısımlar DİKKAT etiketiyle yalnız ayrıntılı rehberde.
Kapak: "Approved for public release; distribution is unlimited."
Kararlar Claude ön incelemesi, sahip yetkisiyle (Murattt).

Kullanım: python3 -I tools/review/import_atp_3_50_21.py <pdf'ten_metin.txt>

Metin değiştirilmez: sayfa başlık/altlıkları atılır, satırlar birleştirilir,
madde işareti "z" -> "- ". Şekil yazıları (resim yok) ve bozuk çıkan
tablolar alınmaz. Çıkarılanlar: docs/haven_v2/review/atp_3_50_21_2026-12-13.json
"""
import hashlib
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
CHUNKS = ROOT / 'assets/haven/rag_chunks.json'
RECORD = ROOT / 'docs/haven_v2/review/atp_3_50_21_2026-12-13.json'
SOURCE_ID = 'ATP35021'
SOURCE_URL = 'https://irp.fas.org/doddir/army/atp3-50-21.pdf'
CHECKED = '2026-12-13'
REVIEWER = 'Claude ön incelemesi, sahip yetkisiyle (Murattt)'
MAX_CHARS = 2600

# Ana başlık -> (bölüm adı, karar, senaryolar). Karar: keep | trained | drop.
# Bir ana başlık, sonraki ana başlığa kadar olan her şeyi (alt başlıklar
# dahil) kapsar.
WARN_NOTE = ('Hayatta kalma zihniyeti (stres, korku, moral). Psikolojik destek veya tedavi '
             'yerine geçmez; sağlık sorusu ve kendine zarar ayrı yola gider.')
WARN_PREFIX = 'UYARI, psikolojik destek yerine geçmez'

MAJORS = [
    ('PERSONNEL RECOVERY', 'Overview', 'drop', 'askerî personel kurtarma (SERE), hayatta kalma tıbbı özeti'),
    # 2026-12-13 sahip kararı: stres, korku, moral (hayatta kalma zihniyeti) uyarıyla alınır.
    # Klinik ruh sağlığı değil; intihar satırı çıkarılır (kendine zarar destek ekranına gider).
    ('PSYCHOLOGY OF SURVIVAL', 'Overview', 'warn', WARN_NOTE),
    ('SURVIVAL PATTERN', 'Overview', 'drop', 'askerî izolasyon planı (ISG/EPA); kısaltma şekli resim'),
    ('SURVIVAL MEDICINE VERSUS TRADITIONAL MEDICINE', 'Survival Medicine', 'drop', 'tıbbi: bölüm 2 tamamı'),
    ('HYDRATION CONSIDERATIONS', 'Water', 'keep', None),
    ('WATER SOURCES AND INDICATORS', 'Water', 'keep', None),
    ('WATER FROM PLANTS', 'Water', 'trained', 'bitki tanıma gerektirir'),
    ('BELOW-GROUND SOLAR STILL', 'Water', 'keep', None),
    ('PREPARING WATER', 'Water', 'keep', None),
    ('FOOD CONSIDERATIONS', 'Food', 'keep', None),
    ('BASIC COOKING AND PRESERVATION METHODS', 'Food', 'keep', None),
    ('PRESERVING FOOD', 'Food', 'keep', None),
    ('PLANTS', 'Food', 'drop', 'yenebilir bitki tanıma ve deneme: yanlış tanıma öldürücü'),
    ('MAMMALS', 'Food', 'trained', 'avlanma, tuzak: eğitim gerektirir'),
    ('KILLING DEVICES', 'Food', 'drop', 'doğaçlama silah (sopa, mızrak, sapan)'),
    ('BUTCHERING MAMMALS', 'Food', 'trained', 'hayvan kesme; kuş, böcek, sürüngen, balık, kabuklu: zehirlenme riski, eğitim gerektirir'),
    ('FIRE BASICS', 'Fire', 'keep', None),
    ('BUILDING A FIRE', 'Fire', 'keep', None),
    ('FIRE STARTING TECHNIQUES', 'Fire', 'keep', None),
    ('PRIMARY SHELTER', 'Shelter and Clothing', 'keep', None),
    ('SHELTER CONSIDERATIONS', 'Shelter and Clothing', 'keep', None),
    ('CONSTRUCTION METHODS', 'Shelter and Clothing', 'keep', None),
    ('DECISION TO STAY OR MOVE', 'Movement and Navigation', 'keep', None),
    ('WATER CROSSINGS', 'Movement and Navigation', 'trained', 'su geçişi, sal: boğulma riski, eğitim gerektirir'),
    ('DETERMINE CARDINAL DIRECTION', 'Movement and Navigation', 'keep', None),
    ('NAVIGATION METHODS', 'Movement and Navigation', 'keep', None),
    ('MEASURING DISTANCES', 'Movement and Navigation', 'keep', None),
    ('FIELD-EXPEDIENT GUIDELINES FOR DISTANCE FROM A', 'Movement and Navigation', 'keep', None),
    ('MAINTAINING EQUIPMENT', 'Survival Equipment', 'keep', None),
    ('FIELD-EXPEDIENT WEAPONS', 'Survival Equipment', 'drop', 'doğaçlama silahlar'),
    ('CORDAGE AND LASHING', 'Survival Equipment', 'keep', None),
    ('ROPE TERMINOLOGY', 'Knots and Rope', 'keep', None),
    ('BASIC KNOTS', 'Knots and Rope', 'keep', None),
    ('KNOTS FOR JOINING ROPE', 'Knots and Rope', 'keep', None),
    ('KNOTS FOR MAKING LOOPS', 'Knots and Rope', 'keep', None),
    ('HITCHES', 'Knots and Rope', 'keep', None),
    ('LASHINGS', 'Knots and Rope', 'keep', None),
    ('ROPE CONSTRUCTION', 'Knots and Rope', 'keep', None),
]

# Tutulan bölümlerden çıkarılan aralıklar (başlangıç, bitiş dahil, neden).
CUTS = [
    ('PSYCHOLOGY OF SURVIVAL', 'z Thoughts about death or suicide.', 'z Thoughts about death or suicide.',
     'intihar: model bağlamına girmez, kendine zarar destek ekranına gider'),
    ('BUTCHERING MAMMALS', 'Poison\n4-163. Poison may also be used', 'Throw the husks into the water.',
     'balık zehirleme bitkileri: zehirli madde, çoğu yerde yasak'),
    ('PREPARING WATER', 'DRINKING WATER HAZARDS', 'Each wound can become infected.',
     'tıbbi: sudan bulaşan hastalıkların belirtileri'),
    ('PREPARING WATER', 'Types of Chemical Purification',
     'check the available level of sodium hypochlorite.',
     'kimyasal arıtma dozları (iyot, çamaşır suyu damlası): eski karar, doz bilgisi onaysız'),
]

CHAPTER_SCEN = {
    'Overview': ['outdoor_lost', 'outdoor_help'],
    'Water': ['outdoor_supplies'],
    'Food': ['outdoor_supplies'],
    'Fire': ['outdoor_shelter'],
    'Shelter and Clothing': ['outdoor_shelter'],
    'Movement and Navigation': ['outdoor_lost'],
    'Survival Equipment': ['outdoor_supplies'],
    'Knots and Rope': ['outdoor_supplies', 'outdoor_shelter'],
}
TRAINED_NOTE = 'Eğitim gerektirir; yalnız ayrıntılı rehberde.'


def clean(raw):
    lines = [l.rstrip() for l in raw.replace('\r', '').split('\n')]
    # İçindekiler ve önsöz: 1. bölümün ilk sayfasından önce at.
    start = next(i for i, l in enumerate(lines)
                 if l.strip() == 'Chapter 1' and i > 200)
    end = next(i for i, l in enumerate(lines) if l.strip() == 'Glossary')
    lines = lines[start:end]
    out = []
    skip_next_title = False
    for i, l in enumerate(lines):
        s = l.strip()
        if 'ATP 3-50.21' in s:
            # Önceki satır sayfa başlığıysa ("Water", "Chapter 3") at.
            if out and out[-1].strip() and len(out) >= 2 and not out[-2].strip() \
                    and len(out[-1].strip()) < 40:
                out.pop()
            continue
        if s == 'This page intentionally left blank.':
            continue
        out.append(l)
    return out


HEAD = re.compile(r"^[A-Z][A-Z ,/()&'-]{3,}$")
PARA = re.compile(r'^[0-9A]-\d+\. ')


def groups(lines):
    names = [m[0] for m in MAJORS]
    cur, buf, res = None, [], []
    for l in lines:
        s = l.strip()
        if s in names:
            if cur:
                res.append((cur, buf))
            cur, buf = s, []
            continue
        # Yeni bölüm başı ("Chapter 5" / "Fire" / giriş): önceki ana başlığa
        # eklenmesin; bölüm girişleri özet olduğundan alınmaz.
        if re.match(r'^(Chapter \d|Appendix A)$', s):
            if cur:
                res.append((cur, buf))
            cur, buf = None, []
            continue
        if cur:
            buf.append(l)
    if cur:
        res.append((cur, buf))
    return res


def strip_figs_tables(lines, rec, major):
    out, i = [], 0
    while i < len(lines):
        s = lines[i].strip()
        if re.match(r'^Figure [0-9A]-\d+[.\- ]', s):
            rec.append({'major': major, 'reason': 'şekil yazısı (resim yok)', 'removed': s})
            i += 1
            continue
        if re.match(r'^Table [0-9A]-\d+\.', s):
            j = i + 1
            while j < len(lines) and not PARA.match(lines[j].strip()) \
                    and not HEAD.match(lines[j].strip()):
                j += 1
            rec.append({'major': major, 'reason': 'tablo (PDF metninde bozuk)',
                        'removed': ' '.join(' '.join(lines[i:j]).split())[:400]})
            i = j
            continue
        out.append(lines[i])
        i += 1
    return out


def reflow(lines):
    """Paragraf, madde ve başlıkları korur; satır sonlarını birleştirir."""
    blocks = []
    for l in lines:
        s = l.strip()
        if not s:
            continue
        new = (PARA.match(s) or s.startswith('z ') or HEAD.match(s)
               or s in ('WARNING', 'CAUTION') or re.match(r'^[A-Z][a-z].{0,60}$', s)
               and not s.endswith(('.', ',')) and blocks and blocks[-1].endswith(('.', ':')))
        if s.startswith('z '):
            s = '- ' + s[2:]
        if new or not blocks:
            blocks.append(s)
        else:
            blocks[-1] += ' ' + s
    return [re.sub(r'\s+', ' ', b) for b in blocks]


def pieces(blocks):
    parts, cur = [], []
    for b in blocks:
        size = sum(len(x) + 1 for x in cur)
        if cur and size + len(b) > MAX_CHARS and \
                (not b.startswith('- ') or size > MAX_CHARS * 1.4):
            parts.append(cur)
            cur = []
        cur.append(b)
    if cur:
        parts.append(cur)
    return parts


def slug(s):
    return re.sub(r'[^a-z0-9]+', '_', s.lower()).strip('_')


def main(path):
    raw = Path(path).read_text(encoding='utf-8', errors='replace')
    lines = clean(raw)
    info = {m[0]: m for m in MAJORS}
    rec = {'source_id': SOURCE_ID, 'source_url': SOURCE_URL, 'reviewer': REVIEWER,
           'checked': CHECKED, 'dropped': [], 'cuts': [], 'figures_tables': [],
           'trained': [], 'chunks': []}
    found = set()
    chunks = []
    for major, body in groups(lines):
        found.add(major)
        _, chapter, decision, why = info[major]
        if decision == 'drop':
            rec['dropped'].append({'major': major, 'chapter': chapter, 'reason': why,
                                   'chars': sum(len(x) for x in body)})
            continue
        text = '\n'.join(body)
        for (m, start, end, reason) in CUTS:
            if m != major:
                continue
            si = text.find(start)
            ei = text.find(end, si)
            if si < 0 or ei < 0:
                sys.exit(f'cut not found: {m} {start!r}')
            ei += len(end)
            rec['cuts'].append({'major': m, 'reason': reason,
                                'removed': ' '.join(text[si:ei].split())})
            text = text[:si] + text[ei:]
        body = strip_figs_tables(text.split('\n'), rec['figures_tables'], major)
        blocks = reflow(body)
        title_head = major.title().replace('From A', 'From a Landmark')
        parts = pieces(blocks)
        for n, part in enumerate(parts, 1):
            body_txt = '\n'.join(part)
            title = f'Army Survival {chapter}: {title_head}'
            if len(parts) > 1:
                title += f' ({n}/{len(parts)})'
            trained = decision == 'trained'
            if trained:
                title = f'DİKKAT, eğitimli kişiler için: {title}'
            elif decision == 'warn':
                title = f'{WARN_PREFIX}: {title}'
            cid = f'atp.{slug(chapter)}.{slug(major)}' + (f'.{n}' if len(parts) > 1 else '')
            chunks.append({
                'chunk_id': cid + '.en', 'canonical_chunk_id': cid, 'section_id': cid,
                'category': 'outdoor', 'locale': 'en', 'cross_locale': True,
                'title': title, 'body': body_txt, 'word_count': len(body_txt.split()),
                'scenario_keys': CHAPTER_SCEN[chapter], 'card_ids': [],
                'stages': ['prep', 'now', 'after'] if decision == 'warn' else [],
                'source_id': SOURCE_ID, 'source_url': SOURCE_URL,
                'source_checked_date': CHECKED,
                'sources': [{'source_id': SOURCE_ID, 'source_url': SOURCE_URL,
                             'title': 'ATP 3-50.21 Survival (US Army, September 2018)',
                             'publisher': 'US Army', 'source_checked_date': CHECKED,
                             'access_status': 'uploaded_text', 'reuse_status': 'federal_candidate'}],
                'content_sha256': hashlib.sha256(body_txt.encode()).hexdigest(),
                'review_state': 'approved', 'publication_allowed': True,
                'clinical_review_required': False,
                'reviews': {'rights': True, 'editor': True, 'safety': True},
                'reviewer': REVIEWER, 'reviewed_at': CHECKED,
                'tier': 'trained' if trained else 'public',
                'tier_note': (why or TRAINED_NOTE) if trained else (why if decision == 'warn' else ''),
                'urgent_display_rule': 'detail_only' if trained else 'follow_existing_risk_gate',
                'scope': 'civilian_public_safety', 'section_kind': 'verbatim_federal_text',
                'index_allowed': True, 'retrieval_mode': 'lexical_index',
            })
            if decision == 'warn':
                rec.setdefault('warned', []).append({'chunk_id': cid + '.en', 'note': why})
            if trained:
                rec['trained'].append({'chunk_id': cid + '.en', 'note': why})
            rec['chunks'].append({'chunk_id': cid + '.en', 'title': title,
                                  'chars': len(body_txt)})
    missing = [m[0] for m in MAJORS if m[0] not in found]
    if missing:
        sys.exit(f'majors not found: {missing}')
    existing = json.loads(CHUNKS.read_text(encoding='utf-8'))
    existing = [c for c in existing if not c['chunk_id'].startswith('atp.')]
    ids = [c['chunk_id'] for c in chunks]
    assert len(ids) == len(set(ids)), 'duplicate ids'
    CHUNKS.write_text(json.dumps(existing + chunks, ensure_ascii=False, indent=2) + '\n',
                      encoding='utf-8')
    RECORD.write_text(json.dumps(rec, ensure_ascii=False, indent=1) + '\n', encoding='utf-8')
    print(f'{len(chunks)} chunks, dropped {len(rec["dropped"])} majors, '
          f'{len(rec["cuts"])} cuts, {len(rec["figures_tables"])} figures/tables')


if __name__ == '__main__':
    main(sys.argv[1])
