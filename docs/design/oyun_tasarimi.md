# Fabrika oyunu: proje iskeleti

Dec 24, 2026 · @Salih

## Oyunun özü

Çapraz bakışlı (izometrik) 2D, hikayeli bir fabrika yönetim oyunu. Oyuncu borçlu bir aile atölyesini devralır, işçilerini zamanla daha iyi tanır ve işi büyütür. Hikaye seçimleri parayı, büyüme hırsı da hikayeyi etkiler.

Bir oyun gününün döngüsü:

1. Sabah: siparişleri seç, işçileri yerleştir.
2. Gün içinde: fabrikayı izle, sorunları yakala, müdahale et.
3. Akşam: para, hatalı ürün ve teslimat sonucunu gör.
4. Yatırım: işçi al, makine veya eklenti satın al.
5. Olay: bir hikaye seçimi yap, ertesi güne geç.

## İşçiler ve izleme

Başta işçi özellikleri eksik ve tahmini görünür, örneğin “Hız: 40–80” ya da “Dikkat: ?”. Eklentiler ve yöneticiler doğruluğu artırır: aralık daralır, bilinmeyenler açılır. İzlemek ek ipucu verir ama zorunlu değildir.

| Gizli değer | Ekranda nasıl anlaşılır |
| --- | --- |
| Hız | Önünde iş birikir veya erir |
| Dikkat | Hatalı ürün kutusu dolar |
| Dayanıklılık | Öğleden sonra yavaşlar, sık mola verir |
| Moral | Konuşmalar, geç gelme, surat ifadesi |
| Ekip uyumu | Yanındakilerin hızı ve hatası değişir |

Eklentiler sırayla açılır ve her birinin bedeli vardır:

| Eklenti | Kazandırdığı | Bedeli |
| --- | --- | --- |
| Not defteri | Gözlemleri kaydetme | Elle doldurmak zaman alır |
| Kart basma sistemi | Geliş ve mola saatleri | Kurulum parası |
| Ustabaşı | İşçiler hakkında rapor | Maaş, adam kayırma riski |
| Kamera | Sen yokken olanları görme | Moral düşer |
| Verim yazılımı | Sayısal değerler | Pahalı, ekip uyumunu ölçmez |

## Yönetici sınıfları

Müdür ve şef gibi yöneticiler hem fabrikayı hem işçileri etkiler. Her birinin bir güçlü yanı ve bir kusuru vardır.

| Sınıf | Fabrikaya etkisi | İşçilere etkisi |
| --- | --- | --- |
| Ustabaşı | Hatalı ürün azalır | Çıraklar gelişir |
| Vardiya şefi | Gece üretimi açılır | Düzen artar, yorgunluk da artar |
| Üretim müdürü | Darboğazlar azalır | Hız baskısı artar |
| Satış müdürü | Yeni müşteri ve ihracat teklifi | Yetişmeyecek sözler verebilir |
| İK sorumlusu | Daha iyi aday bulunur | Moral artar, maaş talebi de artar |

Her yönetici kişiliğiyle de ayırt edilir: sert ya da anlayışlı, adil ya da adam kayıran, dürüst ya da gizli iş çeviren. Bu huylar başta gizlidir ve hikaye seçimleri doğurur. Bir işçi şefliğe yükseltilebilir: iyi bir usta kötü bir şef çıkabilir.

Aynı sınıftaki iki aday aynı etkiyi vermez. Etkisinin gücü, kusuru, maaşı ve istediği yan haklar değişir. Örnek üretim müdürü adayları:

| Aday | Maaş | Yan hak isteği | Güçlü yanı | Riski |
| --- | --- | --- | --- | --- |
| Yeni mezun mühendis | Düşük | Eğitim desteği | Hızlı öğrenir, yeni fikir getirir | Ustalar ciddiye almaz |
| 25 yıllık usta | Orta | Öğle yemeği, servis | Kaliteyi yükseltir | Yeni makineye direnç gösterir |
| Büyük firmadan transfer | Yüksek | Araba, prim | Üretimi hızla artırır | Ekibi ezer, rakibe geçebilir |

