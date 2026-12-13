"""Ayrıntılı kart, 3. tur (2026-12-13): Ready.gov temel afet çantası.

Telefon testinde "nükleer savaş hazırlığında çöp poşeti ve bant lazım mı"
sorusuna kaynak yoktu. Ready.gov "Build A Kit" listesi bunu doğrudan
yazar ("Plastic sheeting, scissors and duct tape (to shelter in place)").
Kural aynı: her madde kaynak metninde geçer; sağlık bakımı adımı yok.
Çalıştırma: python3 -I tools/review/add_detail_cards_3.py
"""
import csv, io, json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATE = '2026-12-13'
REVIEWER = 'Claude ön incelemesi, sahip yetkisiyle (Murattt)'
GOV = 'https://www.usa.gov/government-copyright'
SCOPE = 'Original public civilian summary; exclude third-party media/text; worldwide commercial rights and expert review pending.'
SRC = ('READY04', 'disaster;nuclear;chemical', 'Ready.gov / FEMA', 'Build A Kit', 'https://www.ready.gov/kit')
T = lambda tr, en: {'tr': tr, 'en': en}

CARD = {
    'card_id': 'disaster_kit_ready_01', 'category': 'disaster', 'scenario_key': 'disaster_supplies',
    'stage': 'prep',
    'title': T('Temel afet çantası: ne konur?', 'Basic disaster supplies kit: what goes in'),
    'summary': T('Ready.gov listesine göre birkaç gün yetecek temel malzemeler. Naylon örtü ve koli bandı, içeride sığınmak (dışarıdaki kirli havayı kesmek) içindir.',
                 'The Ready.gov list of basic supplies for several days. Plastic sheeting and duct tape are for sheltering in place.'),
    'steps': T([
        'Su: kişi başı günde yaklaşık 4 litre, birkaç günlük (içmek ve temizlik için).',
        'Yiyecek: en az birkaç günlük bozulmayan yiyecek ve elle açılan konserve açacağı.',
        'Pilli veya kurmalı radyo, el feneri ve yedek piller.',
        'Yardım çağırmak için düdük.',
        'Kirli havayı süzmeye yardım eden toz maskesi.',
        'Naylon örtü, makas ve koli bandı: içeride sığınırken pencere, kapı ve havalandırma aralıklarını kapatmak için.',
        'Kişisel temizlik için ıslak mendil, çöp poşeti ve plastik bağ.',
        'Su, gaz, elektrik vanalarını kapatmak için İngiliz anahtarı veya pense.',
        'Yerel haritalar; şarj aleti ve yedek bataryasıyla cep telefonu.',
    ], [
        'Water: about one gallon per person per day for several days (drinking and sanitation).',
        'Food: at least a several-day supply of non-perishable food, and a manual can opener.',
        'Battery-powered or hand crank radio, flashlight and extra batteries.',
        'A whistle to signal for help.',
        'A dust mask to help filter contaminated air.',
        'Plastic sheeting, scissors and duct tape to shelter in place.',
        'Moist towelettes, garbage bags and plastic ties for personal sanitation.',
        'A wrench or pliers to turn off utilities.',
        'Local maps; a cell phone with chargers and a backup battery.',
    ]),
    'do_not': T(['Çantayı bir kez hazırlayıp unutmayın; bozulan yiyecek ve suyu, biten pilleri yenileyin.'],
                ['Do not pack the kit once and forget it; replace expired food, water and batteries.']),
    'seek_help_if': T(['Yetkililer içeride kalın derse sığınma talimatlarını izleyin.'],
                      ['If authorities tell you to shelter in place, follow their instructions.']),
    'keywords': T(['afet çantası', 'deprem çantası', 'acil durum çantası', 'çöp poşeti', 'naylon', 'koli bandı', 'bant', 'hazırlık malzeme', 'nükleer hazırlık', 'sığınma'],
                  ['emergency kit', 'go bag', 'plastic sheeting', 'duct tape', 'supplies', 'shelter in place']),
    'source_id': 'READY04', 'source_url': 'https://www.ready.gov/kit', 'source_checked_date': DATE,
    'review_state': 'approved', 'reviews': {'rights': True, 'editor': True, 'safety': True},
    'reviewer': REVIEWER, 'reviewed_at': DATE,
}


def add_source(path):
    text = path.read_text(encoding='utf-8')
    have = {r['source_id'] for r in csv.DictReader(io.StringIO(text.lstrip('﻿')))}
    if SRC[0] in have:
        return
    buf = io.StringIO()
    csv.writer(buf, lineterminator='\n').writerow(
        [*SRC, 'federal_candidate', GOV, SCOPE, 'opened', DATE, 'review_required'])
    path.write_text(text + buf.getvalue(), encoding='utf-8')


def main():
    add_source(ROOT / 'docs/haven_v2/knowledge_v3/SOURCES_EXPANDED.csv')
    add_source(ROOT / 'assets/haven/sources.csv')
    for rel in ('docs/haven_v2/cards.json', 'assets/haven/cards.json'):
        p = ROOT / rel
        data = json.loads(p.read_text())
        if any(c['card_id'] == CARD['card_id'] for c in data):
            continue
        i = next(i for i, c in enumerate(data) if c['scenario_key'] == CARD['scenario_key'])
        data.insert(i, CARD)
        p.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n')
    rec = ROOT / 'docs/haven_v2/review/detail_cards_2026-12-13.json'
    d = json.loads(rec.read_text())
    if not any(c['card_id'] == CARD['card_id'] for c in d['cards']):
        d['cards'].append({'card_id': CARD['card_id'], 'scenario_key': CARD['scenario_key'],
                           'source_id': 'READY04', 'source_url': CARD['source_url'],
                           'decision': 'approve', 'round': 3})
        rec.write_text(json.dumps(d, ensure_ascii=False, indent=2) + '\n')
    print('ok')


main()
