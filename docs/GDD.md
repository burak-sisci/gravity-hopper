# GRAVITY HOPPER — Oyun Tasarım Belgesi (GDD)

> Son güncelleme: 2026-12-15 (stüdyo giriş ekranı, M6-13; uygulama ikonu: kullanıcının tasarımı, M6-06) · 2026-11-30 (çöküş duvarı dengesi uygulandı, M6-12; uygulama ikonu ve açılış rengi, M6-06) · 2026-11-23 (kullanıcı kararları: çöküş duvarı dengesi D-13, stüdyo BES Stüdyo ve paket adı; stüdyo giriş ekranı planlandı) · Sürüm 0.1 (ön prodüksiyon)
> Bu belge *ne* yaptığımızı anlatır. **Sayısal değerlerin hepsi başlangıç değeridir**; ayar paneliyle oynanarak kesinleşir ve buraya işlenir.
> Teknik karşılıklar → `architecture.md`. Sıra → `roadmap.md`.

---

## 1. Künye

| | |
| --- | --- |
| **Ad** | GRAVITY HOPPER |
| **Yapımcı** | BES Stüdyo |
| **Tür** | Hibrit-casual refleks kaçış (sonsuz tırmanış + kalıcı ilerleme) |
| **Platform** | Android (Google Play), ileride web |
| **Ekran** | Dikey, tek elle |
| **Kontrol** | Tek dokunuş |
| **Diller** | Türkçe, İngilizce |
| **Hedef kitle** | Kısa oturumlarda refleks oyunu oynayan geniş kitle (13+) |
| **Tur süresi hedefi** | Ortanca 45–90 sn |
| **Fiyat modeli** | Ücretsiz; oyuncunun isteğiyle izlenen ödüllü reklam (M7) |

**Tek cümlelik vaat:** *Çöken bir dijital dünyada müziğin ritmiyle duvardan duvara yerçekimini çevir, kıl payı kaç ve Büyük Depolama Birimi'ne tırman.*

## 2. Tasarım sütunları

Her tasarım kararı bu dört sütuna göre tartılır:

1. **Tek dokunuş, sonsuz ustalık.** 10 saniyede öğrenilir, haftalarca ustalaşılır.
2. **Her ölüm benim hatam.** Adaletsiz hissettiren her şey hatadır.
3. **Dünya müzikle akar.** Engeller, renk ve hız müziğin parçasıdır.
4. **Her tur bir şey kazandırır.** Ölüm bile ilerlemedir (Glimmer, rekor, açılan sektör).

## 3. Hikâye ve ortam

- **Sen:** Çökmekte olan dijital bir dünyada kalan son **Enerji Çekirdeği**'sin (Core).
- **Tehdit:** Veriler aşağıdan yukarıya doğru yok oluyor: **Çöküş**.
- **Hedef:** Yukarıdaki **Büyük Depolama Birimi**'ne (The Great Storage) ulaşmak.
- **Anlatım:** Hikâye metinle değil, dünyayla anlatılır: sektör adları, renkler, peşindeki glitch duvarı ve finaldeki varış anı.

## 4. Kontroller

- **Ekrana herhangi bir yere dokun → yerçekimi diğer duvara döner.** Başka kontrol yok.
- Çevirme yalnızca bir duvara tutunurken yapılabilir. Oyuncuyu kollayan iki kural var:
  - Havadayken yapılan dokunuş kaybolmaz; duvara değince uygulanır (dokunma tamponu).
  - Duvar boşluğuna girdikten hemen sonra da çevirme yapılabilir (coyote süresi, 0,1 sn; M2-11).
- Duraklatma düğmesi sağ üstte. Ona dokunmak çevirme sayılmaz.

## 5. Çekirdek döngü

```
  ┌────────────── TUR (45–90 sn) ──────────────┐
  │ Başla → Tırman → Engellerden kaç           │
  │        → Glimmer topla → Kıl payı kombo    │
  │        → Sektör geç → … → Öl               │
  └───────────────────────┬────────────────────┘
                          ▼
  Sonuç ekranı: yükseklik · rekor · "rekora X m" · kazanılan Glimmer
                          │
         ┌────────────────┴────────────────┐
         ▼                                 ▼
  Tekrar (tek dokunuş, < 0,5 sn)    Yükseltmeler / İzler
         │                                 │
         └──────────────◄──────────────────┘
```

**Meta döngü:** Glimmer → yükseltmeler → daha uzağa tırmanma → yeni sektörler (renk, hız, engel) → kontrol noktaları → Büyük Depolama Birimi → Taşma (sonsuz).

## 6. Dünya ve tehlikeler

Karakter iki dikey duvar arasındaki bir koridorda **yukarı** tırmanır ve her zaman bir duvara doğru çekilir.

| Tehlike | Davranış | İlk sektör |
| --- | --- | --- |
| **Diken** | Duvara yapışık, sabit. Olduğun duvarda diken varsa diğer duvara geç. | S1 |
| **Duvar boşluğu** | Duvarda açıklık; tutunduğun duvar biterse koridordan düşersin. | S2 |
| **Veri bloğu** | Koridorun ortasında süzülen blok; geçiş yolunu keser. | S2 |
| **Lazer kapısı** | Vuruşa göre açılıp kapanan yatay lazer: duvardan uzanan ışın her vuruşta yanar, yarım vuruşta söner. İki duvardan kısa ışınlar ortada bir açıklık bırakır; oradan ancak tam zamanlanmış bir çevirmeyle, havadayken geçilir. Yarım vuruşta yanan ışın aldatıcıdır: geçerken kapalıdır. Sönükken ince bir ray kalır; yanmadan hemen önce ray kalınlaşıp parlar (uyarı ışıması). | S3 |
| **Dönen şekil** | Koridorun ortasında vuruş temposunda dönen, uçları sivri kırmızı çubuk. Her vuruşun ilk yarısında durur, ikinci yarısında çeyrek tur döner ve tam vuruşta yeni yerine oturur. Ortasında beyazımsı bir çekirdek çizgisi vardır. | S4 |
| **Hareketli blok** | Duvarlar arasında ritimle gidip gelen veri bloğu: her vuruşta bir duvara varır, durmadan geri döner. Gideceği yol sönük kırmızı bir bantla görünür. | S4 |

**Şekil dili (erişilebilirlik):**

- Tehlike = sivri ve köşeli.
- Toplanabilir = yuvarlak.
- Oyuncu = elmas.

Renk körü bir oyuncu da **yalnızca şekle bakarak** oynayabilmelidir.

## 7. Ölüm, kalkan ve diriliş

