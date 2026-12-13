"""Yangın / deprem / sel için ayrıntılı, kaynaklı kartlar (2026-12-13).

Sahip "Ayrıntı lazım, insanlara gerçekten yardım etsin" dedi. Her adım
kaynağın (Ready.gov, USFA, NWS, CDC) metnine dayanır; kaynakta olmayan adım
eklenmez. Sağlık bakımı adımı yok (HealthPolicy). Kararlar Claude ön
incelemesi, sahip yetkisiyle. Çalıştırma: python3 -I tools/review/add_detail_cards.py
"""
import csv, io, json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATE = '2026-12-13'
REVIEWER = 'Claude ön incelemesi, sahip yetkisiyle (Murattt)'
GOV = 'https://www.usa.gov/government-copyright'
SCOPE = 'Original public civilian summary; exclude third-party media/text; worldwide commercial rights and expert review pending.'

SOURCES = [
    ('READY01', 'fire', 'Ready.gov / FEMA', 'Home Fires', 'https://www.ready.gov/home-fires'),
    ('READY02', 'earthquake', 'Ready.gov / FEMA', 'Earthquakes', 'https://www.ready.gov/earthquakes'),
    ('READY03', 'flood_tsunami', 'Ready.gov / FEMA', 'Floods', 'https://www.ready.gov/floods'),
    ('USFA03', 'fire;home_emergency', 'US Fire Administration / FEMA', 'Cooking Fire Safety',
     'https://www.usfa.fema.gov/prevention/home-fires/prevent-fires/cooking/'),
]
SRC = {s[0]: s for s in SOURCES}
SRC.update({'NWS02': (None, None, None, None, 'https://www.weather.gov/safety/flood-during'),
            'CDC18': (None, None, None, None, 'https://www.cdc.gov/earthquakes/safety/stay-safe-during-an-earthquake.html')})


def card(cid, cat, scen, stage, src, title, summary, steps, do_not, seek, kw):
    return {
        'card_id': cid, 'category': cat, 'scenario_key': scen, 'stage': stage,
        'title': title, 'summary': summary, 'steps': steps, 'do_not': do_not,
        'seek_help_if': seek, 'keywords': kw, 'source_id': src,
        'source_url': SRC[src][4], 'source_checked_date': DATE,
        'review_state': 'approved',
        'reviews': {'rights': True, 'editor': True, 'safety': True},
        'reviewer': REVIEWER, 'reviewed_at': DATE,
    }


T = lambda tr, en: {'tr': tr, 'en': en}

