"""Senaryoları calistir betiğiyle çalıştırıp beklenen sonuçlarla karşılaştırır.

  python testler/testleri_calistir.py                 senaryolar
  python testler/testleri_calistir.py --rastgele 300  ek olarak rastgele senaryolar

Beklenen her alan aynı olmalı, fazladan alan hata değildir.
"""
import json
import os
import random
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import referans

TESTLER = Path(__file__).resolve().parent
KOK = TESTLER.parent
BETIK = KOK / ("calistir.bat" if os.name == "nt" else "calistir.sh")


def oku(yol):
    return [json.loads(s) for s in Path(yol).read_text("utf-8").splitlines() if s.strip()]


def modul(baslangic, komutlar):
    s = subprocess.run([str(BETIK), str(baslangic), str(komutlar)], capture_output=True)
    if s.returncode:
        raise RuntimeError(s.stderr.decode("utf-8", "replace"))
    return [json.loads(x) for x in s.stdout.decode("utf-8").splitlines()]


def farklar(beklenen, cikan):
    """İlk uyuşmayan satırları döner."""
    fark = [] if len(beklenen) == len(cikan) else [f"satır sayısı {len(beklenen)} != {len(cikan)}"]
    for b, c in zip(beklenen, cikan):
        if any(alan not in c or c[alan] != deger for alan, deger in b.items()):
            fark.append(f"beklenen {json.dumps(b, ensure_ascii=False)}\n"
                        f"         çıkan    {json.dumps(c, ensure_ascii=False)}")
    return fark[:3]


def rastgele_senaryo(r):
    """Küçük sayılar seçilir ki çakışma, limit ve stok bitmesi sık olsun."""
    from string import ascii_letters, digits
    ekipmanlar = ["E" + str(i) for i in range(1, r.randint(2, 5))] + \
                 ["".join(r.choices(ascii_letters + digits, k=r.randint(1, 12)))]
    numaralar = r.sample(range(1, 50), 4)
    b = {
        "ayarlar": {"pil_esigi": r.choice([0, 20, 50]), "mobil_paket": r.randint(1, 3),
                    "ilk_bekleme_sn": r.randint(1, 6), "en_fazla_bekleme_sn": r.randint(3, 50)},
        "roller": {"A": {"en_fazla_ekipman": 1}, "B": {"en_fazla_ekipman": r.randint(0, 3)}},
        "kullanicilar": [{"id": f"u{i}", "ad": f"Şü {i}", "rol": r.choice("AB")} for i in range(4)],
        "ekipmanlar": [{"id": e, "ad": e} for e in dict.fromkeys(ekipmanlar)],
        "malzemeler": [{"id": f"M{i}", "ad": f"M{i}", "stok": r.randint(0, 4)} for i in range(2)],
        "cihazlar": [{"id": f"T{i}", "no": n, "ad": f"T{i}"} for i, n in enumerate(numaralar)],
    }
    zaman, komutlar = 0, []
    for _ in range(r.randint(20, 160)):
        c = r.choice([f"T{i}" for i in range(4)] * 8 + ["T9"])
        tip = r.choices(["islem", "senkron", "zaman", "cihaz_durumu", "kapat", "ac", "sorgu"],
                        [45, 22, 10, 8, 3, 5, 7])[0]
        k = {"komut": tip}
        if tip == "zaman":
            k["saniye"] = max(0, zaman + r.randint(-2, 12))
            zaman = max(zaman, k["saniye"])
        elif tip == "sorgu":
            k["yer"] = r.choice([c, "SUNUCU"])
        else:
            k["cihaz"] = c
        if tip == "cihaz_durumu":
            if r.random() < .8:
                k["ag"] = r.choice(["WIFI", "WIFI", "MOBIL", "YOK"])
            if r.random() < .4:
                k["pil"] = r.choice([0, 19, 20, 50, 100])
        if tip == "senkron" and r.random() < .25:
            k["yanit_kayip"] = True
        if tip == "islem":
            k["tur"] = r.choice(["ODUNC", "ODUNC", "IADE", "TUKET", "STOK_EKLE"])
            if k["tur"] in ("ODUNC", "IADE"):
                e = r.choice([x["id"] for x in b["ekipmanlar"]] * 6 + ["E99"])
                k["qr"] = f"EKP-{e}-{sum(map(ord, e)) % 100:02d}"
                if r.random() < .06:
                    k["qr"] = r.choice([k["qr"][:-1], k["qr"] + "0", k["qr"].lower(), "", "EKP--00",
                                        f"EKP-{e}-{(sum(map(ord, e)) + 1) % 100:02d}", k["qr"] + "\n"])
                if k["tur"] == "ODUNC":
                    k["kullanici"] = r.choice(["u0", "u1", "u2", "u3"] * 6 + ["u9"])
            else:
                k["malzeme"] = r.choice(["M0", "M1"] * 8 + ["M9"])
                k["adet"] = r.choice([1, 1, 2, 3] * 5 + [0, -3, 1.5, "2"])
            if r.random() < .05:
                k["kapanma"] = True
        komutlar.append(k)
    komutlar += [{"komut": "sorgu", "yer": y} for y in ("T0", "T1", "T2", "T3", "SUNUCU")]
    return b, komutlar


def rastgele_dene(tohum):
    b, komutlar = rastgele_senaryo(random.Random(tohum))
    with tempfile.TemporaryDirectory() as d:
        bd, kd = Path(d, "baslangic.json"), Path(d, "komutlar.jsonl")
        bd.write_text(json.dumps(b, ensure_ascii=False), "utf-8")
        kd.write_text("\n".join(json.dumps(k, ensure_ascii=False) for k in komutlar), "utf-8")
        beklenen = referans.calistir(b, komutlar)
        return tohum, beklenen, farklar(beklenen, modul(bd, kd))


def rastgele(adet, ilk_tohum=2026):
    kalan, kodlar = 0, {}
    with ThreadPoolExecutor(max(2, (os.cpu_count() or 4) // 2)) as havuz:
        for tohum, beklenen, fark in havuz.map(rastgele_dene, range(ilk_tohum, ilk_tohum + adet)):
            for s in beklenen:
                kod = s.get("kod", "TAMAM")
                kodlar[kod] = kodlar.get(kod, 0) + 1
            if fark:
                kalan += 1
                print(f"KALDI  rastgele tohum {tohum}\n         " + "\n         ".join(fark))
    print(f"Rastgele: {adet - kalan}/{adet} geçti")
    print("Karşılaşılan sonuçlar: " + ", ".join(f"{k} {n}" for k, n in sorted(kodlar.items())))
    return kalan


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    kalan = 0
    senaryolar = [KOK / "ornek"] + sorted(p for p in TESTLER.iterdir() if (p / "komutlar.jsonl").exists())
    for s in senaryolar:
        beklenen = oku(s / "sonuclar.jsonl")
        fark = farklar(beklenen, modul(s / "baslangic.json", s / "komutlar.jsonl"))
        kalan += bool(fark)
        print(f"{'KALDI' if fark else 'GEÇTİ'}  {s.name} ({len(beklenen)} komut)")
        for f in fark:
            print("         " + f)
    print(f"Senaryo: {len(senaryolar) - kalan}/{len(senaryolar)} geçti")
    if "--rastgele" in sys.argv:
        kalan += rastgele(int(sys.argv[sys.argv.index("--rastgele") + 1]))
    return 1 if kalan else 0


if __name__ == "__main__":
    sys.exit(main())
