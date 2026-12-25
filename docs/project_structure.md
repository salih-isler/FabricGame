# Klasör düzeni ve adlandırma kuralları

Bu belge projedeki her dosyanın nereye gideceğini tanımlar. Listede olmayan yeni bir üst klasör gerekirse önce bu belge güncellenir.

## Ağaç

```
FabricGame/
├── .claude/              Claude Code ayarları ve proje skill'leri
├── .github/workflows/    CI/CD tanımları
├── addons/               Dış eklentiler (GUT vb.). Elle düzenlenmez.
├── assets/               Paylaşılan ham varlıklar. Kod içermez.
│   ├── art/
│   │   ├── sprites/      Karakter ve nesne çizimleri
│   │   ├── tiles/        İzometrik zemin ve duvar parçaları
│   │   └── ui/           Arayüz görselleri, ikonlar
│   ├── audio/
│   │   ├── music/
│   │   └── sfx/
│   └── fonts/
├── data/                 Oyun verileri (JSON). Biçim: docs/data_format.md
├── docs/
│   ├── design/           Oyun tasarım belgesi ve yol haritası
│   ├── decisions/        Alınan teknik ve tasarım kararlarının kaydı
│   └── release/          Yayın kontrol listesi, mağaza metni, gizlilik politikası, mağaza görselleri
├── src/                  Tüm oyun kodu ve sahneleri
│   ├── main/             Giriş sahnesi (main.tscn)
│   ├── core/             Global servisler, autoload'lar: olay yolu, kayıt, ayarlar
│   ├── systems/          Saf oyun mantığı: zaman, üretim, işçiler, ekonomi, hikaye
│   ├── entities/         Dünyadaki nesneler: worker/, station/, truck/, float_text/ ...
│   ├── world/            Atölye, izometrik ızgara, yol bulma, kamera, store/ (yandaki mağaza)
│   └── ui/
│       ├── hud/          Oyun sırasında sürekli görünen arayüz
│       ├── screens/      Tam ekranlar: ana menü, gün sonu, ayarlar
│       ├── dialogs/      Açılır pencereler: olay/seçim, onay
│       ├── components/   Tekrar kullanılan arayüz parçaları
│       └── tutorial/     İlk gün öğreticisi
├── tests/
│   ├── unit/             systems/ ve core/ için birim testleri
│   ├── integration/      Birden çok sistemin birlikte testi
│   └── fixtures/         Testlere özel örnek veriler (.gdignore ile Godot'dan gizli)
└── tools/                Geliştirme ve CI betikleri. Oyuna girmez.
    ├── audio/            Ses ve müzik sentezleyicisi (Python standart kütüphanesi)
    ├── ci/               GitHub Actions'ın kullandığı betikler
    ├── sim/              Gün gün denge dökümü (day_by_day.gd)
    └── screenshot/       Ekran görüntüsü ve mağaza görseli araçları
```

## Katmanlar ve bağımlılık yönü

```
ui/  entities/  world/     ← görüntü katmanı (Node, sahne)
          │
          ▼  çağırır / sinyal dinler
      systems/             ← saf mantık (RefCounted / Resource)
          │
          ▼  okur
        data/              ← veri dosyaları
```

- `systems/` hiçbir zaman `ui/`, `entities/` veya `world/` içindeki bir şeye başvurmaz. Ekrana dokunmaz, sadece hesap yapar, durumu tutar ve sinyal yayar.
- Görüntü katmanı sistemleri çağırır ve sinyallerini dinler. Hesap yapmaz.
- `core/` her katmandan kullanılabilir. `core/` ise `ui/`, `entities/` ve `world/` katmanlarına başvurmaz.
- Sayı, isim, süre gibi oyun değerleri koda yazılmaz, `data/` içinden okunur.

## Birlikte tutma (colocation)

Bir öğeye ait sahne, script ve yalnız ona özel varlıklar aynı klasörde durur:

```
src/entities/worker/
├── worker.tscn
├── worker.gd
└── worker_idle.png       sadece işçinin kullandığı görsel
```

Birden fazla yerde kullanılan varlıklar `assets/` altına konur.

## Adlandırma

| Ne | Biçim | Örnek |
| --- | --- | --- |
| Klasör | `snake_case` | `src/ui/screens/day_end/` |
| Script, sahne, kaynak dosyası | `snake_case` | `production_system.gd`, `day_end_screen.tscn` |
| `class_name` | `PascalCase` | `class_name ProductionSystem` |
| Sahnedeki düğüm adı | `PascalCase` | `VersionLabel`, `StationQueue` |
| Fonksiyon, değişken, sinyal | `snake_case` | `func assign_worker()`, `signal day_ended` |
| Sabit, enum değeri | `CONSTANT_CASE` | `const MAX_WORKERS := 4` |
| Test dosyası | `test_` + test edilen dosya | `tests/unit/systems/test_production_system.gd` |
| Veri dosyası | `snake_case`, tekil anlam | `data/workers/hasan_usta.<uzantı>` (biçim 1.2'de seçilecek) |

- Dosya ve klasör adlarında boşluk, Türkçe karakter (ç, ğ, ı, ö, ş, ü) ve büyük harf kullanılmaz.
- Kod içindeki adlar İngilizce yazılır. Oyuncuya görünen metinler ve belgeler Türkçedir.
- Sahne ile scripti aynı adı taşır: `worker.tscn` ↔ `worker.gd`.

## Testler

`tests/` klasörü `src/` düzenini aynalar:

```
src/systems/production/production_system.gd
tests/unit/systems/production/test_production_system.gd
```

## Git'e girmeyenler

`.godot/` (Godot önbelleği), derleme çıktıları (`/build/`, `*.apk`, `*.aab`), imza anahtarları ve `export_credentials.cfg`. Ayrıntı için `.gitignore` dosyasına bakın. Boş klasörler `.gitkeep` ile tutulur. Klasöre ilk gerçek dosya girince `.gitkeep` silinir.