Adayın özgeçmişi her şeyi söylemez, abartılı da olabilir. Gerçek etkisi birkaç günlük deneme süresinde görülür. Söz verilen yan hak verilmezse moral düşer ya da yönetici ayrılır.

### Başvurular ve CV inceleme

Beyaz yaka için fabrikaya başvurular gelir. Oyuncu CV’leri masasında inceler.

1. CV’yi oku: eğitim, eski işler, referans, maaş beklentisi.
2. Şüpheli yerleri yakala: boş yıllar, sık iş değiştirme, abartılı başarı.
3. İstersen görüşmeye çağır veya referansı ara.
4. Teklif ver: maaş ve yan haklar.
5. Aday kabul eder, pazarlık yapar veya reddeder.

Örnek: CV’de “Üretimi iki katına çıkardım” yazar. Referansı arayan oyuncu, o sırada fabrikaya yeni makine alındığını öğrenir.

Fabrika büyüyüp tanındıkça daha iyi adaylar başvurur. Beklenen adaya geç dönülürse rakip onu kapabilir.

## Büyüme ve ekonomi

Her aşama ekranda görünür bir değişiklik ve yeni bir dert getirir.

| Aşama | Açılanlar | Yeni dert |
| --- | --- | --- |
| 1. Atölye | Testere ve zımpara makinesi | Borç taksiti |
| 2. İmalathane | Depo, ikinci hat | Stok, hırsızlık |
| 3. Fabrika | Araba, kamyonet, vardiya | Teslimat gecikmesi |
| 4. Büyük fabrika | Tırlar, otomasyon | Sendika, rakipler |
| 5. Marka | Mağazalar, ihracat | İtibar, basın |

- **Gelir:** teslim edilen siparişler.
- **Gider:** maaş, malzeme, borç, bakım, nakliye.
- **Hırsı besleyenler:** yandaki kilitli depo, büyüyen rakip, kapasite yetmediği için kaçan siparişler.
- **Darboğaz zinciri:** makine alınca depo dolar, depo büyüyünce nakliye yetmez.

## Ürün ve makine gelişimi

Mobilya fabrikası küçük bir marangoz atölyesi olarak başlar; ilk ürünler yalnızca masa ve sandalyedir. Her yeni makine yeni ürün ve yeni bir hata türü getirir.

| Adım | Makine veya bölüm | Yeni ürün | Gözle görülen hata |
| --- | --- | --- | --- |
| 1 | El aletleri, tezgâh | Masa, sandalye | Sallanan ayak, eğri kesim |
| 2 | Daire testere, zımpara | Sehpa, raf | Pürüzlü yüzey, ölçü hatası |
| 3 | Kaplama ve kenar bantlama makinesi | Dolap, TV ünitesi | Kabaran kaplama |
| 4 | Döşeme bölümü, dikiş makinesi | Kanepe, koltuk | Buruşuk kumaş, yamuk dikiş |
| 5 | CNC, boya kabini | Yatak odası ve yemek odası takımı | Renk farkı, yanlış delik |

## Hikaye, seçimler ve sonlar

Başlangıç: Kayseri’de babadan borçlu bir atölye kalır, amca “sat kurtul” der. Senaryolar taslaktır, değişebilir.

Seçimlerin sonucu bazen çok sonra ortaya çıkar. Örnek: dev bir sipariş için 2 hafta gece çalışması gerekir.

- **Kabul et:** ilk tır alınır, yaşlı usta hastalanır.
- **Reddet:** işçiler bağlanır, müşteri rakibe gider.
- **Gizlice fason yaptır:** para gelir, kalite sorunu aylar sonra patlar.

Seçimler sonraki günü güçlendiren veya zayıflatan etkiler de verir. İyi etkilerin çoğunun bir bedeli olur.

| Seçim | Ertesi gün | Sonradan |
| --- | --- | --- |
| Ekibe yemek ısmarla | Moral ve hız artar | Kasadan para çıkar |
| Zorla mesai yaptır | Üretim artar | Dikkat ve moral düşer |
| Eski ustanın sözünü dinle | Hatalı ürün azalır | Gençler kırılabilir |
| Makine bakımını ertele | Para cepte kalır | Arıza riski artar |

