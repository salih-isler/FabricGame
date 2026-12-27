# Uygulama planı

Bu belge `oyun_tasarimi.md` içindeki yol haritasının **nasıl** yapılacağını tanımlar: mimari, sistemler ve her görevin teknik kapsamı.
Aşama 0–2 ayrıntılı planlanmıştır. Aşama 3–5, tasarım belgesindeki kural gereği 2.8 (oyuncu denemesi) sonrasında küçük parçalara bölünecek.

## 1. Mimari

```
                 ┌──────────────── Görüntü katmanı (Node) ────────────────┐
                 │  world/ (ızgara, kamera)  entities/ (işçi, istasyon)   │
                 │  ui/ (HUD, ekranlar, pencereler)                       │
                 └───────────────▲───────────────────────┬────────────────┘
                     sinyaller   │                       │ komutlar (assign_worker, set_speed ...)
                 ┌───────────────┴───────────────────────▼────────────────┐
                 │  core/Game (tek autoload)                              │
                 │   ├─ GameClock (Node): gerçek zamanı oyun dakikasına çevirir
                 │   └─ GameSession (RefCounted): tüm sistemlerin sahibi  │
                 └───────────────────────────┬────────────────────────────┘
                                             │ tick(dakika)
       ┌──────────┬───────────┬──────────────┼────────────┬────────────┬───────────┐
       ▼          ▼           ▼              ▼            ▼            ▼           ▼
   TimeSystem Production  WorkerSystem  KnowledgeSystem Economy    EventSystem  EffectSystem
              System                    (tahmin/aralık)  System    (hikaye)     (güçlendirme)
                                             │
                                        data/ (veri dosyaları)
```

- **Tek autoload: `Game`.** Oturumu (`GameSession`) ve saati (`GameClock`) tutar. Sistemler autoload olmaz, böylece testte bağımsız oluşturulabilir.
- **Sabit adımlı simülasyon.** Oyun 1 dakikalık adımlarla ilerler. Hızlandırma, kare başına daha çok adım işletir. Sonuç kare hızından bağımsız ve tekrarlanabilir olur.
- **Belirlenimci rastgelelik.** Her oturumun bir tohumu (seed) olur. Hata ve olay şansları `RandomNumberGenerator` ile hesaplanır. Aynı tohum ve aynı seçimler aynı sonucu verir. Bu hem test hem kayıt için gereklidir.
- **Gerçek değer ve görünen değer ayrıdır.** `WorkerSystem` gerçek değerleri tutar. Ekran yalnız `KnowledgeSystem`'in verdiği aralığı ("40–80", "?") gösterir.
- **Veri odaklı.** İşçi, istasyon, ürün, sipariş, olay ve eklenti tanımları `data/` içindedir. Kod yalnız kuralları içerir.

## 2. Sistemler

| Sistem | Sorumluluk | Ana veri |
| --- | --- | --- |
| `TimeSystem` | Gün, saat, evre (sabah planı → iş günü 08:00–18:00 → akşam raporu → olay), hız (0/1/2/4×) | — |
| `ProductionSystem` | İstasyonlar, iş kuyrukları, ürün reçetesi (istasyon sırası + süre), hatalı ürün | `stations`, `products` |
| `WorkerSystem` | Gerçek değerler (hız, dikkat, dayanıklılık, moral, uyum), atama, yorgunluk, mola | `workers` |
| `KnowledgeSystem` | Oyuncunun bildiği aralıklar. Gözlem ve eklentilerle daralır | `upgrades` |
| `EconomySystem` | Para, sipariş, teslimat, maaş, malzeme, borç taksiti, kaybetme | `orders`, `economy` |
| `EventSystem` | Koşullu olaylar, seçimler, sonuçlar | `events` |
| `EffectSystem` | 1–3 gün süren güçlendirme ve zayıflatmalar | `events` içinde |
| `SaveSystem` | Oturumu `user://` altına kaydetme ve yükleme | — |

## 3. Görev planı (Aşama 0–2)

Her görevde: mantık + birim testi → görüntü → yerel kontrol (GUT, gdformat, gdlint) → commit → push → CI yeşil → yol haritasında işaretleme → kullanıcıya özet ve deneme adımları.

### Aşama 0
| Görev | Teknik kapsam |
| --- | --- |
| 0.3 İzometrik ızgara, kamera | `world/workshop/`: koddan üretilen geçici zemin karoları, `TileMapLayer` (izometrik). `world/camera/`: sürükleyerek kaydırma, iki parmakla ve tekerlekle yakınlaştırma, sınır kilidi. Ekran ve ızgara koordinatı dönüşümü (`IsoGrid`) test edilir |
| 0.5 CD | Android dışa aktarma şablonları, hata ayıklama imzası, `export_presets.cfg`, CI'da APK işi, sürüm etiketi ile GitHub Releases |

### Aşama 1
| Görev | Teknik kapsam |
| --- | --- |
| 1.1 Gün döngüsü | `TimeSystem` + `GameClock` + `Game` autoload. HUD: saat, gün, hız düğmeleri. Gün sonu ekranı |
| 1.2 Veri dosyaları | Veri biçimi ve okuyucu (`core/data/`). `workers`, `stations`, `products`. Doğrulama testleri |
| 1.3 Dört istasyon | Kesim, zımpara, montaj, boya. Ana sahnede kutu olarak, ızgara üzerinde |
| 1.4 İş akışı | Ürün reçetesi, kuyruklar, istasyonlar arası akış. Sandalye 4 istasyondan geçer. Android'de deneme (0.5 gerekli) |
| 1.5 İşçi atama | 4 işçi, sürükle-bırak veya dokun-seç ile atama. Süre işçiye göre değişir |
| 1.6 Hız ve dikkat | İşlem süresi = temel süre / hız çarpanı. Hata olasılığı dikkatle ters orantılı. Hatalı ürün kutusu |
| 1.7 Para | Sipariş, teslimat geliri, maaş, malzeme. Gün sonu gelir/gider tablosu |
| 1.8 Borç ve kaybetme | 7. gün taksit. Ödenemezse oyun biter ekranı |

