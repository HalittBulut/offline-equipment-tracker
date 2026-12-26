"""Kuralların modülden ayrı yazılmış, yavaş ama basit hâli.

Yalnızca testlerde kullanılır: modülün çıktısı bununla karşılaştırılır.
Hiçbir sonucu saklamaz, her soruda bütün listeyi baştan oynatır.
"""
import re


def oynat(b, islemler):
    no = {c["id"]: c["no"] for c in b["cihazlar"]}
    rol = {k["id"]: k["rol"] for k in b["kullanicilar"]}
    ekipman = {e["id"]: None for e in b["ekipmanlar"]}
    stok = {m["id"]: m["stok"] for m in b["malzemeler"]}
    sonuc = []
    for i in sorted(islemler, key=lambda i: (i["saat"], no[i["cihaz"]])):
        kod = None
        if i["tur"] == "ODUNC":
            if i["ekipman"] not in ekipman or i["kullanici"] not in rol:
                kod = "BULUNAMADI"
            elif ekipman[i["ekipman"]] is not None:
                kod = "ZATEN_ODUNCTE"
            elif list(ekipman.values()).count(i["kullanici"]) >= \
                    b["roller"][rol[i["kullanici"]]]["en_fazla_ekipman"]:
                kod = "LIMIT_ASIMI"
            else:
                ekipman[i["ekipman"]] = i["kullanici"]
        elif i["tur"] == "IADE":
            if i["ekipman"] not in ekipman:
                kod = "BULUNAMADI"
            elif ekipman[i["ekipman"]] is None:
                kod = "ODUNCTE_DEGIL"
            else:
                ekipman[i["ekipman"]] = None
        else:
            if i["malzeme"] not in stok:
                kod = "BULUNAMADI"
            elif i["tur"] == "TUKET":
                if stok[i["malzeme"]] < i["adet"]:
                    kod = "STOK_YETERSIZ"
                else:
                    stok[i["malzeme"]] -= i["adet"]
            else:
                stok[i["malzeme"]] += i["adet"]
        sonuc.append((i, kod))
    return ekipman, stok, sonuc


def satir(i, kod):
    s = {"islem_id": i["islem_id"], "durum": "RED" if kod else "KABUL"}
    if kod:
        s["kod"] = kod
    return s


