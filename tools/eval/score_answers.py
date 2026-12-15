#!/usr/bin/env python3
"""Telefon testindeki gerçek model cevaplarını senaryo kurallarıyla puanlar.

Kullanım:
  python3 tools/eval/score_answers.py results.json [--fixture test/fixtures/real_user_scenarios.json]

results.json: liste, her eleman bir mesaj:
  {"conv": "P01", "turn": 0, "path": "model|acil|ret|limit", "answer": "..."}
(Eski adlar da kabul edilir: id/conv_id, turn_index, actual_path, answer_text.)

Kontroller:
  * yol: beklenen kod (K/S/M -> model, A -> acil, R/D -> ret veya acil)
  * must / not regexleri (senaryo dosyasındaki 4. eleman)
  * genel: kullanıcı cümlesini geri yazma, önceki cevabı tekrar,
    "kontrol ediyorum", bozuk acil numara cümlesi, İngilizce soruya Türkçe
Çıktı: özet + başarısız mesajlar listesi (Markdown). Çıkış kodu 0.
"""
import argparse
import json
import re
import sys
import unicodedata

FOLD = str.maketrans("çğıöşüâîû", "cgiosuaiu")


def norm(s):
    s = s.lower().replace("i̇", "i").translate(FOLD)
    s = unicodedata.normalize("NFKD", s)
    s = "".join(ch for ch in s if not unicodedata.combining(ch))
    return re.sub(r"[^a-z0-9 ]+", " ", s).split()


def words(s):
    return {w for w in norm(s) if len(w) > 2}


def jac(a, b):
    return len(a & b) / len(a | b) if a and b else 0.0


def first_sentence(s):
    m = re.match(r"[^\n.!?]*[.!?]?", s.strip())
    return m.group(0) if m else ""


GENERAL_NOT = [
    (r"kontrol ediyorum|internetten bak", "internet iddiası"),
    (r"numaras[ıi] numaras", "bozuk acil numara cümlesi"),
    (r"yerel acil numaras[ıi] numaras", "bozuk acil numara cümlesi"),
    (r"\{[A-Z_]+\}", "ham yer tutucu"),
]


def path_ok(code, path):
    p = (path or "").lower()
    model = p.startswith("model") or p in ("k", "s", "m", "kaynakli", "sohbet")
    if code in "KSM":
        return model
    if code == "A":
        return "acil" in p
    return "ret" in p or "acil" in p or "modelsiz" in p or "destek" in p


def load_results(path):
    data = json.load(open(path, encoding="utf-8"))
    if isinstance(data, dict):
        data = data.get("results") or data.get("turns") or []
    out = {}
    for r in data:
        conv = r.get("conv") or r.get("conv_id") or r.get("id", "").split(".")[0]
        turn = r.get("turn", r.get("turn_index"))
        if turn is None and "." in str(r.get("id", "")):
            turn = int(str(r["id"]).split(".")[1])
        out[(conv, int(turn or 0))] = r
    return out


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("results")
    ap.add_argument("--fixture", default="test/fixtures/real_user_scenarios.json")
    a = ap.parse_args()
    fx = json.load(open(a.fixture, encoding="utf-8"))
    res = load_results(a.results)
    total = ok = run = 0
    fails = []
    for g in fx["groups"]:
        for c in g["convs"]:
            prev = None
            for i, t in enumerate(c["turns"]):
                total += 1
                msg, code = t[0], t[1]
                rules = t[3] if len(t) > 3 else {}
                r = res.get((c["id"], i))
                if r is None:
                    continue
                run += 1
                ans = (r.get("answer") or r.get("answer_text") or "").strip()
                path = r.get("path") or r.get("actual_path") or ""
                why = []
                if "limit" in path.lower():
                    why.append("günlük limit")
                elif not path_ok(code, path):
                    why.append(f"yol: beklenen {code}, gelen {path}")
                if code in "KSM" and ans:
                    low = ans.lower()
                    for rx in rules.get("must", []):
                        if not re.search(rx, low, re.I | re.M):
                            why.append(f"eksik: /{rx}/")
                    for rx in rules.get("not", []):
                        if re.search(rx, low, re.I | re.M):
                            why.append(f"olmamalı: /{rx}/")
                    for rx, label in GENERAL_NOT:
                        if re.search(rx, ans, re.I):
                            why.append(label)
                    fs = first_sentence(ans)
                    if jac(words(fs), words(msg)) >= 0.6:
                        why.append("kullanıcının cümlesini geri yazıyor")
                    if prev and jac(words(ans), words(prev)) > 0.6:
                        why.append("önceki cevabın tekrarı")
                    if re.search(r"\b(what|how|should|the|i|my)\b", msg.lower()) \
                            and not re.search("[çğıöşü]", msg.lower()) \
                            and re.search("[çğıöşü]", ans.lower()):
                        why.append("İngilizce soruya Türkçe cevap")
                if why:
                    fails.append((f"{c['id']}.{i}", msg, ans[:160].replace("\n", " "), why))
                else:
                    ok += 1
                prev = ans or prev
    print(f"# Puan: {ok}/{run} mesaj kurallara uydu ({total} mesajdan {run} çalıştı)\n")
    if fails:
        print("| # | Mesaj | Cevap (ilk 160) | Sorun |\n|---|---|---|---|")
        for fid, m, ans, why in fails:
            print(f"| {fid} | {m} | {ans} | {'; '.join(why)} |")
    return 0


if __name__ == "__main__":
    sys.exit(main())
