# Karar kaydı

Her karar: tarih, karar, neden, alternatif. En yeni en üstte.

## 2026-12-25: Kullanıcı onayı bekleyen öneriler (akışlı modda alındı)
- **Denge:** başlangıç kasası 6.000₺, kredi sınırı 10.000₺, ilk taksit 7. gün 36.000₺ (40.000₺ ile mantıklı oyuncu yorgunluk ve olaylarla bir tohumda batıyordu), hata tabanı %30, yorgunluk ve moral katsayıları `data/config/game.json`'da.
- **Hikaye:** ilk 7 günün 8 olayı ve 3 son (iflas, satış, ilk hafta bitti) tasarım belgesindeki taslağa göre yazıldı; metinler ve seçenekler öneridir.
- **Kayıt:** her sabah, kapanırken ve telefonda arka plana alınınca otomatik kayıt; oyun bitince kayıt silinir; kayıt varsa açılışta menü.
- **Görseller:** bütün çizimler geçici olarak kodla ve SVG ile yapıldı (indirme yok); gerçek çizimler görev 5.2.
- **Kod:** StringName listeleri her yerde `IdSort` ile alfabetik sıralanır (Godot'nun sort() sırası belirlenimci değil).
## 2026-12-24: Android paket adı ve imza
- **Karar:** Paket adı `com.salihisler.fabricgame`, görünen ad "Fabric Game". Test APK'ları sabit bir debug anahtarıyla imzalanır; anahtar GitHub Secrets'ta (`ANDROID_DEBUG_KEYSTORE_BASE64`), yerel kopyası `%USERPROFILE%\.fabricgame-keys\`. Yalnız arm64-v8a.
- **Neden:** Kullanıcı "Fabric Game" adını seçti; paket adı boşluk ve büyük harf içeremez. Sabit anahtarla yeni APK eskisinin üstüne kurulur.
- **Alternatif:** Her derlemede yeni anahtar (her seferinde kaldır-kur gerekir).

## 2026-12-24: Android işi 1.3'ten sonra
- **Karar:** 0.5 (CD) ve Android dışa aktarma şablonları 1.3 bittikten sonra kurulur, 1.4'te telefonda denenir.
- **Neden:** Telefonda deneyecek görünür bir şey olsun.
- **Alternatif:** Hemen kurmak, 1.8 sonrasına bırakmak.

## 2026-12-24: Veri biçimi JSON
- **Karar:** İşçi, istasyon, ürün, sipariş, olay ve eklenti verileri `data/` altında JSON dosyalarında tutulur.
- **Neden:** Godot açmadan düzenlenir, Git farkları okunur, senaryo kod değişmeden güncellenir. Doğrulamayı testler yapar.
- **Alternatif:** Godot `.tres` kaynakları (editörde form, tip güvenli, dışarıdan düzenlemesi zor).

## 2026-12-24: Akışlı çalışma modu
- **Karar:** Görevler testler ve CI yeşilse commit/push edilip özetlenir. Yalnız kontrol noktalarında ve CLAUDE.md'deki onay gerektiren durumlarda durulur.
- **Neden:** Kullanıcı tüm planın yürütülmesini ve ara bilgilendirme istedi.
- **Alternatif:** Her görevden sonra durup onay beklemek.

## 2026-12-24: Araçlar
- Godot 4.8 (standart, GDScript, Compatibility), GUT 9.7.1, gdtoolkit 4.8.0, GitHub Actions.
- Depo açık (public): https://github.com/salih-isler/FabricGame
- Kod içi adlar İngilizce, oyuncu metinleri ve belgeler Türkçe.
- Ekran yönü: sensör yatay. Temel çözünürlük 1280×720.
