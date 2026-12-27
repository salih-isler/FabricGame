# Karar kaydı

Her karar: tarih, karar, neden, alternatif. En yeni en üstte.

## 2026-12-27: Arayüz baştan tasarlandı: atölyenin yazıhanesi
- **Karar (kullanıcı):** Menü ve pencereler daha profesyonel, ikonlu ve sıradan olmayan bir görünüme geçti; tasarım serbest bırakıldı.
- **Fikir:** Her pencere atölye yazıhanesinden bir kağıttır. Mağaza resimli katalog, sipariş teklifi koparılabilir fiş, gün sonu yazarkasa fişi, banka hesap cüzdanı, kişiler vesikalıklı form, yeni gün takvim yaprağı. Günün ilerleyişi üst çubuğun altındaki sarı çelik metreyle görünür.
- **Renk:** Mürekkep mavisi yazı ve soğuk beyaz kağıt. Her pencerenin başlığı kendi nüsha rengindedir ve üst çubuktaki ikonuyla aynıdır. Onay yeşil, red ve kayıp kırmızı kalır.
- **Kaynak:** İkonlar bu oyun için çizildi (`assets/art/ui/icons/`, tek renk SVG, kodda boyanır); ürün ve makine resimleri oyunun kendi görselleridir. Hiçbir şey indirilmedi.
- **Yapı:** Kutu ve düğme biçimleri `main_theme.tres`, renkler `UiPalette`, kodla kurulan satırlar `UiKit`.

## 2026-12-27: Gerçek dünya haritası, tam ekran
- **Karar (kullanıcı):** Dünya penceresi tam ekran; harita gerçek ülke sınırlarıyla çizilir. Türkiye altın; pazar ülkeleri açıksa yeşil, açılabiliyorsa mavi, kilitliyse gri. Pazar, haritadan ya da üstteki düğmelerden seçilir.
- **Veri:** Natural Earth 1:50m (kamu malı), sadeleştirilmiş hali `data/config/world_map.json` (yaklaşık 160 KB). Kaynak dosya repoda tutulmaz; `tools/map/build_world_map.py` ile yeniden üretilir.
- **Alternatif:** Hazır harita resmi (yakında bulanık, ülkeler tek tek boyanamaz).

## 2026-12-27: İhracat fiyatları pazarın zorluğuna göre arttı
- **Karar:** `price_factor`: Irak 1,40–1,65; Almanya 1,50–1,70; İtalya 1,55–1,75; Rusya 1,70–1,95; ABD 1,55–1,75 (öneri). Gümrük, giriş ücreti, adet ve süreler değişmedi.
- **Neden:** Yurt içi fiyatlar artınca ihracat, gümrük düştükten sonra aynı mobilyayı alan yurt içi müşterilerden iyi ödemiyordu.
- **Ölçüm (kurulu büyük fabrika, 4 tohum, günlük kâr):** ihracatsız ₺97.000; Almanya ₺122.000, İtalya ₺141.000, Rusya ₺112.000. Irak başa baş (₺37.000, ihracatsız ₺38.000).
- **Açık konu:** ABD yüksek adette ucuz ürün (sandalye, masa, raf) ister; 5. aşamada bu işler yatak odası takımının yerini aldığı için fiyatla düzelmiyor. Ürün listesi ayrıca kararlaştırılacak.

## 2026-12-27: Yurt içi siparişler %25 daha iyi öder, büyüyen fabrikaya daha çok müşteri gelir
- **Karar (kullanıcı onayladı):** Yurt içi müşterilerin `price_factor` değerleri ve elle yazılmış siparişlerin fiyatları ×1,25. Her büyüme aşaması mağazaya günde 4 müşteri ekler (`customers_per_stage`). Makine, büyütme, maaş, taksit ve ihracat fiyatları değişmedi. "İlk siparişler toptan fiyatlı (~%80)" kuralının yerini alır.
- **Neden:** Siparişler ürünü mağazadan ucuza alıp üretimi yutuyordu; büyüyen oyuncu yeni işçinin maaşını çıkaramıyordu.
- **Ölçüm (8 hafta, 12 tohum, son iki haftanın günlük kârı):** yatırımsız 12/12 ve ₺7.100; ilk haftadan büyüyen 12/12 ve ₺8.200; ilk taksitten sonra büyüyen 12/12 ve ₺9.900.
- **Alternatif:** +%40 (fazla kolay); makine -%30 ya da maaş -%20 (tek başına yetmedi).

## 2026-12-27: İlk hafta yalnız üretim ve satış; sipariş ve kartlar sonra
- **Karar (kullanıcı):** 1–7. günlerde sipariş, kart ve taksit yok. 8. günde ilk sipariş (tanıtım kartıyla), 14. güne kadar günde en fazla bir; 10. günden sonra 2–3 günde bir kart (koşula bağlı kartlar araya girebilir); 15. günden sonra üretilen teklifler. Taksitler birer hafta kaydı, tutarlar aynı. 28. günün son kartları `story_finals_enabled: false` ile kapalı.
- **Sayılar (öneri):** mağaza 7 müşteriyle açılır (4 idi), en çok 12 (10 idi). "Bir teşekkür" kartı en çok 12, "Sallanan sandalyeler" en az 13 hatalı üründe gelir.
- **Neden:** Oyuncu önce üretimi öğrensin ve büyüsün. Bu karar "hikaye kartları şimdilik kapalı" kararının yerini alır.

