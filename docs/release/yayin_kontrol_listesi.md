# Yayın kontrol listesi (görev 5.6)

Bu liste Fabric Game'i Google Play'e çıkarmak için gerekenleri toplar. **[Hazır]** işaretli
maddeler projede yapılmıştır; **[Sen]** işaretliler senin hesabın, kararın ya da telefonun
gerektirir. CLAUDE.md kuralı gereği Claude bunları tek başına yapmaz.

## 1. Kod ve içerik

- [x] **[Hazır]** Uzun süren oyun: fabrika + yandaki perakende mağaza, siparişler ve kargo, banka
      kredisi; oyun yalnız iflasla biter. Hikaye kartları şimdilik kapalı (açılış mektubu var).
- [x] **[Hazır]** Öğretici (atlanabilir), ayarlar (ses düzeyleri), ses ve müzik.
- [x] **[Hazır]** 309 otomatik test; 6 tohumda 8 haftalık denge simülasyonu geçiyor.
- [x] **[Hazır]** Kayıt sistemi: otomatik kayıt, "Devam et".
- [ ] **[Sen]** Oyunu baştan sona bir kez oynayıp (görev 2.8) zorluk ve metinleri onayla.
      Denge sayıları onaylandı (bölüm 5); oyuncu denemesi yine de değiştirebilir.

## 2. Android derlemesi

- [x] **[Hazır]** CI her `main` itmesinde imzalı debug APK üretiyor (Actions → son çalışma →
      `fabric-game-apk`).
- [ ] **[Sen]** GitHub'a gizli anahtarı ekle: Settings → Secrets and variables → Actions →
      New repository secret
      - Ad: `ANDROID_DEBUG_KEYSTORE_BASE64`
      - Değer: `C:\Users\salih\.fabricgame-keys\fabricgame-debug.keystore.base64.txt` içeriği
      - Eklenmezse CI her seferinde geçici anahtar üretir; telefondaki APK güncellenemez,
        silip yeniden kurmak gerekir.
- [ ] **[Sen]** APK'yı telefona kur, dokunma, yatay ekran ve performansı dene (görev 0.5 ve 1.4).
- [ ] **[Sen]** İlk sürüm etiketi: `git tag v0.1.0` ve `git push origin v0.1.0`. CI APK'lı bir
      GitHub Release (ön sürüm) oluşturur.

## 3. Google Play için gerekenler (karar bekliyor)

Play Store **AAB** (Android App Bundle) ve **kalıcı yükleme anahtarı** ister. İkisi de kalıcı
kararlardır ve indirme gerektirir, bu yüzden hazırlanmadı:

- [ ] **[Sen]** Google Play Console geliştirici hesabı (tek seferlik 25 $).
- [ ] **[Sen]** Yayın (release) anahtarı: debug anahtarından ayrı, kaybedilirse uygulama bir daha
      güncellenemez. Play App Signing kullanılması önerilir (Google asıl anahtarı saklar, sen
      yalnız yükleme anahtarını tutarsın).
- [x] **[Hazır]** AAB: CI'daki "Android AAB (Google Play)" işi Gradle ile AAB üretir (Actions →
      `fabric-game-aab-debug` ya da `fabric-game-aab-release`). Android derleme şablonu CI'da kurulur.
- [ ] **[Sen]** Release AAB için yükleme anahtarını oluşturup GitHub'a üç secret ekle:
      `ANDROID_RELEASE_KEYSTORE_BASE64` (keystore dosyasının base64'ü),
      `ANDROID_RELEASE_KEYSTORE_USER` (alias), `ANDROID_RELEASE_KEYSTORE_PASSWORD`.
      Örnek: `keytool -genkeypair -keystore fabricgame-upload.keystore -alias upload -keyalg RSA -keysize 2048 -validity 10000`
      Bu dosyayı ve şifreyi kaybetme; yedekle.
- [ ] **[Sen]** Hedef API düzeyi: Play'in o yılki asgari `targetSdk` şartını kontrol et;
      Godot 4.8 şablonunun varsayılanı genelde güncel şarta uyar.

## 4. Mağaza kaydı

- [x] **[Hazır]** Mağaza metinleri: [magaza_metni.md](magaza_metni.md) (Türkçe ve İngilizce).
- [x] **[Hazır]** Gizlilik politikası: [gizlilik_politikasi.md](gizlilik_politikasi.md). Oyun veri
      toplamaz, internet izni yoktur.
- [x] **[Hazır]** Görseller ([gorseller/](gorseller/)):
      - `icon_512.png`: 512×512 uygulama simgesi
      - `feature_graphic_1024x500.png`: tanıtım görseli
      - `ekran_1_atolye.png`, `ekran_2_mektup.png`, `ekran_3_kamyon.png`: 1920×1080 ekran
        görüntüleri
      - Yeniden üretmek için: `tools/screenshot/capture.gd` ve `store_assets.gd` (kullanımı
        dosyaların başında)
- [ ] **[Sen]** Gizlilik politikasını herkese açık bir adreste yayımla (ör. GitHub Pages ya da
      repodaki dosyanın bağlantısı) ve Play Console'a gir.
- [ ] **[Sen]** İçerik derecelendirme anketi: şiddet, kumar, kullanıcı etkileşimi yok. Beklenen
      sonuç: herkes için (PEGI 3 / USK 0).
- [ ] **[Sen]** Veri güvenliği formu: "Veri toplanmıyor, paylaşılmıyor."
- [ ] **[Sen]** Kategori: Oyun → Simülasyon. Reklam: yok. Uygulama içi satın alma: yok.

## 5. Denge değerleri (onaylandı, 2026-12-25)

Bunlar `data/config/game.json` ve veri dosyalarındadır; oynayınca değiştirmek kolaydır.

| Değer | Karar | Neden |
|---|---|---|
| Taksitler (7/14/21/28. gün) | 36k / 42k / 60k / 80k | Önceki 50k/70k/90k ile dikkatli oynayan bot bile 14. günde batıyordu |
| Hasan Usta hastalığı | 2 gün, hız %40 | %5 hızda hat tamamen duruyordu |
| Yeni işçi adayları | 8 kişi (gün 8–24) | Büyüyen oyuncu 2. haftadan sonra eleman bulamıyordu |
| Gizli son ve İmparator için aşama (öneri) | 3 (önceden 4) | 4. aşamaya 28 günde ulaşılamıyordu; şimdi iyi oynayan bot 6 tohumun 2'sinde gizli sona ulaşıyor |
| Gün uzunluğu | 0,4 sn/oyun dakikası (1× hızda bir gün 4 dk) | Telefonda kısa oturumlar |
| Başlangıç parası / kredi | ₺6.000 / ₺10.000 | İlk hafta gergin ama geçilebilir |

Simülasyonun sonucu (bilgili diziliş: Emre montajda, Hasan Usta boyada): 6 tohumun 6'sı
28. günü bitiriyor; 2'si 3. aşamaya çıkıp gizli sona ulaşıyor, 4'ü "Babanın mirası". İşçileri rastgele dizen oyuncu zorlanıyor; oyunun
"insanları tanı" fikri bu.