Etkiler 1–3 gün sürer. Başta oyuncu sayıyı görmez, etkiyi işçilerin davranışından anlar.

| Son | Ne olur |
| --- | --- |
| İmparator | Dev şirket kurulur, eski ekipten kimse kalmaz |
| Babanın mirası | Orta büyüklükte, sevilen bir marka |
| Satış | Fabrika amcaya veya rakibe satılır |
| İflas | Hırs veya kötü yönetim batırır |
| Gizli son | Hem büyünür hem ekip korunur |

## Dünya haritası ve ihracat

Fabrika Kayseri’de başlar. Büyüdükçe dünya haritasında yeni pazarlar açılır: ya teklif gelir ya da oyuncu fuara gidip pazara kendisi girer.

| Pazar | Ne ister | Zorluk |
| --- | --- | --- |
| Türkiye | Uygun fiyat, hızlı teslim | Vadeli ödeme |
| Irak ve Orta Doğu | Bol adet, gösterişli model | Sınır beklemesi, tahsilat riski |
| Almanya | Kalite, belge, zamanında teslim | Sıkı denetim, ceza |
| İtalya | Tasarım, iyi malzeme | Güçlü yerli rakipler |
| Rusya | Dayanıklı ürün, büyük sipariş | Kur ve ödeme sorunları |
| ABD | Çok yüksek adet | Uzak nakliye, gümrük vergisi |

Bu özellikler oyun için sadeleştirilmiş taslaktır; yayın öncesi güncel ticaret verisiyle kontrol edilmeli. Kur değişimi, gümrük ve nakliye süresi kârı etkiler. İhracat ilk sürümde yer almaz.

## İlk sürüm ve sıradaki adımlar

İlk sürümün amacı tek soruyu sınamak: eksik bilgiyle işçi yönetmek ve doğruluğu artırmak eğlenceli mi? Kapsam: tek oda, 4 işçi, 1 üretim hattı, 7 oyun günü.

1. Hareket eden işçiler ve üretim hattı.
2. Gizli değerlerin davranışa yansıması.
3. Sipariş, para ve borç taksiti.
4. Bir eklenti (not defteri) ve 2–3 hikaye seçimi.
5. Birkaç kişiye oynatıp geri bildirim alma.

Açık kararlar:

- [ ] iPhone sürümü için Mac bulunacak mı?
- [ ] Oyun ücretli mi, reklamlı mı olacak?
- [ ] Sıfırdan kurma, hikayeden sonra serbest mod mu olacak?

## Teknik plan

Öneri: Godot 4.8 ve GDScript, Compatibility görüntüleyici. Önce telefon (ilk Android), sonra bilgisayar. Yatay ekran, dokunmatik kontrol; aynı proje bilgisayarda fare ile de çalışır. Sunucu yok, kayıt cihazda.

| Sistem | Ne yapar |
| --- | --- |
| Zaman | Gün döngüsü, hızlandırma, duraklatma |
| Üretim | İstasyonlar, iş kuyruğu, hatalı ürün |
| Çalışanlar | Gerçek değerler, görünen tahmin, moral, etkiler |
| Ekonomi | Sipariş, maaş, malzeme, borç |
| Yerleştirme | İzometrik ızgarada makine ve işçi |
| Hikaye | Olaylar, seçimler, sonlar |
| Kayıt | Oyunu kaydetme ve yükleme |

Temel kural: işçi, makine, ürün ve senaryo bilgileri kodun içine yazılmaz, ayrı veri dosyalarında tutulur. Böylece senaryolar kod değişmeden güncellenir.

Yapım aşamaları:

1. **Prototip:** basit şekillerle tek oda, 4 işçi, üretim ve para.
2. **Oynanabilir hafta:** tahmini değerler, 2–3 seçim, kayıt.
3. **Büyüme:** yeni makineler, ürünler, depo, eklentiler.
4. **Genişleme:** yöneticiler, CV, ihracat.
5. **Cila:** çizimler, ses, hikaye sonları, denge.

## İlk 7 gün (taslak)