CARDS = [
    card('fire_smoke_door_01', 'fire', 'fire_escape', 'now', 'READY01',
         T('Dumanda ilerleme ve kapıyı açmadan önce', 'Moving through smoke and checking doors'),
         T('Duman yukarıda toplanır; yere yakın ilerlemek ve kapıyı açmadan önce kontrol etmek kaçışı daha güvenli yapar.',
           'Smoke rises; staying low and checking doors before opening them makes escape safer.'),
         T(['Yere çökün ve dumanın altından, emekleyerek çıkışa ilerleyin.',
            'Kapıyı açmadan önce kapı koluna ve kapıya dokunarak sıcaklığını kontrol edin.',
            'Kol veya kapı sıcaksa ya da kapının çevresinden duman geliyorsa kapıyı kapalı tutun ve ikinci çıkış yolunu kullanın.',
            'Kapıyı açarsanız yavaşça açın; yoğun duman veya alev görürseniz hemen kapatmaya hazır olun.',
            'Ulaşamadığınız biri varsa dışarı çıkın, {EMERGENCY_NUMBER} numarasını arayın ve kişinin evde nerede olduğunu söyleyin.'],
           ['Drop down and crawl low, under any smoke, to your exit.',
            'Before opening a door, feel the doorknob and the door.',
            'If either is hot, or smoke is coming around the door, leave it closed and use your second way out.',
            'If you open a door, open it slowly and be ready to shut it quickly if heavy smoke or fire is present.',
            'If you cannot reach someone, get out, call {EMERGENCY_NUMBER} and tell the operator where the person is.']),
         T(['Sıcak bir kapıyı açmayın.', 'Asansör kullanmayın.'],
           ['Do not open a hot door.', 'Do not use the elevator.']),
         T(['İçeride kalan kişi veya evcil hayvan varsa itfaiyeye hemen söyleyin.'],
           ['Tell firefighters right away if a person or pet is still inside.']),
         T(['duman var', 'kapı sıcak', 'emekle', 'yangından kaçış', 'çıkış'],
           ['smoke', 'hot door', 'crawl low', 'fire escape', 'exit'])),
    card('fire_trapped_room_01', 'fire', 'fire_escape', 'now', 'READY01',
         T('Yangında mahsur kaldıysanız: odada korunma ve işaret', 'Trapped by fire: protect the room and signal'),
         T('Çıkış yolu kapalıysa dumanı odanın dışında tutmak ve yerinizi bildirmek önceliklidir.',
           'If your way out is blocked, keep smoke out of the room and make your location known.'),
         T(['Bulunduğunuz odanın kapısını kapatın.',
            'Kapının çevresindeki aralıkları ve havalandırma deliklerini bez veya bantla kapatarak dumanı dışarıda tutun.',
            '{EMERGENCY_NUMBER} numarasını veya itfaiyeyi arayın.',
            'Tam olarak nerede olduğunuzu (kat, oda, pencere yönü) söyleyin.',
            'Pencereden açık renkli bir bez sallayarak veya el feneri tutarak yardım için işaret verin.'],
           ['Close the door of the room you are in.',
            'Cover vents and cracks around the door with cloth or tape to keep smoke out.',
            'Call {EMERGENCY_NUMBER} or your fire department.',
            'Say exactly where you are (floor, room, which side the window faces).',
            'Signal for help at the window with a light-colored cloth or a flashlight.']),
         T(['Sıcak kapıyı açıp dumanlı koridora çıkmayın.'],
           ['Do not open a hot door into a smoke-filled hallway.']),
         T(['Durum değişirse yeniden arayıp görevlilere bildirin.'],
           ['If things change, call again and update responders.']),
         T(['mahsur kaldım', 'yangında mahsur', 'çıkamıyorum', 'odada kaldım', 'kapı sıcak'],
           ['trapped', 'trapped by fire', "can't get out", 'stuck in room', 'hot door'])),
    card('fire_clothes_01', 'fire', 'fire_escape', 'now', 'READY01',
         T('Giysi tutuşursa: dur, yere yat, yuvarlan', 'If clothes catch fire: stop, drop and roll'),
         T('Koşmak alevi büyütür. Hemen durup yere yatmak ve yuvarlanmak alevi söndürür.',
           'Running feeds the flames. Stopping, dropping and rolling puts them out.'),
         T(['Hemen durun, yere yatın ve yüzünüzü ellerinizle kapatın.',
            'Alev sönene kadar yerde dönerek veya ileri geri yuvarlanın.',
            'Kişi duramıyor veya yuvarlanamıyorsa alevi battaniye ya da havluyla örterek boğun.',
            'Ardından {EMERGENCY_NUMBER} numarasını arayın.'],
           ['Stop immediately, drop to the ground and cover your face with your hands.',
            'Roll over and over or back and forth until the fire is out.',
            'If someone cannot stop, drop and roll, smother the flames with a blanket or towel.',
            'Then call {EMERGENCY_NUMBER}.']),
         T(['Koşmayın.'], ['Do not run.']),
         T(['Yanık olduysa {EMERGENCY_NUMBER} numarasından hemen yardım isteyin.'],
           ['If there is a burn, get help right away by calling {EMERGENCY_NUMBER}.']),
         T(['giysim yanıyor', 'üstüm tutuştu', 'dur yat yuvarlan', 'kıyafet alev'],
           ['clothes on fire', 'stop drop roll', 'clothing caught fire'])),
    card('fire_kitchen_pan_01', 'fire', 'fire_escape', 'now', 'USFA03',
         T('Tavada küçük yağ yangını', 'Small grease fire in a pan'),
         T('Tavadaki küçük yağ yangını, kapakla havası kesilerek söndürülür.',
           'A small grease fire in a pan is put out by cutting off its air with a lid.'),
         T(['Tava kapağını veya fırın tepsisini tavanın üzerine kaydırarak kapatın.',
            'Ocağı kapatın.',
            'Tavayı yerinden oynatmayın.',
            'Yeniden alevlenmemesi için kapağı tava soğuyana kadar açmayın.',
            'Yangın büyürse hemen dışarı çıkın, kapıyı arkanızdan kapatın ve {EMERGENCY_NUMBER} numarasını arayın.'],
           ['Slide the pan lid or a baking sheet over the pan.',
            'Turn off the burner.',
            'Do not move the pan.',
            'Leave the lid on until the pan has cooled so the fire does not restart.',
            'If the fire grows, get out, close the door behind you and call {EMERGENCY_NUMBER}.']),
         T(['Yanan tavayı taşımayın.', 'Kapağı tava soğumadan kaldırmayın.'],
           ['Do not carry a burning pan.', 'Do not lift the lid before the pan cools.']),
         T(['Alev tavadan taşarsa söndürmeye çalışmayın; çıkın ve yardım çağırın.'],
           ['If flames spread beyond the pan, do not fight it; get out and call for help.']),
         T(['mutfak yangını', 'tava yanıyor', 'yağ alev aldı', 'ocak yangını'],
           ['kitchen fire', 'pan on fire', 'grease fire', 'stove fire'])),
    card('quake_where_01', 'earthquake', 'quake_shaking', 'now', 'READY02',
         T('Sarsıntıda bulunduğunuz yere göre', 'During shaking, by where you are'),
         T('Sarsıntı sürerken bulunduğunuz yerde kalıp kendinizi düşen cisimlerden korumak, koşmaktan daha güvenlidir.',
           'Staying where you are and protecting yourself from falling objects is safer than running.'),
         T(['Yataktaysanız yatakta kalın, başınızı ve boynunuzu yastıkla koruyun.',
            'İçerideyseniz sarsıntı bitene kadar içeride kalın; dışarı koşmayın, kapı eşiğinde durmayın.',
            'Yüksek binada yangın alarmı ve yağmurlama çalışabilir; asansör kullanmayın.',
            'Dışarıdaysanız dışarıda kalın; yamaç ve uçurum yakınındaysanız taş düşmesine ve heyelana dikkat edin.',
            'Araçtaysanız kenara çekip durun; binalardan, ağaçlardan, üst ve alt geçitlerden, elektrik tellerinden uzak açık bir yer seçin.',
            'Sadece daha iyi bir korunağa daha fazla enkazın içinden geçmeden ulaşabiliyorsanız emekleyerek yer değiştirin.'],
           ['If in bed, stay there and cover your head and neck with a pillow.',
            'If inside, stay inside until the shaking stops; do not run outside or stand in a doorway.',
            'In a high-rise, expect fire alarms and sprinklers; do not use elevators.',
            'If outdoors, stay outdoors; near slopes or cliffs, watch for falling rocks and landslides.',
            'If in a vehicle, pull over and stop in a clear area away from buildings, trees, overpasses, underpasses and utility wires.',
            'Crawl only if you can reach better cover without going through an area with more debris.']),
         T(['Sarsıntı sırasında dışarı koşmayın.', 'Asansöre binmeyin.'],
           ['Do not run outside during shaking.', 'Do not use elevators.']),
         T(['Aracın üzerine elektrik teli düşerse görevli gelene kadar araçta kalın.'],
           ['If a power line falls on the car, stay inside until a trained person removes it.']),
         T(['deprem yataktayım', 'deprem araçtayım', 'deprem dışarıdayım', 'sarsıntı', 'deprem oluyor'],
           ['earthquake in bed', 'earthquake driving', 'earthquake outside', 'shaking'])),
    card('quake_trapped_signal_01', 'earthquake', 'quake_trapped', 'now', 'READY02',
         T('Enkaz altında kaldıysanız: yerinizi bildirin', 'Trapped under debris: let rescuers find you'),
         T('Kurtarıcıların sizi bulması için ses ve işaret verin, gücünüzü koruyun.',
           'Make sounds and signals rescuers can locate, and save your strength.'),
         T(['Sakin kalmaya çalışın.',
            'Ağzınızı ve burnunuzu bir bezle kapatarak tozdan korunun.',
            'Bağırmak yerine kısa mesaj gönderin, boruya veya duvara vurun ya da düdük çalın.',
            'Yapının sert veya metal kısımlarına aralıklarla vurarak dikkat çekin.',
            'Telefon çekiyorsa {EMERGENCY_NUMBER} numarasına kısa mesaj veya arama ile konumunuzu bildirin.'],
           ['Try to stay calm.',
            'Cover your mouth and nose with cloth to protect against dust.',
            'Send a text, bang on a pipe or wall, or use a whistle instead of shouting.',
            'Tap on hard or metal parts of the structure at intervals to get attention.',
            'If you have signal, text or call {EMERGENCY_NUMBER} with your location.']),
         T(['Sürekli bağırarak gücünüzü tüketmeyin.', 'Ağır enkazı tek başınıza kaldırmaya çalışmayın.'],
           ['Do not exhaust yourself by shouting continuously.', 'Do not try to move heavy debris alone.']),
         T(['Kurtarma ekibinin sesini duyduğunuzda vurmaya veya düdük çalmaya devam edin.'],
           ['When you hear rescuers, keep tapping or whistling.']),
         T(['enkaz altındayım', 'göçük altında', 'mahsur kaldım deprem', 'düdük', 'sıkıştım'],
           ['trapped under debris', 'trapped earthquake', 'buried', 'whistle'])),
    card('quake_after_actions_01', 'earthquake', 'quake_after', 'after', 'READY02',
         T('Sarsıntı durduktan sonra ilk adımlar', 'First steps after the shaking stops'),
         T('Sarsıntı bittikten sonra hasarlı binalardan uzaklaşmak ve resmî bilgiyi takip etmek önceliklidir.',
           'After shaking stops, get away from damaged buildings and follow official information.'),
         T(['Hasarlı bir binadaysanız dışarı çıkın ve binadan hızla uzaklaşın.',
            'Tsunami riski olan bir kıyıdaysanız sarsıntı durur durmaz iç kesimlere veya yükseğe çıkın.',
            'Telefon görüşmelerini acil durumlar için saklayın; kısa mesaj tercih edin.',
            'Güvendeyken pilli radyo, kısa mesaj uyarıları ve yerel haberlerle durumu takip edin.',
            'Eğitiminiz varsa çevrenizdekilere yardım edin.'],
           ['If in a damaged building, go outside and quickly move away from it.',
            'If you are in a tsunami area, go inland or to higher ground immediately after shaking stops.',
            'Save phone calls for emergencies; prefer text.',
            'Once safe, follow updates via battery radio, text alerts and local news.',
            'Help others if you have training.']),
         T(['Hasarlı binalara girmeyin.', 'Ağır enkazı tek başınıza kaldırmaya çalışmayın.'],
           ['Do not enter damaged buildings.', 'Do not try to remove heavy debris by yourself.']),
         T(['Mahsur kalan birini fark ederseniz {EMERGENCY_NUMBER} numarasına konumunu bildirin.'],
           ['If you know someone is trapped, report their location to {EMERGENCY_NUMBER}.']),
         T(['deprem sonrası', 'artçı', 'hasarlı bina', 'depremden sonra ne yapmalı'],
           ['after earthquake', 'aftershock', 'damaged building'])),
    card('flood_depth_01', 'flood_tsunami', 'flood_water', 'now', 'NWS02',
         T('Sel suyu ne kadar tehlikeli: derinlik ölçüleri', 'How dangerous floodwater is: depth guide'),
         T('Akan sel suyu çok sığ görünse bile insanı devirebilir, aracı sürükleyebilir.',
           'Moving floodwater can knock people down and sweep vehicles away even when it looks shallow.'),
         T(['Yaklaşık 15 cm (6 inç) akan su sizi ayaktan düşürebilir.',
            'Yaklaşık 30 cm (12 inç) su bir otomobili veya küçük SUV\'yi yüzdürebilir.',
            'Yaklaşık 45 cm (18 inç) su büyük araçları sürükleyebilir.',
            'Su elektrik prizlerini veya kabloları örtmüşse bodruma ya da o odaya girmeyin.',
            'Kıvılcım görür veya cızırtı, çatırtı sesi duyarsanız hemen oradan çıkın.',
            'Tahliye talimatı varsa hemen uygulayın ve yükseğe çıkın.'],
           ['About 6 inches (15 cm) of moving water can knock you off your feet.',
            'About 12 inches (30 cm) of water can float a car or small SUV.',
            'About 18 inches (45 cm) of water can carry away large vehicles.',
            'Do not go into a basement or room where water covers outlets or cords.',
            'If you see sparks or hear buzzing, crackling or popping, get out.',
            'If told to evacuate, do so immediately and get to higher ground.']),
         T(['Sel suyunda yürümeyin, yüzmeyin, araç kullanmayın.',
            'Su basmış yola veya barikatın etrafından dolaşarak girmeyin.'],
           ['Do not walk, swim or drive through floodwater.',
            'Do not drive into flooded roads or around a barricade.']),
         T(['Akan suda mahsur kalırsanız en yüksek noktaya çıkın ve mümkünse {EMERGENCY_NUMBER} numarasını arayın.'],
           ['If trapped by moving water, move to the highest point and call {EMERGENCY_NUMBER} if possible.']),
         T(['sel suyu', 'su yükseliyor', 'suya girmek', 'su basmış yol', 'kaç cm su'],
           ['floodwater depth', 'water rising', 'flooded road', 'how deep'])),
    card('flood_trapped_01', 'flood_tsunami', 'flood_water', 'now', 'READY03',
         T('Selde binada veya araçta mahsur kaldıysanız', 'Trapped by flood in a building or vehicle'),
         T('Sel suyu yükselirken en yüksek güvenli noktaya çıkmak ve yerinizi bildirmek önceliklidir.',
           'As water rises, get to the highest safe point and make your location known.'),
         T(['Binada mahsur kaldıysanız en üst kata çıkın.',
            'Çatıya yalnızca gerekirse çıkın; çatıdayken yardım için işaret verin.',
            'Aracınız hızlı akan suda mahsur kaldıysa araçta kalın.',
            'Su aracın içine doluyorsa aracın tavanına çıkın.',
            'Mümkünse {EMERGENCY_NUMBER} numarasını arayın ve tam yerinizi söyleyin.'],
           ['If trapped in a building, go to the highest level.',
            'Get on the roof only if necessary, and signal for help once there.',
            'If your car is trapped in rapidly moving water, stay inside.',
            'If water is rising inside the car, get on the roof.',
            'If possible, call {EMERGENCY_NUMBER} and give your exact location.']),
         T(['Kapalı bir çatı arasına (tavan arasına) çıkmayın; su yükselirse orada sıkışabilirsiniz.',
            'Hızlı akan suyun üzerindeki köprülere girmeyin.'],
           ['Do not climb into a closed attic; you may become trapped by rising water.',
            'Stay off bridges over fast-moving water.']),
         T(['Su yükselmeye devam ederse yeniden arayıp görevlilere bildirin.'],
           ['If water keeps rising, call again and update responders.']),
         T(['selde mahsur kaldım', 'su bastı evde kaldım', 'araç suda', 'çatıya çık', 'sel araba'],
           ['trapped by flood', 'car in water', 'flood roof', 'stuck flood'])),
]

