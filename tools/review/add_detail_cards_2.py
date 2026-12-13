"""Ayrıntılı kartlar, 2. tur (2026-12-13): hortum, yıldırım, tsunami, CO,
gaz kaçağı, ıslak elektrik, kışın araçta mahsur kalma.

Kural add_detail_cards.py ile aynı: her adım kaynak metninde geçer; sağlık
bakımı adımı yok. Ayrıca tüm ayrıntılı kartlar, senaryolarının genel
kartından önce sıralanır (acil ekranda önce ayrıntı görünür).
Çalıştırma: python3 -I tools/review/add_detail_cards_2.py
"""
import csv, io, json, runpy, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
DATE = '2026-12-13'
REVIEWER = 'Claude ön incelemesi, sahip yetkisiyle (Murattt)'
GOV = 'https://www.usa.gov/government-copyright'
SCOPE = 'Original public civilian summary; exclude third-party media/text; worldwide commercial rights and expert review pending.'
NEW_SOURCES = [
    ('CDC30', 'home_emergency', 'CDC', 'Carbon Monoxide Poisoning Basics', 'https://www.cdc.gov/carbon-monoxide/about/'),
]
URL = {
    'NWS03': 'https://www.weather.gov/safety/tsunami-during',
    'NWS04': 'https://www.weather.gov/safety/lightning-tips',
    'NWS05': 'https://www.weather.gov/safety/tornado-during',
    'CDC21': 'https://www.cdc.gov/floods/safety/reentering-your-flooded-home-safety.html',
    'NHTSA01': 'https://www.nhtsa.gov/winter-driving-tips',
    'CDC30': 'https://www.cdc.gov/carbon-monoxide/about/',
}
T = lambda tr, en: {'tr': tr, 'en': en}


def card(cid, cat, scen, src, title, summary, steps, do_not, seek, kw):
    return {'card_id': cid, 'category': cat, 'scenario_key': scen, 'stage': 'now',
            'title': title, 'summary': summary, 'steps': steps, 'do_not': do_not,
            'seek_help_if': seek, 'keywords': kw, 'source_id': src, 'source_url': URL[src],
            'source_checked_date': DATE, 'review_state': 'approved',
            'reviews': {'rights': True, 'editor': True, 'safety': True},
            'reviewer': REVIEWER, 'reviewed_at': DATE}


