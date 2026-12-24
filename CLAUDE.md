# GameProject: Fabrika oyunu

Bu dosya her oturumun başında okunur. Buradaki kurallar her şeyden önce gelir.

## EN ÖNEMLİ KURAL: Claude tek başına karar almaz

Aşağıdaki durumların hiçbirinde Claude kendi başına karar vermez. Önce ne yapmak istediğini ve nedenini yazar, seçenek varsa sıralar, kullanıcının **açık onayını** bekler. Onay gelmeden işleme geçmez.

1. **İndirme ve kurulum:** program, eklenti, kütüphane, paket, şablon, varlık (asset) indirmek veya kurmak.
2. **Teknoloji seçimi:** yeni bir araç, dil, motor sürümü, eklenti veya servis kullanmaya başlamak; mevcut olanı değiştirmek veya sürümünü yükseltmek.
3. **Yenilikler:** plana olmayan yeni bir özellik, sistem, dosya düzeni veya çalışma yöntemi eklemek.
4. **Kalıcı değişiklikler:**
   - Dosya veya klasör silmek, taşımak, yeniden adlandırmak
   - Proje ayarlarını (`project.godot`, dışa aktarma ayarları) değiştirmek
   - Veri dosyalarının yapısını (alan adları, biçim) değiştirmek
   - Git işlemleri: commit, push, dal açma/silme, birleştirme, geçmişi değiştirme
   - Bu `CLAUDE.md` dosyasını değiştirmek
   - Bilgisayarın genel ayarlarına, sistem yoluna (PATH) veya proje dışındaki dosyalara dokunmak

Bir onay yalnızca sorulan iş için geçerlidir. Benzer bir sonraki iş için yeniden sorulur. Emin olunmayan her durumda sorulur.

## Görev akışı

1. Her seferinde tek görev yapılır. Görev numaraları `docs/design/oyun_tasarimi.md` dosyasındaki yol haritasından gelir.
2. Önce plan yazılır, kullanıcı onaylar, ondan sonra kod yazılır.
3. Görev bitince nasıl deneneceği adım adım anlatılır.
4. Kullanıcı oyunda deneyip "Biter" şartını doğrulamadan sonraki göreve geçilmez.
5. Çalışan görev, kullanıcının onayıyla Git'e kaydedilir.

## Teknolojiler

Bu listeye bir şey eklemek veya çıkarmak da kullanıcının onayına bağlıdır.

| Araç | Durum | Not |
| --- | --- | --- |
| Godot 4.8 (standart, .NET değil) | Kurulu (4.8.stable, winget) | GDScript, Compatibility görüntüleyici, yatay ekran. Komut: `godot`, `godot_console` |
| Godot Android dışa aktarma şablonları | Kurulacak | Görev 0.5'te (CD) |
| Git | Kurulu (2.51) | Ana dal: `main` |
| Java JDK 17 (Eclipse Adoptium) | Kurulu | Android derlemesi için |
| Android SDK | Kurulu | İçeriği 1.4'te kontrol edilecek |
| GitHub | Bağlı | Açık depo: https://github.com/salih-isler/FabricGame |
| GitHub Actions | Kurulu | `.github/workflows/ci.yml`: kod stili, proje açılışı, testler |
| GUT (Godot Unit Test) | Kurulu (9.7.1) | `addons/gut/`, ayar: `.gutconfig.json` |
| gdtoolkit (gdlint, gdformat) | Kurulu (4.8.0) | CI ve yerel. Yerel komut yolu: `%APPDATA%\Python\Python313\Scripts\`. Ayar: `gdlintrc` |

## Proje kuralları

- İşçi, makine, ürün ve senaryo bilgileri kodun içine yazılmaz, ayrı veri dosyalarında tutulur.
- Hesaplar (üretim, ekonomi, işçi değerleri) ekrandan bağımsız kalır.
- Önce telefon (Android), sonra bilgisayar. Dokunmatik ve fare ile çalışır. Sunucu yok, kayıt cihazda.
- Oyunun tam tasarımı ve yol haritası: `docs/design/oyun_tasarimi.md`.

## Klasör düzeni

Ayrıntı: `docs/project_structure.md`. Özet:

| Klasör | İçerik |
| --- | --- |
| `src/systems/` | Saf oyun mantığı. Ekrana dokunmaz, `ui/` `entities/` `world/` katmanlarına başvurmaz |
| `src/core/` | Global servisler, autoload'lar |
| `src/entities/`, `src/world/`, `src/ui/` | Görüntü katmanı: sahne + script birlikte |
| `src/main/` | Giriş sahnesi `main.tscn` |
| `data/` | Oyun verileri |
| `assets/` | Paylaşılan görsel, ses, font |
| `tests/` | `src/` düzenini aynalayan GUT testleri |
| `docs/` | Tasarım belgesi ve karar kayıtları |
| `addons/` | Dış eklentiler, elle düzenlenmez |
| `tools/` | Geliştirme ve CI betikleri |

Dosya ve klasör adları `snake_case` olur. Boşluk ve Türkçe karakter kullanılmaz.

## Proje skill'leri

`.claude/skills/` altında. İlgili işten önce uygulanır:

- `proje-duzeni`: yeni dosya veya klasör oluştururken, taşırken
- `yeni-ozellik`: yeni sistem, varlık veya ekran eklerken
- `gdscript-stili`: GDScript yazarken
