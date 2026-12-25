# FabricGame

Kayseri'de babadan kalan borçlu bir mobilya atölyesini büyüten, hikayeli, izometrik 2D bir fabrika yönetim oyunu. Oyuncu işçilerini eksik bilgiyle tanır, gözlem ve eklentilerle doğruluğu artırır, seçimleriyle hem parayı hem hikayeyi şekillendirir.

> Durum: oynanabilir, 28 günlük tam oyun (4 hafta hikaye, 6 son). Yayın öncesi: telefon denemesi,
> oyuncu denemesi ve Google Play hazırlığı ([yayın kontrol listesi](docs/release/yayin_kontrol_listesi.md)).

## Gereksinimler

| Araç | Sürüm |
| --- | --- |
| [Godot Engine](https://godotengine.org/) (standart, .NET değil) | 4.8 |
| Git | 2.x |

Android derlemesi için ayrıca Java JDK 17, Android SDK ve Godot Android dışa aktarma şablonları gerekir.

## Çalıştırma

Windows'ta en kolayı: proje klasöründeki **oyunu_baslat.bat** dosyasına çift tıkla.

```sh
git clone https://github.com/salih-isler/FabricGame.git
cd FabricGame
godot -e project.godot   # editörde aç
godot --path .           # doğrudan oyunu çalıştır
```

## Testler

```sh
godot --headless --path . --import
godot --headless --path . -s addons/gut/gut_cmdln.gd
```

## Belgeler

- [Oyun tasarımı ve yol haritası](docs/design/oyun_tasarimi.md)
- [Klasör düzeni ve adlandırma kuralları](docs/project_structure.md)
- [Veri dosyası biçimi](docs/data_format.md)
- [Uygulama planı ve durum](docs/design/uygulama_plani.md)
- [Yayın kontrol listesi](docs/release/yayin_kontrol_listesi.md)
- [Claude Code çalışma kuralları](CLAUDE.md)

## Teknik özet

- Godot 4.8, GDScript, Compatibility görüntüleyici
- Önce Android (yatay ekran, dokunmatik), sonra masaüstü
- Oyun verileri (işçi, makine, ürün, senaryo) koddan ayrı, `data/` klasöründe
- Oyun mantığı (`src/systems/`) görüntüden bağımsız ve test edilebilir
