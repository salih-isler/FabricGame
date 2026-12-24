---
name: yeni-ozellik
description: FabricGame'e yeni bir oyun sistemi (zaman, üretim, ekonomi...), dünya nesnesi (işçi, istasyon, makine) veya arayüz ekranı eklerken kullan. Mantık, görüntü, veri ve testin hangi sırayla ve hangi klasörlere yazılacağını adım adım tanımlar.
---

# Yeni özellik ekleme

Önce `proje-duzeni` ve `gdscript-stili` skill'lerini uygula. Bu skill onların üzerine iş akışını ekler.

## 0. Plan (kod yazmadan önce)

CLAUDE.md kuralı gereği önce kullanıcıya şunları içeren bir plan yazılır:
- Hangi yol haritası görevi (örnek: 1.5)
- Oluşturulacak ve değiştirilecek dosyaların tam yolları
- Eklenecek veri alanları
- "Biter" şartının nasıl doğrulanacağı

Onay gelmeden 1. adıma geçilmez.

## 1. Veri (gerekiyorsa)

`data/<tür>/` altına veri dosyası eklenir. Kod içinde sabit sayı veya isim bulunmaz.
Veri yapısına yeni bir alan eklemek kalıcı bir değişikliktir ve onay gerektirir.

## 2. Mantık: `src/systems/<sistem>/`

- `RefCounted` veya `Resource` tabanlıdır, Node değildir. Sahne gerektirmez.
- Girdiyi parametre olarak alır, sonucu döndürür veya sinyal yayar.
- `ui/`, `entities/` ve `world/` katmanlarına başvurmaz.
- Rastgelelik gerekiyorsa dışarıdan verilen bir `RandomNumberGenerator` kullanır. Böylece testte tohum (seed) sabitlenebilir.

## 3. Test: `tests/unit/systems/<sistem>/test_<dosya>.gd`

- Mantık kodu yazıldığında testi de yazılır.
- En az şunlar test edilir: normal durum, sınır değeri ve hatalı girdi.
- Test aracı GUT'tur. Test sınıfı `extends GutTest` ile başlar.

## 4. Görüntü

| Ne ekleniyor | Klasör | Dosyalar |
| --- | --- | --- |
| Dünya nesnesi | `src/entities/<ad>/` | `<ad>.tscn`, `<ad>.gd` |
| Ekran | `src/ui/screens/<ad>/` | `<ad>_screen.tscn`, `<ad>_screen.gd` |
| Pencere | `src/ui/dialogs/<ad>/` | `<ad>_dialog.tscn`, `<ad>_dialog.gd` |
| HUD parçası | `src/ui/hud/` | `<ad>.tscn`, `<ad>.gd` |

- Görüntü scripti sistemi çağırır ve sinyallerine bağlanır. Hesap yapmaz.
- Dokunmatik ve fare birlikte düşünülür. Proje fare ile dokunma taklidini açık tutar, giriş kodu dokunma olaylarıyla yazılır.
- Yatay ekran ve 1280×720 temel çözünürlük göz önünde tutulur. Arayüz `anchor` ve `container` ile yerleşir, sabit piksel konumu kullanılmaz.

## 5. Bağlama

- Sistemlerin birbirine haber vermesi gerekiyorsa `src/core/` altındaki olay yolu (event bus) kullanılır.
- Yeni bir autoload eklemek proje ayarını değiştirir ve **onay gerektirir.**

## 6. Doğrulama

```sh
godot_console --headless --path . --import      # proje hatasız açılıyor mu
godot_console --headless --path . --quit-after 60
```

Testler ve kod stili (push etmeden önce):
```sh
godot_console --headless --path . -s addons/gut/gut_cmdln.gd
%APPDATA%\Python\Python313\Scripts\gdformat.exe --check src tests
%APPDATA%\Python\Python313\Scripts\gdlint.exe src tests
```

Son olarak kullanıcıya "Biter" şartını nasıl deneyeceği adım adım yazılır.

## 7. Kayıt

Kullanıcı denedikten ve onayladıktan sonra commit atılır. Mesaj biçimi: `<görev no>: <kısa açıklama>`, örnek: `1.5: Isciler istasyonlara atanabiliyor`. Push için de onay alınır.
