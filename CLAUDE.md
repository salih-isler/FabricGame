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

1. Her seferinde tek görev yapılır. Görev numaraları `Fabrika oyunu proje iskeleti.md` dosyasındaki yol haritasından gelir.
2. Önce plan yazılır, kullanıcı onaylar, ondan sonra kod yazılır.
3. Görev bitince nasıl deneneceği adım adım anlatılır.
4. Kullanıcı oyunda deneyip "Biter" şartını doğrulamadan sonraki göreve geçilmez.
5. Çalışan görev, kullanıcının onayıyla Git'e kaydedilir.

## Teknolojiler

Bu listeye bir şey eklemek veya çıkarmak da kullanıcının onayına bağlıdır.

| Araç | Durum | Not |
| --- | --- | --- |
| Godot 4.8 (standart, .NET değil) | Kurulu (4.8.stable, winget) | GDScript, Compatibility görüntüleyici, yatay ekran. Komut: `godot`, `godot_console` |
| Godot Android dışa aktarma şablonları | Kurulacak | Görev 1.4'ten önce |
| Git | Kurulu (2.51) | Ana dal: `main` |
| Java JDK 17 (Eclipse Adoptium) | Kurulu | Android derlemesi için |
| Android SDK | Kurulu | İçeriği 1.4'te kontrol edilecek |
| GitHub | Karar bekliyor | Uzak depo bağlanmadı |

## Proje kuralları

- İşçi, makine, ürün ve senaryo bilgileri kodun içine yazılmaz, ayrı veri dosyalarında tutulur.
- Hesaplar (üretim, ekonomi, işçi değerleri) ekrandan bağımsız kalır.
- Önce telefon (Android), sonra bilgisayar. Dokunmatik ve fare ile çalışır. Sunucu yok, kayıt cihazda.
- Oyunun tam tasarımı ve yol haritası: `Fabrika oyunu proje iskeleti.md`.