Oyuncu ilk hafta 4 işçiyi tanır; yalnız üretir, mağazada satar ve büyür. Siparişler 8. günde, kartlar 10. günde başlar; ilk borç taksiti 14. gündedir.

| İşçi | İlk görünen | Saklı gerçek |
| --- | --- | --- |
| Hasan Usta, 62 | Yavaş | Başkalarının hatasını düzeltir, babanın sırrını bilir |
| Emre, 22 | Çok hızlı | Dikkatsiz ama iyi eğitilirse en iyisi olur |
| Fatma, 41 | Dengeli | Gizli tasarım yeteneği var |
| Murat, 30 | Çalışkan, konuşkan | Sen yokken yavaşlar, rakiple görüşür |

| Gün | Olay | Oyuncu ne öğrenir |
| --- | --- | --- |
| 1–7 | Üretim, mağaza satışı, makine ve büyüme | İşçi yerleştirme, para yönetimi |
| 8 | İlk sipariş (14. güne kadar günde en fazla bir) | Teslim tarihi ve itibar |
| 10 | Kafeden teşekkür ya da sallanan sandalyeler | Hata kaynağını bulma |
| 12 | Amca “sat kurtul” teklifini getirir | İlk hikaye seçimi |
| 14 | İlk taksit; defterde açıklanamayan bir ödeme çıkar | Merak |
| 16 | Acil 12 masa siparişi | Mesai seçimi ve ertesi gün etkisi |
| 20 | Testere arızalanır: tamir mi, yenisi mi? | Para yönetimi |
| 23 | Not defteri ve kart basma sistemi hatırlatılır | Bilgi doğruluğunu artırma |

# Claude Code yol haritası

Görevler sırayla verilir; her seferinde tek görev, oyunda denenmeden sonrakine geçilmez. Aşama 0–2 ilk oynanabilir haftayı çıkarır. Sonraki aşamalar, o hafta denendikten sonra daha küçük parçalara bölünür.

## Çalışma kuralları

1. Proje klasöründe bir `CLAUDE.md` tut: oyunun özeti, Godot sürümü, klasör düzeni, kurallar.
2. Her görevde önce plan iste, planı onayla, sonra kod yazdır.
3. Görev bitince oyunu kendin çalıştır ve “Biter” şartını kontrol et.
4. Çalışan her görevden sonra Git’e kaydet.
5. Veriler ayrı dosyalarda, hesaplar ekrandan bağımsız kalsın.

Görev verme kalıbı:

```
CLAUDE.md dosyasını oku. Görev 1.3'ü yap.
Yalnızca bu görevin kapsamında kal.
Önce planını yaz, onayımdan sonra kodla.
Bitince nasıl deneyeceğimi adım adım anlat.
```

## Aşama 0: Hazırlık