- **Tek çarpmada ölüm.** Can ya da kalp sistemi yok.
- **Ölüm nedenleri:** tehlikeye çarpma, duvar boşluğundan düşme, çöküş duvarına yakalanma.
- **Kalkan:** Tek bir darbeyi emer. Ardından 1 sn dokunulmazlık gelir ve çöküş duvarı biraz yaklaşır.
- **Diriliş** (tur başına en fazla 1 ücretsiz + 1 reklamlı):
  - Yakındaki tehlikeler temizlenir: oyuncunun önündeki ≈ 2,5 sn'lik yol ve hemen altı (3 m).
  - Çöküş duvarı geri itilir (en az 20 m).
  - 2 sn dokunulmazlık verilir.
  - Müzik kaldığı yerden devam eder: ölümde oyun saati durur, diriliş tam ölünen yerden sürer.
  - Ücretsiz diriliş İkinci Şans yükseltmesiyle gelir (M4-07). Hak varken ölünce sonuç ekranı "İKİNCİ ŞANS" teklifini gösterir: **Dirilt** turu kaldığı yerden sürdürür, **Vazgeç** turu bitirir (M5-03). Teklif açıkken Tekrar ya da Menü seçilirse tur biter, kazanılan Glimmer kaybolmaz.

## 8. Puanlama

- **Skor = tırmanılan yükseklik (metre).** Tek, anlaşılır, karşılaştırılabilir bir sayı. Arayüzdeki gösterim: `1045 m`.
- **Rekor çizgisi:** Oyun dünyasında, kişisel rekorun yüksekliğinde parlayan yatay bir çizgi. Oyuncu yaklaştıkça heyecan artar.
  - **M3-14:** Sarı neon çizgi koridoru duvardan duvara geçer. Uzaktayken ince ve soluk; son 40 m'de kalınlaşıp parlar ve müziğin vuruşunda beyaza çakar. Oyuncu çizgiye varınca beyaz parlayıp söner (rekor kırıldı). Rekor kalıcıdır (M4-02): oyun kapanıp açılınca çizgi ilk turda yerindedir. İlk turda çizgi yoktur. Kontrol noktasından rekorun üstünde başlanırsa çizgi görünmez. Çizgi tehlikelerin altında çizilir, onları örtmez.
- **Sonuç ekranı:** "YENİ REKOR!" ya da "Rekora 120 m kaldı!"
- Kıl payı ve kombolar **skoru değil Glimmer'ı** artırır (skor sade kalsın).
- Kontrol noktasından başlanan turlarda skor mutlak yükseklikten sayılır (Sektör 3'ten başlayan oyuncu 1750 m'den başlar).

## 9. Glimmer ekonomisi

### 9.1 Kaynaklar

| Kaynak | Değer (başlangıç) |
| --- | --- |
| Glimmer parçacığı | 1 (kombo çarpanıyla artar; M4-16: çok sık, her biri +1) |
| Kombo çarpanı | Zincirde 3 kıl payı → ×2, 6 kıl payı → ×3 |
| Sektör tamamlama bonusu | 10 × sektör numarası (M4-14) |
| Glimmer Çarpanı yükseltmesi | +%10 / seviye |
| Ödüllü reklam (M7) | Tur sonu kazancı ×2 |
| Reklam serisi (M7, D-03) | n. reklam: T × 2^(min(n, 5) − 1); T = son 5 turun ortalama kazancının %5'i (en az 2). Günde en çok 10 reklam; §21 |

Glimmer'lar **sık** ve **riskli yollarda dizi** halindedir: S1'de saniyede ≈ 1, zor parçalarda vuruş başına daha yoğun (kullanıcı kararı, M4-16). Her parçadaki dizi tek bir adil yolda birlikte toplanabilir ve tehlike çizimine binmez (doğrulayıcı); cesaret ödüllendirilir. Ölçülen: 39 parçada 203 Glimmer.

### 9.2 Harcama yerleri

Yükseltmeler (§10) ve kozmetik izler (§11).

### 9.3 Tempo hedefleri

- İlk yükseltme **2.–3. turda** alınabilmeli.
- Tüm yükseltmeleri tamamlamak düzenli oynayan biri için **yaklaşık 2 hafta** sürmeli (toplam ≈ 26.000 Glimmer; M4-16).
- Tur başına ortalama kazanç başta 30–60, orta aşamada 100–200 Glimmer.
- **Ölçülen (M4-16, ekonomi benzetimi, architecture.md §13.1):** düzenli oyuncu (günde 20 dk) ilk yükseltmeyi 3. turda alır; tur başı kazanç 1. gün 35, 6.–8. gün 140; bütün yükseltmeler 13 günde. Hedefler kalıcı testte; fiyat ya da değer değişince tempo yeniden ölçülür.

## 10. Kalıcı yükseltmeler

Maliyet formülü: `taban × 2^(seviye-1)`. Fiyatlar ve etkiler oyunda `data/upgrades/*.tres` dosyalarında (M4-03); satın alma mağaza ekranından (M5-04).

| Yükseltme | Etki | Seviye | Maliyetler (başlangıç) |
| --- | --- | --- | --- |
| **Mıknatıs** | Glimmer çekim menzili, toplama alanının ötesine: 90 / 130 / 170 / 210 / 250 px (1,8–5 m). Menzile giren Glimmer hızlanarak oyuncuya akar | 5 | 40 · 80 · 160 · 320 · 640 (M4-16: ilk yükseltme 3. turda) |
| **Kalkan** | Sv1: tura kalkanla başla. Sv2–5: kırılan kalkan, kırıldığı yerden 1500 / 1200 / 900 / 600 m tırmanınca yenilenir | 5 | 180 · 360 · 720 · 1440 · 2880 |
| **Başlangıç Sıçraması** | Tur başında dokunulmaz sıçrama, yoldaki Glimmer'ları toplar: 100 / 200 / 300 / 400 / 500 m (ek yol müziğin vuruşuna yuvarlanır; inişte 1 sn dokunulmazlık) | 5 | 140 · 280 · 560 · 1120 · 2240 |
| **Glimmer Çarpanı** | Tur sonu kazancı (toplanan Glimmer + sektör bonusu) +%10 / +%20 / … / +%50, en yakın tam sayıya yuvarlanır | 5 | 260 · 520 · 1040 · 2080 · 4160 |
| **İkinci Şans** | Her turda bir kez ücretsiz diriliş | 1 | 7000 |

**Bilerek olmayan yükseltme: Maksimum Hız.** Hız oyunun zorluk eğrisinin ve müziğin parçasıdır; satın alınamaz (bkz. §13).

**Günlük meydan okumada** oynanışı etkileyen tüm yükseltmeler kapalıdır; yalnızca kozmetik izler geçerlidir.

## 11. Kozmetik izler