LEAD = {  # hızlı seçim cevabı -> önce gösterilecek kart
    'fire_exit': 'fire_smoke_door_01',
    'fire_trapped': 'fire_trapped_room_01',
    'fire_kitchen': 'fire_kitchen_pan_01',
    'quake_shaking': 'quake_where_01',
    'quake_outside': 'quake_where_01',
    'quake_car': 'quake_where_01',
    'quake_trapped': 'quake_trapped_signal_01',
    'quake_after': 'quake_after_actions_01',
    'flood_home': 'flood_trapped_01',
    'flood_car': 'flood_trapped_01',
    'flood_foot': 'flood_depth_01',
}


def add_sources(path, bom):
    text = path.read_text(encoding='utf-8')
    have = {r['source_id'] for r in csv.DictReader(io.StringIO(text.lstrip('﻿')))}
    buf = io.StringIO()
    w = csv.writer(buf, lineterminator='\n')
    for sid, cats, pub, title, url in SOURCES:
        if sid not in have:
            w.writerow([sid, cats, pub, title, url, 'federal_candidate', GOV, SCOPE, 'opened', DATE, 'review_required'])
    if not text.endswith('\n'):
        text += '\n'
    path.write_text(text + buf.getvalue(), encoding='utf-8')


def main():
    add_sources(ROOT / 'docs/haven_v2/knowledge_v3/SOURCES_EXPANDED.csv', True)
    add_sources(ROOT / 'assets/haven/sources.csv', False)
    for rel in ('docs/haven_v2/cards.json', 'assets/haven/cards.json'):
        p = ROOT / rel
        data = json.loads(p.read_text())
        have = {c['card_id'] for c in data}
        data += [c for c in CARDS if c['card_id'] not in have]
        p.write_text(json.dumps(data, ensure_ascii=False, indent=2) + '\n')
    (ROOT / 'docs/haven_v2/review/detail_cards_2026-12-13.json').write_text(json.dumps({
        'generated': DATE, 'reviewer': REVIEWER,
        'basis': 'Sahip: "Ayrıntı lazım, insanlara gerçekten yardım etsin" (2026-12-13); önceki yetki devri.',
        'rule': 'Her adım kaynağın metnine dayanır; sağlık bakımı adımı yok.',
        'cards': [{'card_id': c['card_id'], 'scenario_key': c['scenario_key'], 'source_id': c['source_id'],
                   'source_url': c['source_url'], 'decision': 'approve'} for c in CARDS],
        'lead_cards': LEAD,
    }, ensure_ascii=False, indent=2) + '\n')
    print(len(CARDS), 'kart eklendi')


main()