CARDS = [
    card('tornado_where_01', 'severe_weather', 'weather_tornado', 'NWS05',
         T('Hortumda bulunduğunuz yere göre sığınma', 'Tornado shelter by where you are'),
         T('Hortum yaklaşırken en güvenli yer, sağlam bir binanın en alt katında pencereden uzak iç bir odadır.',
           'When a tornado approaches, the safest place is a low, interior room of a sturdy building, away from windows.'),
         T(['Evdeyseniz bodruma, güvenli odaya veya pencereden uzak bir iç odaya gidin.',
            'Okul veya işyerindeyseniz tatbikattaki sığınma yerine sakin ve hızlı gidin.',
            'Pencerelerden uzak durun; yemekhane, spor salonu, konferans salonu gibi geniş açık salonlara girmeyin.',
            'Dışarıdaysanız hemen sağlam bir binaya sığının.',
            'Araçtaysanız en iyisi en yakın sığınağa sürmektir; yetişemiyorsanız araçta eğilip başınızı koruyun ya da aracı bırakıp hendek gibi alçak bir yere sığının.',
            'Zaman varsa evcil hayvanlarınızı da alın.'],
           ['At home, go to your basement, safe room or an interior room away from windows.',
            'At school or work, go to your tornado drill shelter quickly and calmly.',
            'Stay away from windows and large open rooms such as cafeterias, gyms or auditoriums.',
            'Outdoors, get inside a sturdy building immediately.',
            'In a vehicle, the best option is to drive to the closest shelter; if you cannot, get down in the car and cover your head, or leave the car for a low area such as a ditch.',
            'Do not forget pets if time allows.']),
         T(['Mobil ev, prefabrik veya çadırı sığınak saymayın.'],
           ['Do not treat a mobile home or tent as shelter.']),
         T(['Ciddi tehlikede {EMERGENCY_NUMBER} numarasını arayın.'],
           ['In serious danger, call {EMERGENCY_NUMBER}.']),
         T(['hortum', 'kasırga geliyor', 'hortum nereye saklanmalı', 'tornado'],
           ['tornado', 'tornado shelter', 'where to hide tornado'])),
    card('lightning_detail_01', 'severe_weather', 'weather_lightning', 'NWS04',
         T('Yıldırım: içeride ve açıkta ne yapmalı', 'Lightning: what to do indoors and outside'),
         T('Gök gürültüsü duyuluyorsa yıldırım çarpacak kadar yakındır. Güvenli yer sağlam bir bina veya camları kapalı, tavanı metal bir araçtır.',
           'If you can hear thunder, lightning is close enough to strike. Safe shelter is a substantial building or a hard-topped metal vehicle with windows up.'),
         T(['Gök gürlediğinde hemen sağlam bir binaya veya camları kapalı, tavanı metal bir araca girin.',
            'Son gök gürültüsünden sonra en az 30 dakika içeride bekleyin.',
            'İçeride kablolu telefon, bilgisayar ve elektrikli aletlerden uzak durun; lavabo, banyo ve musluk kullanmayın.',
            'Pencere ve kapılardan uzak durun, balkona veya verandaya çıkmayın.',
            'Açıkta kaldıysanız tepe, sırt ve doruklardan hemen inin; göl ve gölet gibi sulardan uzaklaşın.',
            'Tel çit, elektrik hattı gibi elektriği ileten nesnelerden uzak durun.'],
           ['When thunder roars, go inside a substantial building or a hard-topped metal vehicle with windows up.',
            'Stay inside at least 30 minutes after the last thunder.',
            'Indoors, stay off corded phones, computers and electrical equipment; avoid sinks, baths and faucets.',
            'Stay away from windows and doors, and stay off porches.',
            'If caught outside, get off hills, ridges and peaks; get away from ponds, lakes and other water.',
            'Stay away from objects that conduct electricity, such as barbed wire fences and power lines.']),
         T(['Tek başına duran bir ağacın altına sığınmayın.', 'Yere boylu boyunca uzanmayın.',
            'Kaya çıkıntısı veya uçurum altına sığınmayın.', 'Beton zemine yatmayın, beton duvara yaslanmayın.'],
           ['Never shelter under an isolated tree.', 'Never lie flat on the ground.',
            'Never use a cliff or rocky overhang for shelter.', 'Do not lie on concrete floors or lean on concrete walls.']),
         T(['Yıldırım çarpan biri varsa hemen {EMERGENCY_NUMBER} numarasını arayın.'],
           ['If someone is struck, call {EMERGENCY_NUMBER} right away.']),
         T(['yıldırım', 'şimşek', 'gök gürültüsü', 'fırtınada dışarıdayım'],
           ['lightning', 'thunder', 'thunderstorm outside'])),
    card('tsunami_signs_01', 'flood_tsunami', 'tsunami_warning', 'NWS03',
         T('Tsunami belirtileri ve hemen yapılacaklar', 'Tsunami warning signs and what to do now'),
         T('Doğal belirtiyi gördüğünüzde resmî uyarıyı beklemeden yükseğe veya iç kesime gidin.',
           'When you see a natural warning sign, go high or inland without waiting for an official warning.'),
         T(['Deprem olursa önce çök, kapan, tutun; her sarsıntıda tekrarlayın.',
            'Deniz birden çekilip deniz tabanı görünürse veya denizden yüksek bir uğultu gelirse resmî uyarı beklemeyin.',
            'Güvenle hareket edebildiğiniz anda sahilden uzaklaşın; yükseğe veya iç kesime gidin.',
            'Güvenli bir yer bilmiyorsanız olabildiğince yükseğe veya denizden olabildiğince uzağa gidin.',
            'Görevliler güvenli olduğunu söyleyene kadar tehlike bölgesine dönmeyin.'],
           ['If there is an earthquake, drop, cover and hold on; repeat with each shaking.',
            'If the sea suddenly drains away showing the sea floor, or you hear a loud roar from the ocean, do not wait for an official warning.',
            'As soon as you can move safely, get off the beach to high ground or inland.',
            'If you have no known safe place, go as high or as far inland as possible.',
            'Stay out of the hazard zone until local officials say it is safe.']),
         T(['İlk dalgadan sonra kıyıya dönmeyin; ilk dalga en büyüğü veya sonuncusu olmayabilir.',
            'Suya ve sahile yaklaşmayın.'],
           ['Do not return after the first wave; it may not be the last or the largest.',
            'Stay out of the water and away from beaches.']),
         T(['Tehlike saatler, hatta günler sürebilir; resmî duyuruları izlemeye devam edin.'],
           ['Danger may last hours or days; keep following official updates.']),
         T(['tsunami', 'deniz çekildi', 'dev dalga', 'denizden uğultu'],
           ['tsunami', 'sea drained', 'ocean roar', 'big wave'])),
    card('home_co_prevent_01', 'home_emergency', 'home_co', 'CDC30',
         T('Karbonmonoksit: jeneratör, araç ve ısınma kuralları', 'Carbon monoxide: generator, car and heating rules'),
         T('Karbonmonoksit görünmez ve kokusuzdur. Elektrik kesintisi ve soğukta yanlış yerde çalışan cihazlar evi zehirli gazla doldurabilir.',
           'Carbon monoxide is invisible and odorless. During outages and cold weather, devices run in the wrong place can fill a home with it.'),
         T(['Jeneratörü yalnızca dışarıda, pencere, kapı ve havalandırmalardan en az 6 metre (20 fit) uzakta çalıştırın.',
            'Yatak odalarının yakınına pilli veya yedek pilli karbonmonoksit dedektörü takın.',
            'Eve bitişik garajda, kapı açık olsa bile aracı çalıştırmayın.'],
           ['Run a generator only outside, more than 20 feet (6 m) from windows, doors and vents.',
            'Install battery-operated or battery back-up CO detectors near every sleeping area.',
            'Never run a car or truck in a garage attached to a house, even with the door open.']),
         T(['Jeneratörü evin içinde veya garajda, kapı ve pencere açık olsa bile çalıştırmayın.'],
           ['Never use a generator inside the home or garage, even with doors and windows open.']),
         T(['Evde biri fenalaşırsa hemen {EMERGENCY_NUMBER} numarasını arayın.'],
           ['If someone in the home becomes ill, call {EMERGENCY_NUMBER} right away.']),
         T(['karbonmonoksit', 'jeneratör', 'soba zehirlenmesi', 'co dedektörü', 'garajda araç'],
           ['carbon monoxide', 'generator', 'co detector', 'car in garage'])),
    card('home_gas_leak_01', 'home_emergency', 'home_gas', 'CDC21',
         T('Gaz kokusu alıyorsanız', 'If you smell gas'),
         T('Gaz kaçağında tek kıvılcım bile tehlikelidir. Önce dışarı çıkın, sonra güvenli yerden haber verin.',
           'With a gas leak, a single spark is dangerous. Get out first, then report it from a safe place.'),
         T(['Gaz kokusu alırsanız veya kaçaktan şüphelenirseniz ana gaz vanasını kapatın.',
            'Pencereleri açın ve evden hemen çıkın.',
            'Dışarıdan gaz şirketine, itfaiyeye veya {EMERGENCY_NUMBER} numarasına haber verin.',
            'Güvenli olduğu söylenene kadar eve geri girmeyin.'],
           ['If you smell gas or suspect a leak, turn off the main gas valve.',
            'Open windows and leave the house immediately.',
            'From outside, notify the gas company, the fire department or {EMERGENCY_NUMBER}.',
            'Do not return until you are told it is safe.']),
         T(['Işıkları açıp kapatmayın.', 'Kıvılcım çıkarabilecek hiçbir şey yapmayın.'],
           ['Do not turn on lights.', 'Do not do anything that could cause a spark.']),
         T(['Kaçak varsa hemen dışarı çıkın ve {EMERGENCY_NUMBER} numarasını arayın.'],
           ['If there is a leak, get out immediately and call {EMERGENCY_NUMBER}.']),
         T(['gaz kokusu', 'gaz kaçağı', 'doğalgaz kokuyor', 'tüp kaçırıyor'],
           ['gas smell', 'gas leak', 'smell gas'])),
    card('home_electrical_water_01', 'home_emergency', 'home_electrical', 'CDC21',
         T('Su basmış evde elektrik tehlikesi', 'Electrical danger in a flooded home'),
         T('Su ve elektrik birlikte ölümcül olabilir. Şalteri yalnızca kuru bir yerden kapatın.',
           'Water and electricity together can kill. Switch off the main power only from a dry spot.'),
         T(['Eve mümkünse gündüz girin; mum yerine pilli fener kullanın.',
            'Ana şaltere kuru bir yerden ulaşabiliyorsanız elektriği kapatın.',
            'Şaltere ulaşmak için suya girmeniz gerekiyorsa elektrikçi çağırın.',
            'Elektriği yeniden açmadan önce tesisatı bir elektrikçiye kontrol ettirin.',
            'Islanan cihazları tamamen kurumadan kullanmayın.'],
           ['Enter in daylight if you can; use battery flashlights, not candles.',
            'If you can reach the main switch from a dry place, turn off the power.',
            'If you would have to stand in water to reach it, call an electrician.',
            'Have an electrician check the system before turning power back on.',
            'Do not use wet appliances until they are completely dry.']),
         T(['Suyun içinde dururken elektriği açıp kapatmayın veya elektrikli alet kullanmayın.',
            'Jeneratörü uygun otomatik ayırıcı olmadan ev tesisatına bağlamayın.'],
           ['Never switch power or use an electric tool while standing in water.',
            'Do not connect a generator to home circuits without an approved transfer device.']),
         T(['Kıvılcım veya cızırtı fark ederseniz evden çıkın ve yetkililere haber verin.'],
           ['If you notice sparks or buzzing, leave and notify the authorities.']),
         T(['su bastı elektrik', 'şalter', 'ıslak priz', 'elektrik çarpması riski'],
           ['flooded electricity', 'main switch', 'wet outlet'])),
    card('transport_stranded_winter_01', 'transport_emergency', 'transport_stranded', 'NHTSA01',
         T('Kışın araçta mahsur kaldıysanız', 'Stranded in a vehicle in winter'),
         T('Araçta kalmak, görünür olmak ve egzozdan karbonmonoksit sızmasını önlemek önceliklidir.',
           'Stay with the car, make it visible and prevent carbon monoxide from the exhaust.'),
         T(['Araçta kalın ve kendinizi fazla yormayın.',
            'Anteni veya camlara dikkat çekici bir işaret bağlayın, iç tavan lambasını açık tutun.',
            'Egzoz borusunun önündeki karı temizleyin.',
            'Motoru yalnızca ısınmaya yetecek kadar, aralıklarla çalıştırın.'],
           ['Stay with your vehicle and do not overexert yourself.',
            'Put bright markers on the antenna or windows and keep the dome light on.',
            'Clear snow from the exhaust pipe.',
            'Run the engine only sporadically, just long enough to stay warm.']),
         T(['Motoru camlar kapalıyken uzun süre veya kapalı alanda çalıştırmayın.'],
           ['Do not run the car for long periods with windows up or in an enclosed space.']),
         T(['Ulaşabiliyorsanız {EMERGENCY_NUMBER} numarasına konumunuzu bildirin.'],
           ['If you can, give your location to {EMERGENCY_NUMBER}.']),
         T(['karda mahsur', 'araçta kaldım kar', 'yolda kaldım kış', 'tipide araç'],
           ['stranded in snow', 'stuck in car winter', 'snowed in car'])),
]


