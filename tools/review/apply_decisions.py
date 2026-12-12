"""Sahip kararlarını (docs/haven_v2/review/decisions.json) kartlara işler.
Onay ve düzelt: review_state=approved, reviews rights/editor/safety=true,
reviewer, reviewed_at; düzeltmeler precheck.json'daki önerilerden.
Reddet: review_state=rejected. docs ve assets kopyaları birlikte güncellenir.
Çalıştır: python3 -I tools/review/apply_decisions.py"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
dec = json.loads((ROOT / 'docs/haven_v2/review/decisions.json').read_text())
pre = {i['id']: i for i in json.loads((ROOT / 'docs/haven_v2/review/precheck.json').read_text())['items']}

# TR düzeltmelerinin İngilizce karşılıkları (sahip TR metni onayladı).
EN_FIX = {
    'food_hygiene_hands_01': {'do_not.en.0': 'Sanitizer does not work well on visibly dirty or greasy hands; wash with soap and safe water when possible.'},
    'water_safety_emergency_01': {'seek_help_if.en.0': 'Call for help immediately if someone in the water is unresponsive, missing or in serious danger.'},
}

def set_path(card, path, value):
    field, lang, *idx = path.split('.')
    if idx:
        card[field][lang][int(idx[0])] = value
    else:
        card[field][lang] = value

def apply(cards):
    n = {'approved': 0, 'rejected': 0, 'fixed': 0}
    for c in cards:
        d = dec['items'].get('card:' + c['card_id'])
        if not d:
            continue
        if d['d'] == 'reject':
            c['review_state'] = 'rejected'
            c.pop('reviews', None)
            n['rejected'] += 1
            continue
        if d['d'] == 'fix':
            fix = pre['card:' + c['card_id']].get('fix') or {}
            if not d.get('useFix', True) or not fix or d.get('note'):
                raise SystemExit(f"{c['card_id']}: elle düzeltme gerekiyor")
            for p, v in {**fix, **EN_FIX.get(c['card_id'], {})}.items():
                set_path(c, p, v)
            n['fixed'] += 1
        c['review_state'] = 'approved'
        c['reviews'] = {'rights': True, 'editor': True, 'safety': True}
        c['reviewer'] = dec['reviewer']
        c['reviewed_at'] = dec['decided_at']
        n['approved'] += 1
    return n

for rel in ('docs/haven_v2/cards.json', 'assets/haven/cards.json'):
    p = ROOT / rel
    cards = json.loads(p.read_text())
    print(rel, apply(cards))
    p.write_text(json.dumps(cards, ensure_ascii=False, indent=2) + '\n')