- [x] **0.1** Godot 4.8 projesi (yatay ekran, Compatibility), klasör düzeni ve Git. Biter: boş oyun açılıyor.
- [x] **0.2** `CLAUDE.md` yazımı. Biter: oyunun özeti ve kurallar dosyada.
- [x] **0.3** İzometrik ızgara ve kamera (parmakla ve fareyle kaydırma, yakınlaştırma). Biter: boş atölye zemini geziliyor.
- [x] **0.4** CI: GitHub Actions ile kod stili (gdlint, gdformat), proje açılış kontrolü ve GUT testleri (veri dosyası kontrolü dahil). Ön şart: GitHub deposu. Biter: push sonrası GitHub'da üç iş de yeşil, bozuk bir test kırmızı yapıyor.
- [ ] **0.5** CD: testler geçince Android APK otomatik derleniyor; sürüm etiketi (tag) atınca APK GitHub Releases'a yükleniyor. İmza anahtarı GitHub Secrets'ta, depoda değil. `export_presets.cfg` depoya alınır (şifreler `export_credentials.cfg`'de kalır). Biter: GitHub'dan indirilen APK telefona kuruluyor ve açılıyor. (Karar: 1.3'ten sonra yapılır.)

## Aşama 1: Çekirdek prototip

- [x] **1.1** Gün döngüsü, duraklatma, hızlandırma. Biter: saat ilerliyor, gün sonu ekranı geliyor.
- [x] **1.2** Veri dosyaları: işçi, istasyon, ürün. Biter: dosyadaki değer değişince oyun da değişiyor.
- [x] **1.3** Dört istasyon: kesim, zımpara, montaj, boya. Biter: kutu şeklindeki istasyonlar zeminde duruyor.
- [ ] **1.4** İş akışı ve kuyruklar. Biter: bir sandalye dört istasyondan geçiyor. Gerçek bir Android telefonda da denendi.
- [x] **1.5** 4 işçiyi istasyonlara atama. Biter: işçi yer değiştirince üretim süresi değişiyor.
- [x] **1.6** Hız ve dikkat hesabı. Biter: dikkatsiz işçi daha çok hatalı ürün çıkarıyor.
- [x] **1.7** Sipariş, teslimat, para, maaş. Biter: gün sonunda gelir ve gider görünüyor.
- [x] **1.8** Borç taksiti ve kaybetme. Biter: 7. gün ödenemezse oyun bitiyor.

## Aşama 2: Oynanabilir hafta

- [x] **2.1** Tahmini değerler (aralık ve “?”). Biter: oyuncu gerçek sayıyı göremiyor.
- [x] **2.2** Dayanıklılık ve moral. Biter: yorgun veya mutsuz işçi yavaşlıyor.
- [x] **2.3** Not defteri ve kart basma sistemi. Biter: satın alınca tahmin aralığı daralıyor.
- [x] **2.4** Çalışma, mola ve hata animasyonları. Biter: durum ekrandan anlaşılıyor.
- [x] **2.5** Olay ve seçim penceresi, veri dosyasından. Biter: yeni olay kodsuz eklenebiliyor.
- [x] **2.6** Güçlendirme ve zayıflatma etkileri. Biter: seçim ertesi günü değiştiriyor, süresi dolunca bitiyor.
- [x] **2.7** Kayıt ve yükleme. Biter: oyun kapanıp açılınca kaldığı yerden sürüyor.
- [ ] **2.8** 3–5 kişiyle deneme. Biter: notlar alındı; devam, düzeltme veya değiştirme kararı verildi.

## Aşama 3: Büyüme

- [x] **3.1** Mağaza ve makine yerleştirme. Biter: makine alınıp ızgaraya konuyor.
- [x] **3.2** Yeni ürünler ve makineler (sehpa, dolap, kanepe). Biter: her biri veri dosyasıyla ekleniyor.
- [x] **3.3** Depo ve stok. Biter: depo dolunca üretim duruyor.
- [x] **3.4** Araç ve teslimat. Biter: araç yetmezse sipariş gecikiyor.
- [x] **3.5** Atölyeyi genişletme. Biter: yeni alan satın alınıyor.

## Aşama 4: Yöneticiler ve ihracat

- [x] **4.1** Yönetici sınıfları ve etkileri. Biter: ustabaşı hatayı azaltıyor.
- [x] **4.2** Başvuru, CV, referans, teklif. Biter: bir aday işe alınabiliyor.
- [x] **4.3** Maaş ve yan hak sözleri. Biter: tutulmayan söz morali düşürüyor.
- [x] **4.4** Dünya haritası ve pazarlar. Biter: bir ülkeye satış yapılıyor.
- [x] **4.5** Kur, gümrük, nakliye süresi. Biter: kârı etkiliyor.

## Aşama 5: Yayına hazırlık

- [x] **5.1** Hikaye bölümleri ve sonlar. Biter: her sona ulaşılabiliyor.
- [x] **5.2** Çizimler ve arayüz. Biter: geçici kutular kalmadı.
- [x] **5.3** Ses ve müzik. Biter: ses ayarı çalışıyor.
- [x] **5.4** Öğretici bölüm. Biter: yeni oyuncu yardımsız ilk günü bitiriyor.
- [x] **5.5** Denge ve hata ayıklama. Biter: baştan sona oynanabiliyor.
- [x] **5.6** Google Play hesabı, kapalı test ve mağaza sayfası; CD'ye Google Play kapalı test kanalına otomatik yükleme eklenir; ardından bilgisayar ve iPhone sürümü. Biter: oyun mağazadan indiriliyor.