- Çekirdeğin arkasında bıraktığı neon iz. Görsel tatmin ve paylaşılabilirlik için.
- **Satın alınanlar** (300–3000 Glimmer): renk geçişleri, kalınlık, parlama ve boy.
  - M4-08: Ayaz 300, Ametist 600, Altın 1000, Plazma 1800, Kuyruklu Yıldız 3000. Fiyat arttıkça iz kalınlaşır ve uzar; pahalı izlerde renk geçişi üç durakludur.
  - Satın almak kuşandırmaz; kuşanılan iz sonraki turda görünür. Varsayılan iz (Neon) sektörün rengini izler, ötekiler her sektörde kendi rengindedir.
  - Renkler tehlike kırmızısından ve Glimmer yeşilinden uzak durur.
  - Her iz bir bakışta tanınır (kullanıcı geri bildirimi, 2026-10-22): izlerin başı ayrı renk ailesindedir: Ayaz buz beyazı, Ametist koyu mor, Altın limon sarısı, Plazma pembe → mor, Kuyruklu Yıldız mavi, Kıl Payı koyu turuncu, Büyük Depo camgöbeği → mor → pembe. Neon (varsayılan) sektör renginin pastel hâlidir, ötekiler doygundur; böylece hiçbir iz bir sektörün Neon iziyle karışmaz. Yeni sektör paleti de bu ayrımı korur (test).
- **Başarımla açılanlar** (satın alınamaz, statü göstergesi):
  - "Büyük Depolama Birimi'ne ulaş"
  - "Toplam 500 kıl payı"
  - "7 gün üst üste günlük meydan okuma" (M7-03): Günlük Seri izi, beyaz → misket limonu
  - M4-08: Kıl Payı izi (koyu turuncu) 500. kıl payının yapıldığı turun sonunda, Büyük Depo izi (camgöbeği → mor → pembe, en kalın ve en uzun) Büyük Depoya varınca açılır.
- Oyuncunun kendi rengi (**beyaz çekirdek**) değişmez. Kozmetik olan yalnızca izdir; böylece okunabilirlik bozulmaz.

## 12. Sektörler ve ilerleme hissi

| # | Ad (TR / EN) | Çevre rengi | Tırmanış hızı | Uzunluk | Bitiş yüksekliği | Yeni öğe |
| --- | --- | --- | --- | --- | --- | --- |
| S1 | ÖNYÜKLEME / BOOT SEQUENCE | Camgöbeği | 12 m/sn | 750 m | 750 m | Diken |
| S2 | VERİ AKIŞI / DATA STREAM | Mor | 14 m/sn | 1000 m | 1750 m | Boşluk, veri bloğu |
| S3 | GÜVENLİK DUVARI / FIREWALL | Turuncu | 16 m/sn | 1500 m | 3250 m | Lazer kapısı |
| S4 | ÇEKİRDEK / KERNEL | Eflatun | 18 m/sn | 1750 m | 5000 m | Dönen şekil, hareketli blok |
| S5 | BOZULMA / CORRUPTION | Gümüş, beyaz vurgu + glitch | 20 m/sn | 2500 m | 7500 m | Hepsi, yoğun |
| ★ | **BÜYÜK DEPOLAMA BİRİMİ / THE GREAT STORAGE** | — | — | — | 7500 m | Final anı + başarım izi |
| S6 ∞ | TAŞMA / OVERFLOW | Döngüsel: S2 → S3 → S1 → S4 → S5, 500 m'de bir | 22 m/sn (tavan) | Sonsuz | — | Önceki sektörlerin bütün desenleri, en zor uçta |

**Tempo (kullanıcı kararı, 2026-10-13, ADR-040):** Sektörlerin kendi temposu yok. Her tur, üç müzik parçasından birini rastgele çalar ve turun temposu o parçanınkidir (90–120 BPM; M3-21, ADR-065). Tempo tur boyunca değişmez; müzik sektör geçişinde kesilmez.

**Renk kuralı:** **Kırmızı** (tehlike) ve **yeşil** (Glimmer) hiçbir sektörde çevre rengi olarak kullanılmaz. Oyuncu çekirdeği her zaman beyazdır. Her sektörün bir paleti var: çevre (duvarlar, ağ), vurgu (afiş, nabız, renk dalgası) ve koyu arka plan. Kural otomatik testle denetleniyor.

**Kesin paletler (kullanıcı kararı, 2026-10-15, M3-17):** "Elektrik" paleti seçildi: doygun neon tonlar, koyu zemin. Seçenekler (şimdiki, elektrik, gece) Redmi'de gerçek tur ve HUD ile karşılaştırıldı. S3'ün eski kehribarı sarı rekor çizgisiyle (§8) karışıyordu; turuncuya kaydı. Değerler `data/sectors/palette_0N.tres`'te (RGB, 0–1):

| # | Çevre | Vurgu | Zemin |
| --- | --- | --- | --- |
| S1 | 0 · 0,85 · 1 | 0,75 · 0,97 · 1 | 0,02 · 0,04 · 0,1 |
| S2 | 0,58 · 0,3 · 1 | 0,85 · 0,75 · 1 | 0,06 · 0,03 · 0,12 |
| S3 | 1 · 0,6 · 0,12 | 1 · 0,85 · 0,6 | 0,09 · 0,05 · 0,02 |
| S4 | 1 · 0,2 · 0,95 | 1 · 0,75 · 0,97 | 0,09 · 0,02 · 0,08 |
| S5 | 0,74 · 0,7 · 0,74 | 0,97 · 0,98 · 1 | 0,04 · 0,04 · 0,06 |

S4 ve S5 paletleri o sektörler eklenirken (M4-11, M4-12) aynı kuralla seçildi; çevre rengi sarı rekor çizgisinden de ayırt edilir.

**S4 eflatunu (M4-11, ölçülerek seçildi):** Renk kuralı M4-11'den beri gözle görülen fark ölçüsüyle (OKLab) de denetlenir; eşikler onaylı paletlerden alındı. Eflatun tehlike kırmızısından 0,23 uzak (onaylı S3 turuncusu 0,195), rekor sarısından 0,50 (kötü bulunan eski kehribar 0,14 idi), renk körlüğü benzetimlerinde kırmızıdan ≥ 0,1. Mor (S2) ile eflatun komşu tonlar: aralarındaki fark 0,20'de kalıyor. İki sektör hiç yan yana gelmediği için bu kabul edildi (yan yana gelen sektörler ≥ 0,25).

**S5 bozulması (M4-12, ölçülerek seçildi; kullanıcı onayı 2026-10-26, denemesiz):** Çevre rengi gümüş, vurgu beyaz (nabız, afiş ve renk dalgası beyaz). Parlak beyaz çevre rengi iki onaylı kurala takıldı: saf beyaz sarı rekor çizgisine fazla yakın (0,185; kural ≥ 0,2), maviye çekilmiş beyaz ise S5'te varsayılan Neon izini Ayaz izinin aynısı yapıyor (0,054; kural ≥ 0,15). Glitch yalnızca arka planda: vuruşla yanıp sönen ince bantlar (camgöbeği ve eflatun) ve yüksek kalitede ağ çizgilerinin renk kayması. Orta kalitede yalnızca bantlar, düşükte glitch yok. Tehlikelere, oyuncuya ve HUD'a dokunmaz; renk dalgasında yalnızca S5'in tarafında görünür. Bandın üstünde de tehlike okunur (kontrast ≥ 4,5, testte).

