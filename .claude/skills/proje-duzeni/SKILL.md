---
name: proje-duzeni
description: FabricGame projesinde yeni dosya veya klasör oluşturmadan, dosya taşımadan ya da yeniden adlandırmadan ÖNCE kullan. Her dosya türünün hangi klasöre gideceğini, adlandırma kurallarını ve katmanlar arası bağımlılık yönünü tanımlar.
---

# Proje düzeni

Kaynak belge: `docs/project_structure.md`. Bu skill onun uygulanış biçimidir. İkisi çelişirse belge geçerlidir.

## Dosya nereye gider?

Yeni bir dosya oluşturmadan önce şu tabloya bak:

| Dosya | Klasör |
| --- | --- |
| Saf hesap/kural kodu (sahne yok, ekrana dokunmaz) | `src/systems/<sistem>/` |
| Global servis, autoload (olay yolu, kayıt, ayarlar) | `src/core/` |
| Dünyada duran nesne: sahne + script | `src/entities/<nesne>/` |
| Atölye, ızgara, kamera | `src/world/` |
| Sürekli görünen arayüz | `src/ui/hud/` |
| Tam ekran (menü, gün sonu) | `src/ui/screens/<ekran>/` |
| Açılır pencere | `src/ui/dialogs/<pencere>/` |
| Tekrar kullanılan arayüz parçası | `src/ui/components/<parça>/` |
| İşçi, istasyon, ürün, olay, senaryo verisi | `data/<tür>/` |
| Birden çok yerde kullanılan görsel/ses/font | `assets/art|audio|fonts/...` |
| Sadece bir öğenin kullandığı görsel | O öğenin klasörü (colocation) |
| Birim testi | `tests/unit/` + `src/` içindeki yolun aynısı |
| Entegrasyon testi | `tests/integration/` |
| Tasarım belgesi | `docs/design/` |
| Karar kaydı | `docs/decisions/` |
| Dış eklenti | `addons/` (elle düzenlenmez) |
| CI veya geliştirme betiği | `tools/ci/` veya `tools/` |
| CI iş akışı | `.github/workflows/` |

## Adlandırma

- Dosya ve klasör adları `snake_case` olur. Boşluk, büyük harf ve Türkçe karakter kullanılmaz.
- Sahne ile scripti aynı adı taşır: `day_end_screen.tscn` + `day_end_screen.gd`.
- `class_name` ve düğüm adları `PascalCase` olur.
- Test dosyası, test edilen dosyanın adının önüne `test_` eklenerek adlandırılır.

## Bağımlılık yönü (ihlal edilmez)

- `src/systems/` → `ui/`, `entities/` ve `world/` katmanlarına **başvuramaz**. Node'a, sahneye, ekrana dokunmaz.
- `src/core/` → `ui/`, `entities/` ve `world/` katmanlarına başvuramaz.
- Görüntü katmanı sistemleri çağırır ve sinyallerini dinler. Kendisi hesap yapmaz.
- Oyun değerleri (sayı, süre, isim) koda yazılmaz, `data/` içinden okunur.

## Kontrol listesi

Her yeni dosya için:
1. Tabloda karşılığı olan klasöre mi gidiyor?
2. Adı `snake_case`, Türkçe karakter ve boşluk içermiyor mu?
3. Bağımlılık yönünü bozuyor mu?
4. Klasörde `.gitkeep` varsa ve bu ilk gerçek dosyaysa `.gitkeep`'i silmeyi kullanıcıya önerdin mi?

## Onay gerektirenler (CLAUDE.md kuralı)

- Tabloda olmayan **yeni bir üst klasör** açmak
- Mevcut dosyaları **taşımak, yeniden adlandırmak, silmek**
- `docs/project_structure.md` belgesini değiştirmek

Bu durumlarda önce ne yapılacağını ve nedenini yaz, kullanıcının onayını bekle.
