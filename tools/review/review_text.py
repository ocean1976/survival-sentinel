"""Ortak metin kontrolleri: uygulamaya hitap eden cümleleri bulup çıkarır."""
import re

META_TR = re.compile(r'(uygulama|kullanıcı|asistan|haven|dil model|soru ağacı)', re.I)
PRESCRIPT_TR = re.compile(r'(mal[ıi]d[ıi]r|mel[ıi]d[ıi]r|mamal[ıi]|memel[ıi]|mal[ıi]\b|mel[ıi]\b|tahmin etmeyin|sorun\.|yapmaz|vermez|üretmez|önermez|sunulmaz|teşhis etmez|çıkarmaz|ilan etmez|iddia edemez|iddiasında bulunmaz)')
META_EN = re.compile(r'\b(app|application|assistant|haven|user|language model|question tree)\b', re.I)
PRESCRIPT_EN = re.compile(r'\b(should|must|does not|do not guess|will not|cannot claim|never)\b', re.I)

def split_sent(text):
    out = []
    for para in text.split('\n\n'):
        out.append(re.split(r'(?<=[.!?])\s+', para.strip()))
    return out

EXTRA_TR = ['kullanıcıdan varmış gibi', 'etiketleri, kullanıcıyı', 'Kullanıcının bir olay hakkında',
            'Haven bu eksikliği', 'Kullanıcının sözcük seçimi', 'Uygulamanın bir konuyu tanıması',
            'Bir kullanıcının koku']

EXTRA_EN = ['labels route users', 'A word used by the person asking', 'Do not infer a user',
            'Haven explicitly describes', 'A word used by the user', "The assistant's task",
            'Responses should distinguish', 'the uncertainty must be shown', "A person's report of an odour",
            'record that the measurement is missing rather than pretending']

def strip_meta(text, meta, pres, extra=()):
    removed, paras = [], []
    for sents in split_sent(text):
        keep = []
        for s in sents:
            if (meta.search(s) and pres.search(s)) or any(e in s for e in extra):
                removed.append(s)
            else:
                keep.append(s)
        if keep:
            paras.append(' '.join(keep))
    return '\n\n'.join(paras), removed