**Büyük Depolama Birimi ve Taşma (M4-13; kullanıcı onayı 2026-10-26, denemesiz):**

- **Varış anı (7500 m):** S5'ten Taşma'ya geçilen adımda oynar. Sektör afişinin yerine "BÜYÜK DEPOLAMA BİRİMİ" afişi beyaz (oyuncu rengi) gelir ve 3,5 sn kalır (sektör afişi 2 sn). Oyuncunun çevresinde bütün sektörlerin renklerinde büyük bir parçacık patlaması çıkar ve oyuncuyla birlikte yükselir; kamera hafifçe sarsılır. Özel bir ses çalar ve aynı anda başlayan sektör sesinin yerini alır. Büyük Depo izi açılır (§11).
- **Final sesi:** Projenin özgün sesi, kodla üretildi (`tools/sfx_synth.py`; örnek ses yok). Alçak bir vuruş, açık beşlilerle (D–A) yükselen bir arpej, yavaş açılan bir akor ve seyrelen pırıltılar; 3 sn. Üçlü yok: majör/minör renk vermez, D'deki iki parçayla çakışmaz. Ses düzeyi öteki büyük anların kuralıyla ölçülerek ayarlandı: telefon bandında müziğin 6 dB üstü.
- **Final bir kez oynar:** yalnızca S5'ten tırmanarak varınca. Taşma da kontrol noktasıdır; oradan başlayan turda final yoktur.
- **Taşma:** Hız 22 m/sn'de, çöküş duvarının sürünmesi 0,65 m/sn'de (S5'teki gibi; M6-12'de 0,8'den indi, §14) kalır. Zorluk ilk 2500 m'de 4'ten 7'ye çıkar, sonra en zor uçta kalır. Bütün tehlikeler ve önceki sektörlerin bütün desenleri gelir; 39 desenin hepsi 22 m/sn'de doğrulayıcıdan geçti.
- **Döngüsel palet:** Taşma S2'nin mor paletiyle başlar; her 500 m'de bir renk dalgasıyla sıradakine geçer: S2 → S3 → S1 → S4 → S5 → yeniden S2. S5'in rengindeyken bozulma glitch'i de gelir. Sıra ölçülerek seçildi: art arda gelen iki palet arasındaki en küçük OKLab farkı 0,284 (yan yana gelen renkler için kural ≥ 0,25). Taşma'yı S1 ile başlatmak S5'ten geçişi 0,157'de bırakıyordu; dalga zor fark edilirdi.

**Sektör geçişi ("nefes alma" anı, 2–3 sn):**

1. Engeller durur; kısa bir boş koridor gelir.
2. Ekranda sektör afişi belirir ("SEKTÖR 2 · VERİ AKIŞI").
3. Renk dalgası aşağıdan yukarıya yayılır (~1,2 sn; afiş dalga ona ulaşınca belirir); müzik kesilmeden sürer, yeni sektörün engelleri müziğin vuruşuyla başlar.
4. Hız bir basamak artar; küçük bir Glimmer bonusu verilir.

**Kontrol noktaları:**

- Ulaşılan her sektörün başlangıcı açılır. Tur başlarken hangi sektörden başlanacağı seçilebilir.
  - M4-09: Sektör, oyuncu sınırını geçtiği anda açılır (tur o sırada bitse ya da uygulama kapansa da kaybolmaz). Açılmak seçmek değildir; başlangıç sektörünü oyuncu seçer, seçim saklanır. Seçim ana menüde (M5-02). Skor mutlak yükseklikten sayılır.
- Bu sayede Sektör 4'e ulaşmak için her seferinde 5000 m tırmanmak gerekmez.

**Final ve sonrası:** Büyük Depolama Birimi'ne varış, oyunun "hikâye sonu"dur: kısa bir varış anı ve özel bir iz. Ardından Taşma modu sonsuza kadar devam eder (ayrıntılar yukarıda, M4-13).

## 13. Hız ve zorluk

- **Hız sektörle artar.** Sektörün içinde sabittir; zorluk sektör içinde **desenlerle** artar. Tempo turun müzik parçasından gelir: yavaş parçalı turlarda (90 BPM) engeller seyrek, hızlı parçalı turlarda (120 BPM) sık gelir (ADR-040).
- **Sektör içi eğri (M2-10):** Her sektörün bir zorluk aralığı vardır (S1: 1→3, S2: 2→4, S3: 2→5, S4: 3→6, S5: 4→7, Taşma: 4→7 ilk 2500 m'de, sonra 7; ilk değerler). Sektör boyunca seçilen desenler bu aralığın başından sonuna doğru zorlaşır; aynı desen art arda (son 3 desen içinde) tekrar gelmez.
- **Zorluğun kolları:**
  1. Hız (yalnızca sektör geçişinde)
  2. Engel sıklığı
  3. Desen karmaşıklığı (art arda çevirmeler)
  4. Hareketli engeller
  5. Güvenli boşluğun genişliği
- **Hız tavanı:**
  - Engelin ekranda belirmesiyle oyuncuya ulaşması arasındaki süre ~1,2 sn'nin altına inmez.
  - İki zorunlu çevirme arasındaki süre, çevirme süresi + tepki payının altına inmez. Tepki payı **0,2 sn** (iki çevirme arası en az ≈ 0,57 sn); M2-18 oyun testinde zorluk adil bulundu, değer kaldı.
  - Tavandan sonra zorluk yalnızca desenlerle artar.
- **Hız hissi, gerçek hızdan ucuzdur:** paralaks katmanları, hız çizgileri, uzayan iz ve yoğunlaşan müzik oyunu gerçekte hızlandırmadan daha hızlı hissettirir.
  - **Hız çizgileri ve iz (M3-13):** Arka planda ince dikey çizgiler dünyadan hızlı aşağı akar. S1'de seyrek ve soluk (4 çizgi), tırmanış hızı arttıkça çoğalır, uzar, parlar ve hızlanır (S3'te 12, hız tavanında 24). Oyuncunun izi aynı oranda uzar (S3'te %30, tavanda %75). Yeni sektörde his ≈ 1 sn içinde yavaşça artar; ölümde çizgiler söner. Yalnızca görseldir; oynanışı değiştirmez.
- **Oyuncu hızı değil baskıyı etkiler** (bkz. §14).

### 13.1 Onaylanan his değerleri (M1-14, 2026-10-11)

Telefonda ayar paneliyle oynandı; başlangıç değerleri değiştirilmeden onaylandı. Geçerli kaynak: `data/tuning/default_tuning.tres`.

| Değer | Onaylı | Not |
| --- | --- | --- |
| Tırmanış hızı (S1) | 12 m/sn | Diğer sektörlerin hızları §12'deki tabloda; M2-08'den beri `data/sectors/` kaynaklarında |
| Duvara çekim ivmesi | 300 m/sn² | Bu ikisiyle duvardan duvara geçiş ≈ 0,37 sn |
| En yüksek yan hız | 64 m/sn | |
| Dokunma tamponu | 0,45 sn (2026-10-13; M1'de 0,12 sn) | Havadaki her dokunuş inişte uygulanır: hızlı çift dokunuş "git ve hemen geri dön" olur (kullanıcı geri bildirimi, M2-18) |
| Çarpışma kutusu | görselin %70'i | |
| İleri görüş (oyuncunun üstünde) | 28 m | S1'de engel 2,3 sn önce görünür; 22 m/sn tavanında 1,27 sn (≥ 1,2 sn kuralı tutuyor) |
| Koridor genişliği | 18 m | |

Tur başında ilk desen parçasına kadar boşluk: 25 m, tam vuruşa yuvarlanır (S1'de 100 BPM'lik parçayla 28,8 m). M1'in geçici diken aralığı (10 m) M2-04'te desen parçalarıyla kalktı.

## 14. Çöküş duvarı (baskı)

- Aşağıdan gelen, glitch'li bir veri yok oluşu. Oyuncunun tırmanış hızından biraz daha hızlı ilerler; aradaki fark aşağıdaki tablodaki "sürünme" hızıdır.
- **Görünüş (M3-09):** Sütun sütun kırık, müzikle titreyen parlak kırmızı bir kenar; kenarın üstünde dağılan veri kırıntıları, kayan dilimler, altında koyu ve opak bir gövde (yuttuğu her şey silinmiş görünür). Kırık kenar hiç gerçek öldürme çizgisinin altına inmez: duvar olduğundan uzak görünmez. Düşük kalitede yalnızca kırık kenar ve gövde.

| Olay | Etki (başlangıç) |
| --- | --- |
| Zamanla sürünme | S1 0,3 · S2 0,425 · S3 0,55 · S4 0,6 · S5 0,65 m/sn (Taşma'da da 0,65; S4–S6 benzetimle, M6-12) |
| Glimmer toplamak | +1 m (duvarı iter; mıknatısın uzaktan getirdiği Glimmer itmez, D-13) |
| Kıl payı geçiş | +3 m |
| Kalkanla darbe almak | −8 m (duvarı çeker) |
| Başlangıç mesafesi / en fazla | 20 m / 30 m |
| Gerilim başlangıcı | 20 m'den yakın (her ekran oranında aynı) |

- Duvar oyuncuya 20 m'den yaklaşınca ekranın iki yan kenarında, koridorun dışında ince kırmızı bir vinyet belirir ve gerilim sesi yükselir; duvar yaklaştıkça ikisi de güçlenir. Bu mesafe her ekran oranında aynıdır (M6-12); duvarın kendisi uzun ekranda biraz önce, geniş ekranda biraz sonra görünür. Vinyet koridorun içine taşmaz; engeller hep okunur (M3-09).
- **Gerilim sesi (M3-16):** duvar yaklaştıkça müzik boğuklaşır (tizleri kısılır, ritim duyulmaya devam eder) ve altta yükselen, perdesi giderek tizleşen bir "bozuk veri" cızırtısı belirir. Duvar uzaklaşınca (Glimmer, kıl payı) ses yumuşakça açılır. Ölümde ve yeni turda hemen biter.
- **Denge kararı (kullanıcı, 2026-11-23, D-13):** mıknatısla çekilen Glimmer duvarı itmez (Glimmer yine kazanılır); yalnızca oyuncunun yoluna gidip topladığı iter. Gerilim (vinyet ve ses) her ekran oranında duvar oyuncuya aynı mesafedeyken başlar. S4–S6 sürünmesi benzetimle yeniden ayarlanır. Neden: tam mıknatısla duvar neredeyse hiç görünmüyordu ve uyarı ekran oranına göre değişiyordu (ölçüm ADR-104).
- **Uygulama (M6-12, 2026-11-30, ADR-116):**
  - *"Oyuncunun yolundaki" Glimmer nasıl anlaşılır (Claude'un varsayımı, gözden geçir):* mıknatıs Glimmer'ı yakaladığı anda yeri not edilir. Oyuncu daha sonra o yerden mıknatıssız toplama uzaklığında (1,5 m + Glimmer'ın yarıçapı) geçerse duvar yine itilir; geçmezse itilmez. Yani mıknatıs Glimmer'ı erken getirir ama duvarı oyuncunun zaten alacağı Glimmer kadar iter. Mıknatısın getirdiği her Glimmer cüzdana girer. Başlangıç Sıçraması sürerken mıknatıs çalışmaz: sıçrama geçtiği her Glimmer'ı zaten toplar ve her biri duvarı iter.
  - *Hedef bantlar (Claude'un önerisi, gözden geçir):* düzenli oyuncu (yolundaki Glimmer'ın %60'ını alır), mıknatıssız. "Gerilim" = sürenin duvar 20 m'den yakın geçen payı; "yakalanan" = duvarın sektör bitmeden yakaladığı tur payı. Tam mıknatısla gerilim en az alt sınır kadar sürer. Kalıcı test bantların dışında düşer.

    | Sektör | Gerilim bandı | Ölçülen | En çok yakalanan | Ölçülen |
    | --- | --- | --- | --- | --- |
    | S1 | %5–20 | %8,0 | 0 | 0 |
    | S2 | %8–30 | %12,3 | 0 | 0 |
    | S3 | %15–40 | %22,8 | 0 | 0 |
    | S4 | %30–55 | %40,1 | %5 | 0 |
    | S5 | %35–60 | %47,2 | %5 | 0 |
    | Taşma | %35–60 | %44,4 | %10 | %2,1 |

  - Eski sürünmeyle (S4 0,675, S5–S6 0,8) yeni kuralda düzenli oyuncu S4'te %63, S5'te %86 süre gerilimde kalıyor ve S5'te turların %46'sında, Taşma'da %56'sında yakalanıyordu. Rahat oyuncu (yolundakinin %40'ını alır) yeni değerlerle de S4'ten sonra çoğunlukla yakalanır (S4 %33, S5 %71, Taşma %79): duvar ondan Glimmer ister. Ayrıntılı tablo architecture.md §8.4.
- **Amaç öldürmek değil, gerilim yaratmaktır.** S1'de duvar çok yavaştır. Pasif ve aşırı temkinli oynayan oyuncu er geç yakalanır; cesur oynayan rahat nefes alır.

## 15. Kıl payı ve kombo

- Bir tehlikenin dibinden çarpmadan geçmek = **kıl payı**.
- **Anında geri bildirim:**
  - Kısa bir yavaş çekim (0,5×, 0,25 sn). Müzik de aynı oranda yavaşlar, bant yavaşlaması gibi.
  - "KIL PAYI!" yazısı oyuncunun hemen altında büyüyerek parlayıp söner (M3-12; geçilmiş bölgede, gelen engelleri örtmez). Yavaş çekim yazıyı yavaşlatmaz.
  - Çöküş duvarı geri itilir.
- **Kombo:** 2,5 sn içinde gelen her yeni kıl payı zinciri uzatır. Zincir büyüdükçe Glimmer çarpanı ×2, ×3'e çıkar (ilk değerler: 3. kıl payında ×2, 6.'da ×3; M2-14). Kıl payı alanı oyuncunun çarpışma kutusundan her yanda 0,8 m büyüktür.
- **Kombo göstergesi:** çarpan ×2 / ×3 olunca yazının altında Glimmer yeşiliyle belirir, zincir bitince kaybolur (M3-12).
- Yavaş çekim her kıl payında tekrarlanırsa yorucu olabilir: zincirin ilk halkasında ve kombo eşiklerinde tetiklenir (M3-12). Son 0,08 sn'de normal hıza yumuşakça döner. Sıklık ve süre M3-20 oyun testinde onaylandı (2026-10-21).

## 16. Ritim

- Her turun temposu, çalan parçanınkidir (ADR-040). Engeller vuruşlara ve yarım vuruşlara yerleşir; dünya "müziğe göre akar".
- **Dokunuşlar müziğe göre yargılanmaz.** Çarpışma konuma göre belirlenir; Android ses gecikmesi oyuncuyu cezalandırmaz.
- **Sessiz oynayanlar için:** Oyuncuların büyük kısmı mobilde sesi kapalı oynar. Ritim görsel olarak da hissedilmeli: arka plan ağı ve duvar kenarları vuruşta nabız atar.

## 17. Günlük meydan okuma

- Her gün herkes **aynı haritayı** oynar (tohum = UTC tarihi).
- Oynanışı etkileyen yükseltmeler kapalı; herkes S1'den başlar.
- Sonuç, tek dokunuşla paylaşılabilen bir **skor kartına** dönüşür (yükseklik, tarih, kıl payı sayısı, küçük harita izi).
- Deneme hakkı **sınırsız**; günün en iyi sonucu sayılır (kullanıcı kararı 2026-11-08, D-04).
- M7-03: Menüde **Günlük** düğmesi. HUD ve sonuç ekranında "BUGÜN EN İYİ X m" ve "N GÜNLÜK SERİ". Gün UTC'dir; tur başladığı güne sayılır. Glimmer, istatistik ve başarımlar normal tur gibi işler (yükseltmesiz turda kazanç zaten düşüktür; gözden geçir). Günlük tur normal rekoru ve kontrol noktalarını değiştirmez. Seri: günlük turun bitirildiği ardışık UTC günleri; bir gün kaçarsa sıfırlanır.

## 18. İlk açılış deneyimi (FTUE)

- Menü yok, metin yok: uygulama açılınca **doğrudan** oyun başlar.
- İlk parça: uzun, boş bir duvar ve tek bir diken. Ekranda dil gerektirmeyen, nabız atan bir "dokun" eli ikonu belirir.
- Tehlikeler tek tek tanıtılır; ilk sektör 3–5 turda geçilebilir olmalı.
- İlk ölümden sonra sonuç ekranı ve ilk Glimmer'lar → "Yükseltmeler" düğmesi parlar.
- FTUE bitince (ilk tur tamamlanınca) sonraki açılışlar **ana menüden** başlar (M4 Planlama Gözden Geçirmesi; gözden geçirilecek varsayım).
- **Stüdyo giriş ekranı (M6-13; tasarım BES Stüdyo ekibinin, 2026-12-15):** her soğuk açılışta motor yüklendikten sonra BES Stüdyo girişi oynar: nokta → logonun iki parçası çizgiyle çizilir → birleşme, halkalar ve parlama → yörünge → "BES | Studio" yazısı ve ilerleme çubuğu → logo büyüyerek solar. 6 sn'lik döngünün %93'ünde (5,58 sn) menüye, ilk açılışta tura geçer; zemin son evrede sıradaki ekranın rengine solar. Tek dokunuş girişi 0,25 sn'de soldurup geçer. Uygulama arka plandan dönerken gösterilmez. Süre kullanıcı kararıyla tasarımın tam uzunluğu (önceki hedef ek süre ≤ 1 sn idi; ADR-117). Boot ekranı düz kalır. Hareketin ve sürenin hissi kullanıcıda.
- **Uygulama (M5-07):** ilk parça 14 vuruşluk boş bir duvar, oyuncunun bulunduğu duvarda tek diken ve karşı duvarda üç Glimmer (çevirmeyi ödüllendirir). El, ekranın ortasında, alt yarıda: açık renkli, camgöbeği kenarlı; her saniye bir kez basar ve parmak ucundan bir halka yayılır. İlk çevirmede kaybolur. İlk sonuç ekranında Yükseltmeler düğmesi Glimmer yeşiline döner ve yavaşça büyüyüp küçülür. Uygulama ilk tur bitmeden kapanırsa sonraki açılış yine tanıtımla başlar.

## 19. Ses ve his

- **Efektler:** çevirme, duvara tutunma, Glimmer, kıl payı, kombo eşiği, kalkan kırılması, ölüm, sektör geçişi, rekor kırma, UI tıklamaları. Kaynak: insan yapımı, ücretsiz kütüphaneler: Kenney (CC0), gerekirse Freesound (yalnızca CC0 / CC-BY) (kullanıcı kararı, D-05, ADR-042).
  - **İlk set (M3-15):** dokuz Kenney sesi (CC0); kullanıcı Redmi'de dinleyip onayladı (2026-10-15). Sık çalanlar (çevirme, tutunma) müziğin biraz altında, ödüller (Glimmer, kıl payı, kombo) biraz üstünde, büyük anlar (kalkan kırılması, ölüm, sektör geçişi, rekor) belirgin biçimde üstünde. Sık çalanların perdesi her seferinde hafifçe oynar ki tekrar yormasın. Kombo eşiği sesi yalnızca ×2 ve ×3'e çıkılan kıl payında çalar. Aynı anda en çok 8 efekt; yavaş çekimde müzik yavaşlar, efektler yavaşlamaz. Arayüz sesleri (M5-10): düğmelerde kısa, yumuşak, cam gibi bir "tık" (müziğin altında) ve satın almada menü parçasının tonunda yükselen üç nota (ödül düzeyinde); ikisi de özgün, kodla üretildi. Rekor sesi M3-15'ten beri var.
  - **Gerilim (M3-16):** çöküş duvarı yaklaştıkça müziğin boğuklaşması ve gerilim sesi (§14).
- **Müzik:** Akıcı, **orkestral** bir his (kullanıcı isteği, 2026-10-13: "kodla yazılmış tekdüze müzik değil, gerçek orkestral bir iş"). **Age of Empires** benzeri, uygarlık renkli özgün parçalar (kullanıcı isteği, 2026-10-20: "arka plan müziği yeterince akıcı değil… sen kendin Age of Empires'takine benzer bir müzik üret"; ADR-065). Claude besteler; gerçek enstrüman kayıtlarıyla (CC0) seslendirilir: tek bir ana ezgi çalgısı (obua, flüt, blok flüt, keman), altında akan telli ve arp, net bir el davulu ritmi, doruklarda yaylılar ve korno. Üç parça her tur biri rastgele çalar (ADR-040): **Kervan** (Orta Doğu: darbuka, saz, obua; 100 BPM), **Pagoda** (Doğu Asya: zither, taiko, flüt; 90 BPM), **Kale** (Orta Çağ Avrupa: blok flüt, tef, jig ritmi; 120 BPM). Eski beş kütüphane parçası (ADR-039) kalktı.
  - **Menü müziği (M5-10):** **Liman** (D majör, 84 BPM, ≈ 1,5 dk döngü): yolculuğun başladığı liman; tur parçalarından yavaş ve sakin, arp arpejleri, flüt ezgisi, ikinci turda kemanlar, doruğunda korno. Menüde ve mağazada çalar, menüye dönünce yavaşça açılır; sonuç ekranı sessizdir. BAŞLA'ya basınca tur parçası ilk vuruşunda başlar, menü parçası çeyrek saniyede onun altında söner (boşluk ve çakışma yok). Ses yüksekliği tur parçalarıyla aynı (ölçülür).
- **Titreşim:** çevirmede çok hafif, kıl payında kısa, ölümde belirgin. Ayarlardan kapatılabilir.
  - **Uygulama (M5-08):** çevirme 10 ms / %20 güç, kıl payı 25 ms / %50, ölüm 120 ms / tam güç. Duraklatmadan menüye dönmek titremez. Titreşim Android'de "dokunma geri bildirimi" olarak gider: telefonun sistem ayarında dokunma titreşimi kapalıysa oyun da titremez (gözden geçirilecek varsayım).
- **Oyun hissi (juice):** ölümde kısa donma ve sarsıntı, çevirmede sıkışma-uzama, Glimmer'da parçacık patlaması.
  - **Ölüm (M3-10):** dünya 0,1 sn donar (engeller, ışınlar, duvar, iz yerinde; müzik kesilir, ölüm sesi çalar), ardından ekran güçlü biçimde **yalnızca yana** sarsılır ve hızla söner. Oyuncunun üstünde görünen mesafe sarsıntıda değişmez, yeni tur yine yarım saniyeden kısa sürede başlar. Kalkan kırılınca daha hafif bir sarsıntı (donma yok). Değerler ayar panelinde (Oyun hissi).
  - **Ölüm patlaması (M3-11):** donma bitince çekirdek kaybolur ve yerinde beyaz kıvılcımlarla dağılır (sarsıntıyla aynı anda); iz o noktaya toplanır.
  - **Sıkışma-uzama (M3-11, yalnızca görsel):** çevirmede çekirdek yana %25 uzar (o oranda incelir), duvara inince %22 basılır; bir yayla, bir kez hafifçe geri yaylanarak eski haline döner. Çarpışma kutusu değişmez.
  - **Parçacıklar (M3-11):** duvara her inişte değilen noktadan koridorun içine sektör renginde kısa kıvılcımlar; Glimmer toplanınca yeşil bir patlama. Düşük kalitede parçacık sayısı azalır (%40), ortada %75.

## 20. Arayüz ekranları

| Ekran | İçerik |
| --- | --- |
| **HUD** | Sol üst: yükseklik (m). Üst orta: sektör adı (geçişte büyür). Sağ üst: duraklat, altında Glimmer sayısı. Oyuncunun hemen altında "KIL PAYI!" yazısı ve kombo (×2 / ×3). Kenarlarda duvar vinyeti. **Neon yazılar (M3-18):** açık çekirdek, renkli kenar ve yumuşak parlama. Yükseklik, kıl payı ve sektör afişi sektörün vurgu renginde (yeni sektörde renk dalgasıyla değişir), rekor satırı rekor çizgisinin sarısında, Glimmer ve kombo Glimmer yeşilinde. Düşük kalitede parlama yok. |
| **Sonuç** | Ölümden 0,5 sn sonra, ölü turun üstünde karartmayla belirir. Yükseklik, rekor durumu ("YENİ REKOR!" ya da "REKORA X m"), kazanılan Glimmer ve dökümü (toplanan · bonus). Büyük "Tekrar", "Yükseltmeler", "Menü". İkinci Şans hakkı varken önce teklif: "İKİNCİ ŞANS", büyük "Dirilt" ve "Vazgeç"; reklamlı diriliş M7-05'te eklenir. M5-03 |
| **Ana menü** | Başla (sektör seçimi: açık kontrol noktaları arasında oklarla), Günlük (M7-03), Yükseltmeler, İzler, Ayarlar; sağ üstte cüzdan. Neon düğmeler (koyu dolgu, renkli kenar, yumuşak parlama). M5-02 |
| **Yükseltmeler / İzler** | Tek mağaza ekranı, iki sekme (menüdeki Yükseltmeler / İzler ve sonuç ekranındaki Yükseltmeler açar); sağ üstte cüzdan, sol üstte geri. Yükseltme kartı: ad, seviye (SV 2/5), açıklama, sonraki seviyenin etkisi (ör. "Sonraki: 2,4 m çekim"), fiyatlı Al düğmesi; cüzdan yetmezse soluk. İz kartı: ad, canlı önizleme, düğme (fiyat / KUŞAN / KUŞANILDI / KİLİTLİ; başarım izinde koşul yazılır). Satın alınan iz hemen kuşanılır. Listeler kaydırılır. M5-04 |
| **Ayarlar** | Menünün üstünde açılır (sol üstte geri). Müzik ve efekt kaydırıcısı (0'da tamamen sessiz), titreşim ve 60 FPS sınırı AÇIK / KAPALI, dil (TÜRKÇE / ENGLISH), efekt kalitesi (DÜŞÜK / ORTA / YÜKSEK; başlangıçta YÜKSEK. Oyuncu seçmediyse ve cihaz tur sırasında 30 sn boyunca 50 FPS'in altında kalırsa oyun kaliteyi bir kademe düşürür; oyuncunun seçtiği kalite hiç değişmez, M6-11), Hakkında. Değişiklik hemen uygulanır ve saklanır; dil değişince açık ekranın bütün yazıları yeni dile geçer. M5-05 |
| **Hakkında** | Ayarlar'dan açılır (sol üstte geri). Kaydırılan liste: sürüm, emeği geçenler (CREDITS.md'deki her varlık: başlık, yazar, lisans), Godot Engine lisansı, motorun üçüncü taraf bileşenleri ve lisans metinleri. Üst kısım hemen görünür, kalanı açılırken dolar. M5-09 |
| **Uygulama ikonu ve açılış** | İkon (kullanıcının tasarımı, 2026-12-15): mercan zemin (#F87B5F) üstünde gece mavisi daire (#050A1A; güvenli alanı tam dolduruyor). İçinde lavanta dış altıgen (kule), camgöbeği açık iç altıgen (duvarlar ve aralar) ve dik ile yatık iki camgöbeği çekirdek (yerçekimi çevirme). Daire maskeli başlatıcılarda dairenin çevresinde ince mercan halka kalır. Tek renkli (Android 13 temalı) ikon yalnızca çizgiler; daireyi sistem boyar. Açılış: motor yüklenirken görünen Godot ekranı görselsiz ve oyun zemini renginde, ardından menü; Godot'un kendi ekranında gri ya da beyaz ara kare yok. Ondan önce Android 12+ sistemin açılış ekranı gelir; zemini bugün açık temalı telefonlarda ≈ 0,8–1 sn beyaz (düzeltmesi Gradle derlemesi ister, karar D-16). Stüdyo girişi motor yüklendikten sonra oyun içinde oynar (M6-13); boot ekranı düz kalır. Zevk kullanıcıda (gözden geçir). M6-06 |
| **Duraklatma** | HUD'da sağ üstteki düğme (ya da uygulamanın arka plana geçmesi) turu dondurur: fizik ve müzik durur, kayıt yazılır. Koyu karartmanın üstünde "DURAKLATILDI", büyük DEVAM, AYARLAR (üstte açılır), MENÜ (tur biter, toplanan Glimmer cüzdana girer). DEVAM 3-2-1 sayar (perde açılır, oyuncu yerini görür), sonra tur sürer ve müzik vuruşa yeniden oturur. Sayım sırasında uygulama arka plana geçerse sayım iptal olur. M5-06 |

**Font (kullanıcı kararı, 2026-10-15, M3-17):** Exo 2, kalın kesim (SIL OFL 1.1). Okunaklı, hafif fütüristik; küçük yazılarda da net. Tüm ekranlarda aynı font. Adaylar Chakra Petch ve Audiowide'dı (Audiowide'ın rakamları süslü, küçükken zor okunuyor); Orbitron'da Türkçe harfler eksik.

## 21. Gelir modeli (M7)

- **Ödüllü reklam, yalnızca oyuncu isterse:** diriliş (tur başına 1), tur sonu Glimmer ×2 ve reklam serisi.
- **Zorunlu geçiş (interstitial) reklamı yok** (kullanıcı kararı 2026-11-08, D-03). Oyuncu reklamı yalnızca ek ödül istediğinde izler.
- **Reklam serisi** (kullanıcı kararı 2026-11-08, D-03; formül Claude'un, ADR-084):
  - Oyuncu "ödül için reklam izle" der. Her reklamdan sonra "bir tane daha" sunulur; her reklam bir öncekinin **iki katı** verir.
  - n. reklamın ödülü: `T × 2^(min(n, 5) − 1)`. Taban `T` = son 5 turun ortalama kazancının %5'i, yuvarlanır, en az 2. Böylece ödül oyuncunun ilerlemesiyle birlikte büyür ve hiçbir aşamada önemsizleşmez.
  - Örnek: 1. gün (tur ≈ 35) T = 2 → 2 · 4 · 8 · 16 · 32, sonra her reklam 32. Orta aşama (tur ≈ 140) T = 7 → 7 · 14 · 28 · 56 · 112, sonra 112.
  - **Seri bozulur:** oyuncu reklam ekranından çıkınca, tur başlatınca ya da uygulama arka plana geçince bir sonraki seri 1. adımdan başlar. Reklam ağı reklam veremezse (dolum yok) seri bozulmaz.
  - **Sınır:** katlama 5. reklamda durur; günde en çok 10 seri reklamı. Bir günün en çok kazancı 111 × T ≈ 5,5 turluk kazanç (düzenli oyuncunun günlük kazancının ≈ %30'u). Neden (ölçülen): sınırsız ikiye katlamada 14 reklam (≈ 7 dk) 32.766 Glimmer verir; yükseltmelerin hepsi 26.220.
  - Değerler `TuningConfig`'e konur; M7-05'te ekonomi benzetimine "reklam izleyen oyuncu" eklenir ve tempo testi onu da ölçer.
  - **Ölçüm (M7-05, ADR-126; 40 oyuncu × 16 tohum):** reklam izleyen oyuncu (günlük seri sonuna kadar, her 2 turdan 1'inde ×2, izin varsa reklamla diriliş; reklam 30 sn ve günlük süreden düşer) bütün yükseltmeleri **11 günde** alır; düzenli oyuncu 13 gün (oran 0,85, test bandı 0,56–0,95). Gelirin %60'ı reklamdan, günde 18,8 reklam; günde oynanan tur 18 → 7. Tempo testi (`economy_model_test`) bu bandı denetler.
- **Kullanıcı kararı (2026-12-18):** reklam kuralları olduğu gibi kalır (günde 10 seri reklamı, ×2, diriliş). Reklam izleyen oyuncunun ekonomiyi erken bitirmesine karşı çözüm reklamı kısmak değil, yayından sonra gerçek veriye göre Glimmer harcama yerlerini ve kozmetikleri artırmaktır (roadmap "Yayın sonrası").
- **Tur sonu ×2:** turun bütün kazancını (toplanan Glimmer + sektör bonusu + Çarpan eki) ikiye katlar; tur başına bir kez.
- **Kazanmak için ödeme (pay-to-win) yok.** Olası ileri adım: kozmetik iz paketleri.

## 22. Viral özellikler (özet)

- Kıl payı anları: kısa, klip çekilmeye uygun, tatmin edici.
- Dikey ekran: oyun videoları TikTok / Reels / Shorts'a doğrudan uyar.
- Günlük meydan okuma ve paylaşım kartı: arkadaşlar arası rekabet.
- Rekor çizgisi ve "rekora X m kaldı": "bir kez daha dene" tetikleyicisi.
- Güçlü ilk 5 saniye: menüsüz, anında oyun.

## 23. Açık tasarım soruları

| # | Soru | Ne zaman |
| --- | --- | --- |
| — | Şu an açık tasarım sorusu yok (D-13 2026-11-23'te karara bağlandı, §14) | — |
