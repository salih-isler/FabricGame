# Veri dosyaları

Oyunun bütün değerleri `data/` altındaki JSON dosyalarındadır. Kod değişmeden buradan güncellenir.
Her dosya oyun açılırken ve CI'da doğrulanır. Hatalı bir alan varsa hangi dosyada, hangi alanda olduğu yazılır.

**Kurallar**
- Dosya adı = `id` alanı. Örnek: `data/workers/emre.json` → `"id": "emre"`.
- `id` küçük harf, `snake_case`, Türkçe karakter yok. `name` oyuncunun gördüğü metin, Türkçe olabilir.
- Sayılar tam sayıdır (aksi belirtilmedikçe).

## config/game.json

| Alan | Tür | Açıklama |
| --- | --- | --- |
| `work_start` | `"SS:DD"` | Mesai başlangıcı |
| `work_end` | `"SS:DD"` | Mesai bitişi, başlangıçtan sonra olmalı |
| `seconds_per_game_minute` | ondalık (0.01–10) | 1× hızda bir oyun dakikasının gerçek saniyesi |
| `workshop_size` | `[genişlik, derinlik]` (4–64) | Atölye ızgarası, hücre |
| `defect_base_chance` | ondalık (0–1) | Dikkati 0 olan işçinin bir adımda hata yapma olasılığı; dikkat 100'de 0 |
| `fatigue` | nesne | `per_minute` (çalışılan dakikada yorgunluk), `slowdown` (tam yorgunlukta hız kaybı), `break_threshold`, `break_minutes`, `break_recovery` |
| `morale` | nesne | `speed_effect`, `defect_effect` (moral 50'den sapmanın etkisi), `daily_drift` (gece olağan morale yaklaşma), `overwork_penalty` |
| `knowledge` | nesne | Tahmini değerler: `initial_width`, `min_width`, `observe_minutes` (bu kadar izlemede bir daralır), `shrink`, `afternoon_start` (dayanıklılık bu saatten sonra gözlenir), `reveal_minutes` (değer başına: 0 = baştan bilinir, -1 = izlemeyle açılmaz) |
| `transport` | nesne (isteğe bağlı) | Ürünleri çalışanların taşıması: `cells_per_minute` (yürüme hızı; 0 = ürünler kendiliğinden geçer), `output_limit` (tezgahın çıkışında bekleyebilecek ürün; dolunca tezgah durur) |
| `story_enabled` | true/false (isteğe bağlı, varsayılan true) | Hikaye kartları açık mı; kapalıyken hiç kart gelmez |
| `story_finals_enabled` | true/false (isteğe bağlı, varsayılan true) | 28. günün son kartları (`final` grubu) gelsin mi; kapalıyken oyun o gün bitmez |
| `retail` | nesne | Perakende mağazası: `customers_per_day` (itibar 50'de), `reputation_step` (her bu kadar itibar ±1 müşteri), `shelf_capacity`, `carrier` (`name`, `wage`, `items_per_trip`, `trip_minutes`), `salesperson` (`name`, `wage`, `customer_bonus` oranı, `unlock_day`; sonradan işe alınır), `customers_start` ve `growth_every_days` (yeni mağazanın müşteri artışı), `customers_per_stage` (isteğe bağlı; ilk aşamadan sonraki her büyüme aşamasının eklediği günlük müşteri), `demand` (ürün → müşteri ilgisi ağırlığı) |
| `bank` | nesne | Banka: `loan_options` (çekilebilecek tutarlar), `interest` (toplam faiz oranı), `term_days` (vade; her gün eşit taksit), `emergency_interest` (otomatik acil kredi), `limit_by_stage` (aşamaya göre en fazla toplam borç) |
| `starting_money`, `credit_limit` | sayı | Başlangıç kasası; malzeme alırken inilebilecek en düşük kasa (-credit_limit; 0 = kasa eksiye inmez) |
| `debt_installments` | liste | `{ "day": 14, "amount": 15000 }`: o günün sonunda ödenir; para yetmezse acil kredi, o da olmazsa iflas |
| `extra_worker_share` | ondalık (0–1, isteğe bağlı) | Aynı tezgahta en hızlı çalışandan sonrakinin hıza katkı oranı |
| `defect_fix_chance` | ondalık (0–1) | "fixes_others_defects" özellikli işçinin gelen hatayı düzeltme olasılığı |
| `stages` | liste | Büyüme aşamaları: `stage`, `name`, `size` (ızgara), `price`, `description` |
| `storage_base`, `delivery_base` | sayı | Eklentisiz depo ve günlük teslimat kapasitesi |
| `order_generation` | nesne | `from_day` (üretilen tekliflerin başladığı gün), `base_offers`, `per_stage`, `reputation_step` (itibar 50'den her bu kadar sapmada ±1 teklif) |

## config/workshop_layout.json

| Alan | Tür | Açıklama |
| --- | --- | --- |
| `stations` | liste | `{ "station": "<istasyon id>", "cell": [x, y] }`. Her istasyon bir kez, her hücrede en fazla bir istasyon, hücre atölye içinde olmalı |
| `output_cell` | `[x, y]` | Biten ürünlerin bırakıldığı hücre. Atölye içinde ve istasyonlardan ayrı olmalı |
| `reject_cell` | `[x, y]` | Hatalı ürün kutusu |
| `idle_cells` | `[[x, y], ...]` | Boştaki işçilerin bekleme yerleri; en az işçi sayısı kadar |

## config/world_map.json

Dünya haritası: `aspect` (en/boy), `scale` (koordinat böleni), `home` (Kayseri, 0–1), `countries`
(`id` ve `rings`: x, y sırasıyla sınır noktaları). Elle düzenlenmez; `tools/map/build_world_map.py`
Natural Earth 1:50m verisinden (kamu malı) üretir ve pazarların `map_position` değerlerini yazdırır.

## workers/*.json

| Alan | Tür | Açıklama |
| --- | --- | --- |
| `id`, `name` | metin | |
| `age` | 15–80 | |
| `daily_wage` | sayı | Günlük maaş (₺) |
| `first_impression` | metin | Oyuncunun ilk gördüğü izlenim |
| `stats` | nesne | Gizli gerçek değerler, her biri 0–100: `speed`, `attention`, `stamina`, `morale`, `teamwork` |
| `appearance` | nesne (isteğe bağlı) | `shirt`, `hair`, `skin` renkleri (`#rrggbb`) |
| `traits` | metin listesi | Gizli özellikler. Oyunda etkisi olanlar: `fixes_others_defects` |

## stations/*.json

| Alan | Tür | Açıklama |
| --- | --- | --- |
| `id`, `name` | metin | |
| `color` | `"#rrggbb"` | Geçici çizimin vurgu rengi |
| `visual` | metin (isteğe bağlı) | Geçici çizim: `bench`, `saw`, `sander`, `assembly`, `paint_booth` |
| `speed` | ondalık (isteğe bağlı) | Tezgahın kendi hızı; 1.0 = reçete süresi |
| `worker_slots` | 1–2 (isteğe bağlı) | Aynı anda kaç kişi çalışabilir; verilmezse 1 |
| `defects` | metin listesi (boş olamaz) | Bu istasyonda çıkabilecek hata türleri |

## products/*.json

| Alan | Tür | Açıklama |
| --- | --- | --- |
| `id`, `name` | metin | |
| `sale_price` | sayı | Teslimat başına gelir (₺) |
| `material_cost` | sayı | Bir ürünün malzeme gideri (₺) |
| `steps` | liste (boş olamaz) | Sırayla geçilecek istasyonlar: `{ "station": "<istasyon id>", "minutes": <ortalama işçiyle süre> }` |

`steps` içindeki her `station` var olan bir istasyon olmalıdır.

## orders/*.json

| Alan | Tür | Açıklama |
| --- | --- | --- |
| `id`, `customer` | metin | |
| `product` | ürün id | |
| `quantity`, `unit_price` | sayı | |
| `offer_day` | gün | Teklifin geldiği gün; o gün kabul edilmezse düşer |
| `due_day` | gün | Bu günün sonuna kadar teslim edilmezse sipariş kaçar |
| `description` | metin (isteğe bağlı) | Teklif kartındaki açıklama |

## upgrades/*.json

| Alan | Tür | Açıklama |
| --- | --- | --- |
| `id`, `name`, `description` | metin | |
| `price` | sayı | Kasadan peşin ödenir (kredi kullanılmaz) |
| `unlock_day` | gün | Bu günden itibaren satın alınabilir |
| `effects.observation_multiplier` | ondalık (isteğe bağlı) | İzlemenin verdiği bilgi çarpanı |
| `effects.reveal` | nesne (isteğe bağlı) | `{ "stamina": 16 }`: değeri herkes için bu genişlikte açar ya da daraltır |

## events/*.json

Yeni bir hikaye olayı kod değişmeden bu klasöre bir dosya eklenerek yazılır.

| Alan | Tür | Açıklama |
| --- | --- | --- |
| `id` | metin | Dosya adıyla aynı |
| `trigger` | nesne | `{ "day": 3, "when": "morning" }`; `when`: `morning` (gün başında) ya da `evening` (gün sonu raporundan sonra) |
| `requires` | nesne (isteğe bağlı) | Koşullar (hepsi tutmalı): `flag`, `not_flag`, `min_rejected`, `max_rejected`, `min_money`, `min_stage`, `max_stage`, `min_originals`, `max_originals` (ilk dört ustadan kalan), `min_morale` (ortalama), `min_reputation` |
| `group`, `priority` | metin, sayı (isteğe bağlı) | Aynı gün ve anda aynı gruptaki olaylardan yalnız koşulu tutan en yüksek öncelikli olan gelir (ör. 28. günün `final` sonları) |
| `speaker`, `portrait` | metin, renk | Konuşan ve geçici portre rengi |
| `title`, `text` | metin | Kartın başlığı ve metni |
| `choices` | liste | Her seçenek: `text`, `result` (seçince gösterilen metin), `requires` (isteğe bağlı, tutmazsa seçenek kilitli), `effects` |

**Sonuç türleri (`effects`)**

| `type` | Alanlar | Ne yapar |
| --- | --- | --- |
| `money` | `amount` | Kasaya ekler/çıkarır (raporda "Diğer") |
| `morale` | `amount`, `target` (`all` ya da işçi id) | Moral değişimi |
| `effect` | `id`, `title`, `days`, `target`, `speed`, `defect`, `fatigue`, `morale_per_day` | Süreli güçlendirme/zayıflatma; çarpanlar 1.0 = etkisiz |
| `flag` | `flag` | Hikaye bayrağı koyar (sonraki olay ve siparişlerin koşulu olabilir) |
| `accept_order` | `order` | Bugünün tekliflerinden siparişi kabul eder |
| `station_downtime` | `station`, `minutes` | İstasyonu bu kadar iş dakikası durdurur (arıza) |
| `reveal` | `worker`, `stat`, `width` | Bir işçinin değerini açar/daraltır |
| `end_game` | `ending` | Oyunu `endings/` içindeki sonla bitirir |
| `reputation` | `amount` | İtibarı değiştirir (0–100) |

Siparişler de `requires` alabilir (ör. `{ "not_flag": "kose_kafe_kizgin" }`).

## endings/*.json

| Alan | Tür | Açıklama |
| --- | --- | --- |
| `id`, `title`, `text` | metin | `bankrupt` sonu zorunludur (taksit ödenemezse) |
| `bad` | true/false | Kötü son mu (başlık rengi) |

## perks/*.json

Yan haklar: `id`, `name`, `daily_cost` (kişi başı günlük gider), `morale` (verildiğinde moral).
Söz verilip geri alınırsa moral düşer.

## manager_classes/*.json

Yönetici sınıfları: `id`, `name`, `description`, `effects`: `speed`, `defect`, `fatigue` (çarpan),
`morale_per_day`, `extra_offers`, `work_minutes_bonus` (ek mesai dakikası), `observation` (izleme
çarpanı).

## candidates/*.json

İşe alım adayları. Gerçek değerler (`stats`) gizlidir; oyuncu CV'yi, referansı ve görüşmeyi görür.

| Alan | Açıklama |
| --- | --- |
| `id`, `name`, `age`, `role` | `role`: `worker` ya da bir yönetici sınıfı id'si |
| `available_day`, `stage`, `patience_days` | Başvurunun açıldığı gün, gereken aşama, kaç gün bekleyeceği |
| `expected_wage`, `daily_wage`, `perks` | Beklediği maaş ve yan haklar |
| `first_impression`, `appearance`, `stats`, `traits` | İşçi tanımıyla aynı |
| `cv` | `education`, `history` (liste), `claim` |
| `reference_truth` | Referans aranınca açılan gerçek |
| `manager_strength`, `hidden_traits` | Yönetici etkisinin gücü ve gizli huyları |

## markets/*.json

İhracat pazarları: `id`, `name`, `unlock_stage`, `entry_cost` (fuar), `currency`, `rate` (başlangıç
kuru), `volatility` (günlük kur oynaklığı), `customs`, `shipping_days`, `payment_risk`,
`delay_days`, `map_position` (0–1, dünya haritasındaki yeri; pazar ülkesi bu noktadan bulunur), `wants`.

## customers/*.json

Üretilen tekliflerin müşteri tipleri: `id`, `name`, `market` (isteğe bağlı; ihracat müşterisi),
`stage_min`, `products`, `quantity` `[en az, en çok]`, `due_days`, `price_factor`, `descriptions`.
