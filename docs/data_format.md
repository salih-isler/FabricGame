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
| `defect_fix_chance` | ondalık (0–1) | "fixes_others_defects" özellikli işçinin gelen hatayı düzeltme olasılığı |

## config/workshop_layout.json

| Alan | Tür | Açıklama |
| --- | --- | --- |
| `stations` | liste | `{ "station": "<istasyon id>", "cell": [x, y] }`. Her istasyon bir kez, her hücrede en fazla bir istasyon, hücre atölye içinde olmalı |
| `output_cell` | `[x, y]` | Biten ürünlerin bırakıldığı hücre. Atölye içinde ve istasyonlardan ayrı olmalı |
| `reject_cell` | `[x, y]` | Hatalı ürün kutusu |
| `idle_cells` | `[[x, y], ...]` | Boştaki işçilerin bekleme yerleri; en az işçi sayısı kadar |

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
| `defects` | metin listesi (boş olamaz) | Bu istasyonda çıkabilecek hata türleri |

## products/*.json

| Alan | Tür | Açıklama |
| --- | --- | --- |
| `id`, `name` | metin | |
| `sale_price` | sayı | Teslimat başına gelir (₺) |
| `material_cost` | sayı | Bir ürünün malzeme gideri (₺) |
| `steps` | liste (boş olamaz) | Sırayla geçilecek istasyonlar: `{ "station": "<istasyon id>", "minutes": <ortalama işçiyle süre> }` |

`steps` içindeki her `station` var olan bir istasyon olmalıdır.