### Aşama 2
| Görev | Teknik kapsam |
| --- | --- |
| 2.1 Tahmini değerler | `KnowledgeSystem`. İşçi kartında aralık ve "?" |
| 2.2 Dayanıklılık ve moral | Öğleden sonra yorgunluk eğrisi, mola. Moral hız ve hataya etki eder |
| 2.3 Not defteri, kart basma | `upgrades` verisi, mağaza penceresi. Satın alınca aralık daralır |
| 2.4 Animasyonlar | Çalışma, mola, hata durumları. Geçici şekillerle, kodla çizilir |
| 2.5 Olay penceresi | `events` verisi: koşul, metin, seçenekler, sonuçlar. İlk 7 günün olayları |
| 2.6 Etkiler | `EffectSystem`: süreli çarpanlar, süre bitince kalkar |
| 2.7 Kayıt | JSON kayıt, sürüm numarası, otomatik kayıt (gün sonu) |
| 2.8 Oyuncu denemesi | **Kullanıcının işi:** 3–5 kişiyle deneme ve karar |

## 4. Aşama 3–5 (taslak, 2.8 sonrası bölünecek)
- **3 Büyüme:** mağaza ve makine yerleştirme, yeni ürün zincirleri, depo/stok, araç/teslimat, atölye genişletme
- **4 Yöneticiler ve ihracat:** yönetici sınıfları ve gizli huyları, CV/referans/teklif, yan hak sözleri, dünya haritası, kur/gümrük
- **5 Yayın:** hikaye ve sonlar, gerçek çizimler, ses, öğretici, denge, Google Play

## 5. Kullanıcı kontrol noktaları
Şu noktalarda iş durur ve kullanıcıdan karar veya deneme istenir:
- Yeni teknoloji, indirme veya proje ayarı (CLAUDE.md kuralı)
- 1.4: gerçek Android telefonda deneme
- 1.8 sonu: çekirdek prototipin toplu denemesi
- 2.7 sonu: oynanabilir haftanın denemesi, ardından 2.8
- Tasarım belgesinde karşılığı olmayan her oyun kuralı veya sayı (denge değerleri `data/` içinde önerilir, kullanıcı onaylar)

## 6. Durum (2026-12-25)

Oyun ilk tasarımdan şu yöne döndü (kullanıcı kararları, ayrıntı: `docs/decisions/kararlar.md`):
ilk hafta yalnız üretim, satış ve büyüme; sipariş ve hikaye kartları 8. günden sonra gelir; ürünler fabrikanın yanındaki kendi
mağazamızda satılıyor; siparişler sürüyor (kargo kamyonu); kasa eksiye inmiyor, banka kredisi var;
oyun uzun sürüyor ve yalnız iflasla bitiyor. 309 otomatik test.

| Konu | Durum |
| --- | --- |
| Aşama 0–5 (çekirdek, büyüme, yöneticiler, ihracat, ses, öğretici) | Tamam |
| Açılış mektubu (babanın mektubu) | Tamam |
| Sağ menü çubuğu (Siparişler, Üretim, Çalışanlar), pencereler sırayla | Tamam |
| Perakende mağazası (mantık + bina, raflar, müşteriler, taşıyıcı) | Tamam |
| Banka kredisi, acil kredi, iflas | Tamam |
| Fabrika görseli (beton, endüstriyel duvar, kargo bölümü, kamyon) | Tamam |
| Makine deposu ve sürükle-bırak yerleştirme | Tamam |
| Yeşil özellik çubukları | Tamam |
| Günlük hedefler | Kullanıcı ileride tanımlayacak |
| Hikaye kartları | Açık: 8. günden sonra seyrek gelir; 28. günün sonları kapalı (`story_finals_enabled: false`) |
| Telefon denemesi, oyuncu denemesi, Google Play | Kullanıcıda (yayın listesi) |

**Kalite güvencesi**
- 8 haftalık büyüme simülasyonu: ilk taksitten sonra yatırım yapan bot 6/6 tohumda ayakta (dar kasayla).
- Gün gün döküm: `godot --headless --path . -s tools/sim/day_by_day.gd -- <tohum> <gün>`.
- Kaos testleri: rastgele oyuncu (12 gün, 8 tohum) ve parası bol rastgele oyuncu (28 gün, 5 tohum) değişmezleri bozmaz.
- Mağaza, banka, makine deposu, kamyon ve müşteri ziyareti için birim ve entegrasyon testleri.

**Bilinen eksikler / teknik borç**
- Bazı oyuncu metinleri GDScript içinde; çeviri altyapısıyla birlikte veri dosyasına taşınacak.
- Çizimler ve sesler geçici (kodla çizim, sentez ses).
- Büyüme yeterince kazandırmıyor: hiç yatırım yapmayan bot 12/12, ilk haftadan yatırım yapan bot 7/12 tohumda 8 haftayı atlatır.
- Sipariş ve kart kimlikleri eski günleri taşır (`day1_...`); kayıtlarda geçtikleri için değişmedi, gerçek gün dosyanın içindedir.
- Bütün denge sayıları öneridir; oyuncu denemesiyle ayarlanacak.