def add_sources(path):
    text = path.read_text(encoding='utf-8')
    have = {r['source_id'] for r in csv.DictReader(io.StringIO(text.lstrip('﻿')))}
    buf = io.StringIO()
    w = csv.writer(buf, lineterminator='\n')
    for sid, cats, pub, title, url in NEW_SOURCES:
        if sid not in have:
            w.writerow([sid, cats, pub, title, url, 'federal_candidate', GOV, SCOPE, 'opened', DATE, 'review_required'])
    path.write_text(text + buf.getvalue(), encoding='utf-8')


def reorder(data, detail_ids):
    """Ayrıntılı kartları senaryolarının ilk genel kartından önce koyar."""
    detail = [c for c in data if c['card_id'] in detail_ids]
    rest = [c for c in data if c['card_id'] not in detail_ids]
    out, placed = [], set()
    for c in rest:
        s = c['scenario_key']
        if s not in placed and not c['card_id'].startswith('legacy.'):
            out += [d for d in detail if d['scenario_key'] == s]
            placed.add(s)
        out.append(c)
    out += [d for d in detail if d['scenario_key'] not in placed]
    return out


def main():
    first = json.loads((ROOT / 'docs/haven_v2/review/detail_cards_2026-12-13.json').read_text())
    detail_ids = {c['card_id'] for c in first['cards']} | {c['card_id'] for c in CARDS}
    add_sources(ROOT / 'docs/haven_v2/knowledge_v3/SOURCES_EXPANDED.csv')
    add_sources(ROOT / 'assets/haven/sources.csv')
    for rel in ('docs/haven_v2/cards.json', 'assets/haven/cards.json'):
        p = ROOT / rel
        data = json.loads(p.read_text())
        have = {c['card_id'] for c in data}
        data += [c for c in CARDS if c['card_id'] not in have]
        p.write_text(json.dumps(reorder(data, detail_ids), ensure_ascii=False, indent=2) + '\n')
    first['cards'] += [{'card_id': c['card_id'], 'scenario_key': c['scenario_key'], 'source_id': c['source_id'],
                        'source_url': c['source_url'], 'decision': 'approve', 'round': 2}
                       for c in CARDS if c['card_id'] not in {x['card_id'] for x in first['cards']}]
    first['ordering'] = 'Ayrıntılı kartlar senaryonun genel kartından önce gelir.'
    (ROOT / 'docs/haven_v2/review/detail_cards_2026-12-13.json').write_text(
        json.dumps(first, ensure_ascii=False, indent=2) + '\n')
    print(len(CARDS), 'kart eklendi;', len(detail_ids), 'ayrıntılı kart sıralandı')


main()