## 2026-12-27: Düğme renkleri anlam taşır
- **Karar:** Yeşil (`ConfirmButton`) onay ve ilerleme, kırmızı (`DangerButton`) çıkarma ve iptal, mavi seçili olan, gri-mavi sıradan işlem, soluk gri basılamayan düğmedir. Pencereler koyu lacivert-gri. "Kapat" bir şey silmediği için nötrdür.
- **Neden:** Kullanıcı isteği: sade ve anlaşılır menüler. Renkler `src/ui/theme/main_theme.tres` içinde; düğme yalnız `theme_type_variation` seçer.
- **Alternatif:** Bütün düğmelerin aynı kahverengi olduğu eski tema.

## 2026-12-27: Atama tezgah penceresinden, bazı tezgahlar iki kişilik
- **Karar:** Karaktere dokunmak atama yapmaz. Tezgaha dokununca sağda penceresi açılır; işçi oradaki kutulardan, boştakilerin üstte olduğu listeden seçilir. Kenar bantlama, döşeme ve CNC iki kişilik, diğerleri tek kişiliktir. En hızlı çalışan tam, ikinci kişi %70 katkı verir; hata olasılığı ortalamadır.
- **Neden:** Kullanıcı isteği; kapasite ve hız `data/stations`, katkı oranı `data/config/game.json` içinde.
- **Alternatif:** Önce işçiye, sonra tezgaha dokunarak atama (eski yöntem).

## 2026-12-25: Görseller 3B modellerden üretiliyor
- **Karar (kullanıcı):** Görseller daha gerçekçi olsun, fabrika gerçek bir fabrikaya benzesin.
- **Uygulama:** `tools/art/` kodla kurulan 3B modelleri Godot'nun kendi motoruyla ışık ve gölgeli olarak PNG'ye çeker (`assets/art/sprites/`, zemin dokuları `assets/art/tiles/`). İndirme ve yeni teknoloji yok; oyun 2B kalır. Çalışan kareleri maske ile kişinin gömlek, saç ve ten rengine boyanır. Arka duvarların dibine bir hücrelik raf şeridi eklendi (makine konmaz).
- **Alternatif:** Hazır görsel paketi indirmek (lisans ve stil uyumu gerekir) ya da oyunu tam 3B yapmak (telefonda daha ağır).

## 2026-12-25: Ürünleri çalışanlar taşır, tezgahlar yer değiştirir, uzun gün
- **Karar (kullanıcı):** Tezgahların ve çalışanların adı yalnız dokununca görünsün; tezgahlar yer değiştirebilsin; tezgahtan çıkan ürün kendiliğinden geçmesin, çalışanlar taşısın; bir gün gerçek zamanda 10–15 dakika sürsün; görseller daha gerçekçi olsun.
- **Uygulama:** Taşımayı önce boştaki işçiler yapar; boşta kimse yoksa tezgahın kendi işçisi götürür ve o sırada tezgahı durur. Süre mesafeye bağlı, yani yerleşim önemli. Tezgaha dokun → "Taşı" → yeşil hücre ya da başka tezgah (ikisi yer değiştirir); bedelsiz.
- **Sayılar (öneri):** dakikada 2,5 hücre yürüme, çıkışta en fazla 2 ürün, 1 oyun dakikası 1,2 sn (1× hızda gün 12 dk).

## 2026-12-25: Kapalı mağaza binası, önde satış, satış görevlisi, sade yollar
- **Karar (kullanıcı):** Mağazanın içi görünmesin; çatılı ve tabelalı kapalı bir bina olsun, satış önünde gerçekleşsin; orada çalıştırılabilecek bir kişi sonradan elde edilsin. Yollar binaların içinden geçmesin, üst üste binmesin.
- **Uygulama:** Mağaza fabrikanın önüyle aynı hizada, ana yola bakar; teşhir rafları ve kasa önündeki meydanda. Satış görevlisi (Esra) 5. günden itibaren Mağaza penceresinden işe alınır: günlük ₺900, %40 daha çok müşteri (öneri); tezgahın arkasında durur. Yollar: tek ana yol + rampadan inen kısa kamyon yolu; önce kaldırımlar, sonra asfalt çizilir. Fabrikanın yan kapısı mağazaya bakar.

