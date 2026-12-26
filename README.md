# Çevrimdışı Ekipman Takibi

Laboratuvar tabletlerinde ekipman ödünç verme, iade, malzeme tüketimi ve stok ekleme uygulaması. Bağlantı yokken de çalışır; bağlantı gelince tabletler sunucuyla eşitlenir ve çakışan kayıtlarda her cihaz aynı sonuca varır.

**Flutter · Dart · SQLite · HTTP**

![Telefon ve tablet ekranları](docs/ekranlar.png)

## Öne çıkanlar

- **Önce yerel kayıt:** her işlem tek bir SQLite transaction'ıyla cihaza yazılır. Uygulama yazımın ortasında kapansa bile veri yarım kalmaz.
- **Çakışma çözümü:** işlemler mantıksal saate (Lamport) göre sıralanıp baştan oynatılır. Aynı ekipmanı iki tablet verdiyse hangisinin geçerli olduğu her yerde aynı çıkar, geri alınan işlem kullanıcıya bildirilir.
- **Güvenli yeniden gönderim:** sunucunun yanıtı kaybolursa işlem tekrar gönderilir ama ikinci kez sayılmaz.
- **Ağa ve pile duyarlı:** hatalarda bekleme süresi üst sınıra kadar ikiye katlanır, mobil veride paket boyutu sınırlanır, düşük pilde senkronizasyon ertelenir.
- **QR ile işlem:** ekipman kamerayla okutulur, kontrol hanesi doğrulanır.
- **Telefon ve tablet düzeni:** geniş ekranda işlem ve kayıtlar yan yana görünür.

## Mimari

Bütün kurallar arayüzden, ağdan ve veri tabanından bağımsız tek bir Dart paketindedir. Mobil uygulama, sunucu ve komut satırı aynı paketi kullanır.

![Mimari](docs/mimari.png)

| Klasör | İçerik |
|---|---|
| `modul/` | Senkronizasyon modülü |
| `mobil/` | Flutter (Android) uygulaması |
| `sunucu/` | HTTP sunucusu: `GET /baslangic`, `POST /senkron` |
| `testler/` | Senaryolar, test betiği ve bağımsız Python karşılığı |
| `ornek/` | Örnek başlangıç verisi ve komutlar |
| `qr/` | QR kodları ve üreten betik |

<details>
<summary>Koddaki kural numaraları (K1-K11)</summary>

| Kural | Konu |
|---|---|
| K1 | Girdi ve zaman denetimi |
| K2 | Mantıksal saat ve işlem numarası |
| K3 | İşlemlerin toplam sırası |
| K4 | Ödünç, iade ve stok kuralları |
| K5 | Yeniden oynatma ve geri alma |
| K6 | Cihazın yerel görünümü |
| K7 | Senkronizasyon adımları |
| K8 | Ağ türü, pil ve üstel bekleme |
| K9 | QR biçimi ve kontrol hanesi |
| K10 | Uygulama kapanınca korunan veriler |
| K11 | Doğrulama sırası |

</details>

<details>
<summary>Senkronizasyon akışı</summary>

![Senkronizasyon akışı](docs/senkron-akisi.png)

</details>

## Çalıştırma

Flutter 3.41 veya üzeri ve Android SDK gerekir.

1. Sunucuyu başlatın (Windows'ta `sunucu.bat`, diğerlerinde `./sunucu.sh`):
   ```
   .\sunucu.bat ornek\baslangic.json 8080
   ```
2. Uygulamayı çalıştırın:
   ```
   cd mobil
   flutter run
   ```
3. İlk açılışta sunucu adresini girin (emülatörde `http://10.0.2.2:8080`), **Bağlan** deyin ve cihazı seçin.
4. Ekipman kodları için `qr/qr_kodlari.html` dosyasını tarayıcıda açın.

**Deneme** sekmesinden ağ türü, pil, yanıt kaybı ve ani kapanma elle tetiklenebilir:

<img src="docs/deneme-paneli.png" alt="Deneme paneli" width="360">

## Testler

```
python testler/testleri_calistir.py --rastgele 300
```

Yedi hazır senaryo ve istenen sayıda rastgele senaryo çalışır. Rastgele senaryolarda modülün sonucu, aynı kuralların ayrı yazılmış Python karşılığıyla (`testler/referans.py`) karşılaştırılır.

## Geliştirenler

[Halit Bulut](https://github.com/HalittBulut) ve [Enes Canlı](https://github.com/CanliEnes)