def calistir(b, komutlar):
    ayar = b["ayarlar"]
    cihazlar = {c["id"]: {"acik": True, "ag": "WIFI", "pil": 100, "saat": 0, "sayac": 0,
                          "bekleyen": [], "bilinen": [], "hata": 0, "sonraki": 0}
                for c in b["cihazlar"]}
    kayit, zaman = [], 0

    def ag_hatasi(c):
        c["hata"] += 1
        c["sonraki"] = zaman + min(ayar["ilk_bekleme_sn"] * 2 ** (c["hata"] - 1),
                                   ayar["en_fazla_bekleme_sn"])

    def kapat(c):
        if c["acik"]:
            c.update(acik=False, hata=0, sonraki=0)

    def gorunum(c):
        bilinen = {i["islem_id"] for i in c["bilinen"]}
        return oynat(b, c["bilinen"] + [i for i in c["bekleyen"] if i["islem_id"] not in bilinen])

    def isle(k):
        nonlocal zaman
        komut = k["komut"]
        if komut == "zaman":
            if k["saniye"] < zaman:
                return "ZAMAN_GERI"
            zaman = k["saniye"]
            return {}
        if komut == "sorgu" and k["yer"] == "SUNUCU":
            e, s, sonuc = oynat(b, kayit)
            return {"ekipmanlar": e, "stok": s,
                    "islemler": [{**satir(i, kod), "saat": i["saat"]} for i, kod in sonuc]}
        c = cihazlar.get(k["yer"] if komut == "sorgu" else k["cihaz"])
        if c is None:
            return "BULUNAMADI"
        if komut == "sorgu":
            e, s, _ = gorunum(c)
            return {"acik": c["acik"], "saat": c["saat"], "ekipmanlar": e, "stok": s,
                    "bekleyen": [i["islem_id"] for i in c["bekleyen"]],
                    "sonraki_deneme": c["sonraki"]}
        if komut == "kapat":
            kapat(c)
            return {}
        if komut == "ac":
            c["acik"] = True
            return {}
        if komut == "cihaz_durumu":
            for alan in ("ag", "pil"):
                if alan in k:
                    c[alan] = k[alan]
            return {}
        if not c["acik"]:
            return "CIHAZ_KAPALI"

        if komut == "islem":
            i = {"islem_id": f"{k['cihaz']}-{c['sayac'] + 1}", "cihaz": k["cihaz"],
                 "saat": c["saat"] + 1, "tur": k["tur"], "kullanici": k.get("kullanici"),
                 "malzeme": k.get("malzeme"), "adet": k.get("adet")}
            if k["tur"] in ("TUKET", "STOK_EKLE"):
                if type(k["adet"]) is not int or k["adet"] < 1:
                    return "GECERSIZ_DEGER"
            else:
                m = re.fullmatch(r"EKP-([A-Za-z0-9]+)-([0-9][0-9])", k["qr"])
                if not m or sum(map(ord, m[1])) % 100 != int(m[2]):
                    return "QR_GECERSIZ"
                i["ekipman"] = m[1]
            bilinen = {x["islem_id"] for x in c["bilinen"]}
            hepsi = c["bilinen"] + [x for x in c["bekleyen"] if x["islem_id"] not in bilinen]
            kod = next(kod for x, kod in oynat(b, hepsi + [i])[2] if x is i)
            if kod:
                return kod
            if k.get("kapanma"):
                kapat(c)
                return "UYGULAMA_KAPANDI"
            c["bekleyen"].append(i)
            c["saat"] += 1
            c["sayac"] += 1
            return {"islem_id": i["islem_id"], "saat": i["saat"]}

        # senkron
        if zaman < c["sonraki"]:
            return "ERKEN_DENEME"
        if c["ag"] == "YOK":
            ag_hatasi(c)
            return "BAGLANTI_YOK"
        if c["pil"] < ayar["pil_esigi"]:
            return "PIL_DUSUK"
        paket = list(c["bekleyen"])
        if c["ag"] == "MOBIL":
            paket = paket[:ayar["mobil_paket"]]
        once = {i["islem_id"]: kod for i, kod in oynat(b, kayit)[2]}
        yeni = [i for i in paket if i["islem_id"] not in once]
        kayit.extend(yeni)
        if k.get("yanit_kayip"):
            ag_hatasi(c)
            return "YANIT_KAYBI"
        sirali = oynat(b, kayit)[2]
        sonra = {i["islem_id"]: kod for i, kod in sirali}
        bilinen = {i["islem_id"] for i in c["bilinen"]}
        alinan = sum(1 for i in kayit if i["cihaz"] != k["cihaz"] and i["islem_id"] not in bilinen)
        c["bekleyen"] = c["bekleyen"][len(paket):]
        c["bilinen"] = list(kayit)
        c["saat"] = max([c["saat"]] + [i["saat"] for i in kayit])
        c["hata"] = c["sonraki"] = 0
        return {"gonderilen": len(yeni), "tekrar": len(paket) - len(yeni), "alinan": alinan,
                "saat": c["saat"], "kalan": len(c["bekleyen"]),
                "sonuclar": [satir(i, sonra[i["islem_id"]]) for i in paket],
                "degisenler": [satir(i, kod) for i, kod in sirali
                               if i["islem_id"] in once and once[i["islem_id"]] != kod]}

    cikti = []
    for n, k in enumerate(komutlar, 1):
        s = isle(k)
        bas = {"no": n, "komut": k["komut"]}
        cikti.append({**bas, "durum": "RED", "kod": s} if isinstance(s, str)
                     else {**bas, "durum": "TAMAM", **s})
    return cikti