## 2026-12-25: Görsel yenilik ve makine deposu
- **Karar (kullanıcı):** Fabrika daha fabrikaya benzesin: beton zemin, az pencere, bir köşede kargo bölümü; kamyon geri geri gelip siparişleri yükler. Satın alınan makineler önce sağdaki slotta (depo) bekler, sürükle-bırak ile yerleştirilir. Çalışan özellik çubukları değer kadar yeşil dolar.
- **Dış dünya ve dört duvar (kullanıcı):** Fabrika ve mağaza dört duvarlı; içerisi görünsün diye ön duvarlar alçak (kesit görünümü) ve derinlik sırasına göre çizilir. Rampada, fabrikanın mağazaya bakan yan kapısında ve mağaza girişinde boşluk var. Çevrede çimen, yollar (ana yol, mağaza sokağı, doğu yolu, kamyon yolu), kaldırımlar, evler ve ağaçlar; kamera dışarıyı da gezebilir.
- **Uygulama:** Kamyon mesai bitmeden 40 dk önce rampaya yanaşır, gün kapanınca teslim edilen siparişler kadar koli (en çok 8) depodan kamyona uçar; gün sonu raporu 2,2 sn sonra açılır. Gizli değerler korunur: çubukta kesin bilinen kısım koyu, belirsiz kısım açık yeşil.

## 2026-12-25: Perakende mağazası, banka kredisi ve uzun oyun
- **Karar (kullanıcı):** Üretilen ürünler fabrikanın yanındaki kendi mağazamızda satılır; ayrı bir taşıyıcı çalışan ürünleri elle götürür; fiyat sabit; müşteriler görünür; mağaza aynı ekranda fabrikanın yanında. Siparişler sürer (gün sonunda kargo). Kasa eksiye inmez; banka kredisi çekilir, para yetmezse otomatik acil kredi, sınır dolarsa iflas. Oyun uzun sürer: 28. gün sonu yok, oyun yalnız iflasla biter. İleride günlük hedefler gelecek.
- **Sayılar (öneri):** sandalye malzeme ₺400 / satış ₺1.500, masa ₺800 / ₺2.800. Kullanıcı "ilk başlarda kolay para kazanılmasın" dedi: mağaza günde 4 müşteriyle açılır, her 3 günde +1, en çok 10 (itibarın her 20 puanı ±1); erken yerli siparişler toptan fiyatlı (mağaza fiyatının %65–100'ü, ilk hafta siparişleri ~%80); ileri aşama müşterileri ve ihracat iyi öder. Raf 20, taşıyıcı ₺800/gün, 2 ürün/sefer, 20 dk. Kredi ₺10k/25k/50k, faiz %12, vade 10 gün, acil kredi %25, sınır aşamaya göre ₺40k–400k. Babanın borcu 10 hafta, kademeli: ₺15k, 20k, 20k, 25k, 25k, 25k, 30k, 30k, 30k, 30k (toplam ₺250k). Simülasyon: büyüme botu 6/6 tohumda 8 haftayı dar kasayla atlatır; yatırım yapmayan oyuncu krediyle güç bela döner.
- **Neden:** Kullanıcı yalnız siparişe bağlı ilerlemek istemedi; daha gerçekçi fiyatlar ve uzun süren bir ekonomi istedi.

## 2026-12-25: Hikaye kartları şimdilik kapalı, pencereler sırayla
- **Karar:** `data/config/game.json` içinde `"story_enabled": false`. Yalnız 28. günün son kartları (`final` grubu) gelir. Kendiliğinden açılan pencereler (kart, gün sonu, teklifler) `PopupQueue` ile sırayla açılır: biri kapanınca sıradaki. Kullanıcı istedi: önce oynanışa odaklanılacak, hikayeye sonra dönülecek.
- **Neden:** Kartlar ve teklifler üst üste açılıyordu; hikaye oynanışı denemeyi bölüyordu.
- **Geri almak:** `"story_enabled": true`. Hikaye testleri bu ayarı kendileri açarak çalışmaya devam eder.

## 2026-12-25: Denge değerleri onaylandı
- **Karar:** Taksitler 36k / 42k / 60k / 80k (7/14/21/28. gün); Hasan Usta hastalığı 2 gün %40 hız; 8 yeni işçi adayı (gün 8–24). Kullanıcı onayladı.
- **Neden:** 28 günlük büyüme botu eski değerlerle (50k/70k/90k) 14. günde batıyordu; yenileriyle 6/6 tohum dört haftayı bitiriyor.
- **Alternatif:** Eski taksitler ve daha güçlü ürün fiyatları.

## 2026-12-25: Google Play için AAB, Gradle derlemesi CI'da
- **Karar:** `export_presets.cfg` içinde ikinci ön ayar "Android AAB" (Gradle, AAB). Android derleme şablonu repoya konmaz; CI `--install-android-build-template` ile her derlemede kurar. `ANDROID_RELEASE_KEYSTORE_BASE64`, `_USER`, `_PASSWORD` secret'ları varsa release AAB, yoksa debug AAB üretilir. Kullanıcı onayladı.
- **Neden:** Play Store AAB ister; şablonu repoda tutmak yüzlerce dosya ve şablon güncellemelerinde elle bakım demek.
- **Alternatif:** `android/` klasörünü repoda tutmak (yerelde de AAB alınabilir, ama bakım yükü).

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
