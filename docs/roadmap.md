# GRAVITY HOPPER — Yol Haritası ve Atomik Görev Listesi

> Son güncelleme: 2026-12-15 (M6-13 stüdyo giriş ekranı, ADR-117) · 2026-11-23 (kullanıcı kararları D-13, D-14, D-06; yeni görev M6-13 stüdyo giriş ekranı; ADR-103–106)
> Yayın tarihi yok; kalite odaklı ilerliyoruz. Görevlerin **durumu** için tek doğru kaynak `docs/state.json`'dur; buradaki kutular onun yansımasıdır.

## Nasıl okunur?

- **Görev kimliği:** `M1-03` = 1. kilometre taşının 3. görevi. Commit mesajları bu kimlikle başlar.
- **Atomik görev** = tek oturumda biten, tek commit'lik, test edilebilir iş.
- **Sahip:** 🤖 Claude · 👤 sen · 🤝 birlikte. 🤖 görevler arasında senin onayın beklenmez (ADR-025).
- **Mesai türü (ADR-045):** *Standart mesaide* sen ekran başındasın; Claude 🤝/👤 göreve, bekleyen karara ya da kapıya kadar ilerler ve seni bekler. *Otonom mesaide* Claude tek başına çalışır: yalnızca 🤖 görevleri yapar, 🤝/👤 görevleri ve karar bekleyenleri atlayıp `state.json` → `standard_queue`'ya yazar; bunlar sonraki standart mesaide yapılır. Kapı otonom mesaide de geçilmez.
- **Kabul:** görevin "bitti" sayılma şartı.
- **🚪 Kapı:** Kilometre taşı, sen oynayıp onaylamadan kapanmaz; sonraki aşamaya geçilmez.
- **Kademeli planlama:** M0–M6 atomik, M7–M8 daha kaba. Her kilometre taşının sonundaki Planlama Gözden Geçirmesi'nde sıradaki aşama atomik görevlere bölünür.

## Genel bakış

| # | Kilometre taşı | Senin göreceğin |
| --- | --- | --- |
| P | Ön planlama | Planlama belgeleri |
| M0 | Temel ve kurulum | Telefonunda açılan ilk ekran |
| M1 | Çekirdek his (gri kutular) | "30 saniyede eğlenceli mi?" |
| M2 | Sonsuz ve adil | Giderek zorlaşan, adil tırmanış; ilk 3 sektör |
| M3 | Görsel ve işitsel kimlik | Oyunun profesyonel göründüğü an |
| M4 | Meta döngü | "Bir tur daha" döngüsü |
| M5 | Arayüz ve akış | Baştan sona tam oyun |
| M6 | Cihaz uyumu ve performans | Farklı telefonlarda aynı kalite |
| M7 | Sosyal katman ve gelir | Liderlik, günlük meydan okuma, ödüllü reklam |
| M8 | Kapalı test ve yayın | Play Store'da 🚀 |

---

## P — Ön planlama

- [x] **P-01** 🤝 Oyun fikri, kancalar ve temel kararlar
- [x] **P-02** 🤖 Kurulum rehberi (`KURULUM.md`)
- [x] **P-03** 🤖 Planlama belgeleri (`CLAUDE.md`, `.clauderules`, `architecture.md`, `state.json`, `GDD.md`, `roadmap.md`, `CREDITS.md`) ve klasör yapısı
- [x] **P-05** 🤖 Açık kaynak araştırması: araçlar, kütüphaneler, ajan kuralları (`architecture.md` §19, ADR-013)
- [x] **P-04** 👤 Planlama belgelerini oku; itiraz ve düzeltmelerini ilet → 🚪 *(M2-19 kapısında kapandı, 2026-10-13: itiraz yok.)*

## M0 — Temel ve kurulum

**Hedef:** Geliştirme ortamı hazır, oyun telefona tek tıkla yükleniyor, denetim araçları çalışıyor.

- [x] **M0-01** 👤 `KURULUM.md` adımları.
  *Kabul:* Tüm kutular işaretli.
- [x] **M0-02** 🤖 Kurulum doğrulama: Godot, Git kimliği, `gh auth`, JDK 17, Android SDK bileşenleri, `adb devices` ile Redmi. `CLAUDE.md` ortam bölümünün güncellenmesi.
  *Kabul:* Her kontrol geçti. `KURULUM.md` senin onayınla silindi.
- [x] **M0-03** 🤝 (D-01'e bağlı) Proje klasörünü boşluksuz `gravity-hopper` adına taşı.
  *Kabul:* Claude Code yeni klasörde açılıyor, belgeler yerinde.
- [x] **M0-04** 🤖 Godot projesini oluştur: `project.godot` ayarları (`architecture.md` §2), `.gitignore`, `.gitattributes`, geçici ikon.
  *Kabul:* Proje editörde uyarısız açılıyor.
- [x] **M0-05** 🤖 Git deposu + GitHub'da özel depo, ilk commit ve push.
  *Kabul:* Depo GitHub'da görünüyor.
- [x] **M0-06** 🤖 Autoload iskeletleri: `Events` (sinyal kataloğu), `GameManager`, `SaveManager`, `Progression`, `Settings`, `AudioManager`, hepsi minimal. *(Ek: `GameTypes`, `RunResult`, tam kontrol aracı `tools/check.ps1`.)*
  *Kabul:* Headless kontrol sıfır hata ve sıfır uyarı verir.
- [x] **M0-07** 🤖 Yerelleştirme altyapısı: `translations.csv` (TR/EN), cihaz diline göre varsayılan.
  *Kabul:* Test metni cihaz diline göre değişiyor.
- [x] **M0-08** 🤝 Android dışa aktarma: editörde Java ve SDK yolları, "Runnable" ön ayar, debug anahtarı (S-04), dışlama filtreleri (`tools/`, `tests/`), dışa aktarma şablonları, boş ana sahne iskeleti, Redmi'ye kabloyla tek tıkla yükleme. *(Kablosuz yükleme ertelendi, ADR-019.)*
  *Kabul:* Oyun Redmi'de açılıyor (telefonun ekran görüntüsüyle kanıtlı).
- [x] **M0-09** 🤖 Parlama teknik denemesi (S-01, S-02): `godot-debug-menu` eklentisi (sürümü sabit), Compatibility'de `WorldEnvironment` glow + `Polygon2D`, HUD katmanı ayrımı, yedek plan olarak sahte parlama. *(Sonuç: sahte parlama, ADR-020. Ölçüm sahnesi `scenes/debug/glow_bench.tscn`.)*
  *Kabul:* İki yöntemin Redmi'deki görüntüsü ve kare süresi ölçüldü; karar ADR olarak yazıldı.
- [x] **M0-10** 🤖 Test sahnesi: dokununca renk değiştiren neon bir şekil (sahte parlamalı) ve "Dokun / Tap" yazısı. Ana sahne `glow_bench.tscn`'den yeniden `main.tscn`'e döner. *(Ek: girdi kuralları erkenden sınandı, S-07 kısmen doğrulandı.)*
  *Kabul:* PC'de ve Redmi'de dokunma algılanıyor, yazı iki dilde doğru.
- [x] **M0-11** 🤖 Sahne aracı `tools/scene_tool.gd`: `tree` ve `check` komutları (`architecture.md` §13.1); `check`, `tools/check.ps1`'e bağlanır. *(Ek: sinyal bağlantıları, `@export` yolları, `get_parent()` / `..` kural ihlalleri, ad önerisi, `tools/fixtures/` ile kendini sınama; ADR-021.)*
  *Kabul:* `tree` test sahnesinin ağacını doğru listeliyor; bilerek yanlış yazılmış bir düğüm adını `check` yakalıyor ve hata koduyla çıkıyor.
- [x] **M0-12** 🤖 Kod denetimi: gdtoolkit kurulumu (sürümü sabit), kurallarımıza göre `gdlintrc`, düzenlenen `.gd` dosyalarını otomatik denetleyen Claude Code kancası. *(gdtoolkit 4.5.0 sanal ortamda; `check.ps1` 4. adım; ADR-022.)*
  *Kabul:* Kural dışı bir adı `gdlint` yakalıyor; mevcut tüm kod temiz geçiyor.
- [x] **M0-13** 🤝 Planlama Gözden Geçirmesi → 🚪 **Sen test edersin:** oyun PC'de ve telefonda açılıyor. *(Gözden geçirme 2026-10-07, ADR-023. ✅ M0 senin tarafından onaylandı, 2026-10-07.)*

## M1 — Çekirdek his (gri kutular)

**Hedef:** Görsel süs yok, sadece his. *"30 saniyede eğlenceli mi?"*
*(M0 gözden geçirmesinde atomik hale getirildi, 2026-10-07; ADR-023. Şekiller düz renkli gri kutular; neon görünüm M3'te.)*

- [x] **M1-01** 🤖 `TuningConfig` kaynağı (`scripts/data/tuning_config.gd`) ve `data/tuning/default_tuning.tres`. Hareket, kamera ve adalet değerleri `@export_group`'larla gruplanır, her alanın Türkçe `##` açıklaması olur. Başlangıç değerleri GDD ve `architecture.md`'den gelir (M1'de geçici `climb_speed` = 12 m/sn). *(Değerler GDD birimlerinde: m, m/sn, sn; ADR-024.)*
  *Kabul:* Tüm hareket ve kamera değerleri tek `.tres` dosyasında; editörde Inspector'da açıklamalarıyla görünüyor.
- [x] **M1-02** 🤖 Debug katmanı: `scenes/debug/debug_layer.tscn`, `Main/Debug`'a yalnızca debug build'de yüklenir. `godot-debug-menu` buraya taşınır (`7` tuşu ile aç/kapa). Telefonda küçük debug düğmesi FPS'yi açıp kapatır. Tuş altyapısı burada kurulur; diğer tuşlar sonraki görevlerde dolar.
  *Kabul:* PC'de `7`, telefonda düğme FPS'yi açıp kapatıyor; düğmeye dokunmak oyunda dokunuş sayılmıyor (girdi denemesi).
- [x] **M1-03** 🤖 `run.tscn` iskeleti: düz koridor duvarları (sabit sayıda parça, aşağıda kalan parça yukarı taşınır), `GameCamera` ile sabit ileri görüş kuralı (`architecture.md` §3). `main.tscn`'de `TapTest` ve `TapHint` yerine `World/Run` gelir.
  *Kabul:* Kamera sabit hızla yukarı kayıyor, duvarlar kesintisiz; PC ve Redmi ekran görüntüsü.
- [x] **M1-04** 🤖 Player hareketi: sabit tırmanış, aktif duvara yerçekimi, yalnızca duvara tutunurken çevirme, girdi kuralları (her parmak, sahte fare yok sayılır; S-07), `Events.player_flipped`. Kamera artık oyuncuyu izler.
  *Kabul:* Çevirme PC'de ve Redmi'de güvenilir (ekransız deneme + adb dokunuşları). Gerçek iki başparmak denemesi adb ile taklit edilemediği için M1-14'te sen yaparsın (S-07 orada kapanır).
- [x] **M1-05** 🤖 Dokunma tamponu (havadayken yapılan dokunuş duvara değince uygulanır) + çevirme hissi parametreleri (`gravity_accel`, `max_side_speed`).
  *Kabul:* Duvara varmadan hemen önce yapılan dokunuş kaybolmuyor; süre `TuningConfig`'ten değişiyor.
- [x] **M1-06** 🤖 Ekran oranı testi: PC'de `6` tuşu pencereyi 16:9 → 20:9 → 4:3 arasında döndürür.
  *Kabul:* Her oranda oyuncunun üstündeki görüş mesafesi aynı (üç ekran görüntüsüyle ölçülü).
- [x] **M1-07** 🤖 Diken tehlikesi (pasif `Area2D`) + `Hurtbox` bileşeni → `Events.player_died(HAZARD)`.
  *Kabul:* Diken oyuncuyu tanımıyor; ölüm yalnızca sinyalle işleniyor; sahne denetimi temiz.
- [x] **M1-08** 🤖 `RunRng` (tohumlu RNG, `architecture.md` §8.2) + geçici engel yerleştirici: düz aralıklı dikenler, taraf `RunRng` ile seçilir. Dikenler tur başında oluşturulur ve geri dönüştürülür (tur sırasında `instantiate` yok). M2'de desen sistemiyle değişir.
  *Kabul:* Sonsuz ama basit bir engel akışı; aynı tohum aynı diziyi veriyor (günlükle).
- [x] **M1-09** 🤖 `GameManager` tur döngüsü: başla → öl → anında yeniden başla (`run_started`, `player_died`, `run_ended`).
  *Kabul:* Ölümden yeni tura < 0,5 sn (günlük zamanlarıyla ölçülü).
- [x] **M1-10** 🤖 Minimal HUD (`scenes/ui/hud.tscn`, ayrı sahne, yalnızca sinyal dinler): yükseklik ve oturum rekoru; metinler TR/EN anahtarlarla.
  *Kabul:* HUD dünyadaki hiçbir düğüme erişmiyor; sahne denetimi temiz.
- [x] **M1-11** 🤖 Canlı ayar paneli: `TuningConfig`'in `@export` alanlarından otomatik kaydırıcılar, "Kaydet" → `user://tuning_override.tres`. PC'de `1`, telefonda debug düğmesiyle açılır.
  *Kabul:* Oynarken değer değişiyor; kaydedilen dosyayı Claude okuyabiliyor.
- [x] **M1-12** 🤖 Debug tuşları: ölümsüzlük (`2`), çarpışma kutuları (`3`), yavaş çekim (`4`), anında yeniden başlama (`R`); telefonda debug panelinde aynı düğmeler.
  *Kabul:* Tuşlar `architecture.md` §13 tablosuyla uyumlu.
- [x] **M1-13** 🤝 Web dışa aktarma denemesi (arkadaşlara link). Barındırma: itch.io (D-12, ADR-027); sayfa herkese açık, şifresiz (kullanıcı kararı 2026-10-15, ADR-060): https://burak-sisci.itch.io/gravity-hopper. *(Claude'un kısmı tamam: Web ön ayarı, `tools/web_build.ps1`, zip, tarayıcı denemesi. Kalan: senin itch.io sayfasını açıp zip'i yüklemen. ⏸ Ertelendi, kullanıcı kararı 2026-10-08; istediğin zaman kaldığı yerden sürer, M1 kapısını beklemez.)*
  *Kabul:* Tarayıcıda oynanabilir bir link var.
- [x] **M1-14** 👤 His testi: PC + Redmi, ayar paneliyle "doğru his"i bul. Ayrıca iki başparmakla hızlı dokunuşlar: hiçbiri kaybolmamalı (S-07).
  *Kabul:* Beğendiğin değerler kaydedildi; iki başparmak denemesi geçti. *(2026-10-11: başlangıç değerleri değiştirilmeden kaydedildi. İki başparmak denemesi M2-18 oyun testinde geçti.)*
- [x] **M1-15** 🤖 Onaylanan değerleri kalıcı yap (`default_tuning.tres`, `state.json` → `approved_tuning`, GDD). *(Değerler zaten `.tres`'teydi; GDD §13.1 ve `approved_tuning` yazıldı, telefondaki kayıt dosyası silindi.)*
- [x] **M1-16** 🤝 Planlama Gözden Geçirmesi → 🚪 **Sen onaylamadan M2'ye geçilmez.** *(Gözden geçirme yapıldı 2026-10-11: M2 19 atomik göreve bölündü. Kapı, senin kararınla M2-19'daki birleşik kapıya taşındı (ADR-028); M1 orada M2 ile birlikte kontrol edilir. Ertelenen M1-13 kapıyı engellemez.)*

## M2 — Sonsuz ve adil

**Hedef:** Bitmeyen, adil ve giderek zorlaşan bir tırmanış.
*(M1 gözden geçirmesinde atomik hale getirildi, 2026-10-11. Şekiller hâlâ gri kutular; neon görünüm M3'te.)*

**Test altyapısı**

- [x] **M2-01** 🤖 gdUnit4 (sürümü sabit, CREDITS) + `tests/` yapısı + komut satırı koşucusu; `tools/check.ps1`'e 5. adım "testler". İlk testler `RunRng` için (aynı tohum aynı dizi, farklı tohum farklı dizi, `make_seed` 0 vermez).
  *Kabul:* Tam kontrol testleri çalıştırıyor; bilerek bozulan bir test `SORUN VAR` veriyor.
- [x] **M2-02** 🤖 M1 davranışlarının kalıcı testleri: M1'deki geçici deneme betikleri gdUnit4'e taşınır. Kapsam: tırmanışın tam sabit olması, yalnızca duvardayken çevirme, dokunma tamponu, girdi kuralları (sahte fare, iki parmak), debug düğmesine dokunuşun çevirme sayılmaması, ölümden yeni tura < 0,5 sn.
  *Kabul:* Testler geçiyor ve tam kontrolde çalışıyor.

**Desen sistemi**

- [x] **M2-03** 🤖 Desen parçası biçimi: `ChunkInfo` (zorluk, sektör aralığı, vuruş uzunluğu, etiketler), vuruş ızgarası (1 vuruş = 100 px), parça tasarım kuralları (`architecture.md` §8.2), bir örnek parça.
  *Kabul:* Örnek parça ızgaraya oturuyor; `ChunkInfo` değerleri testle okunuyor.
- [x] **M2-04** 🤖 `ObjectPool` + `ChunkSpawner`:
  - Parça havuzları, `RunRng` ile ağırlıklı seçim, kameranın 2 ekran önünü dolu tutma, havuza iade ve sıfırlama.
  - `SpikeSpawner` ve "Geçici engeller (M1)" ayarları kaldırılır.
  *Kabul:* Tur sırasında düğüm oluşturulmuyor (test: düğüm sayısı sabit); Redmi'de kesintisiz akış.
- [x] **M2-05** 🤖 Parça doğrulama aracı (`tools/`, `check.ps1`'e bağlı): Her parça, izinli her sektör hızında çözülebilir mi? Ölçütler: iki zorunlu çevirme arası ≥ geçiş süresi + tepki payı; engel ≥ 1,2 sn önceden görünür.
  *Kabul:* Bilerek çözülemez yapılan bir parçayı yakalıyor.
- [x] **M2-06** 🤖 İlk 12–15 desen parçası (yalnızca diken; S1–S2 zorluğu).
  *Kabul:* Doğrulama temiz; Redmi'de 2 dakikalık akış tekrar etmeden oynanıyor.

**Ritim ve sektörler**

- [x] **M2-07** 🤖 `Conductor`: BPM'den vuruş zamanı, `Events.beat`, kodla üretilen metronom sesi (dış varlık yok), parçaların vuruşa hizalanması. S-03 için ilk gecikme ölçümü.
  *Kabul:* Dikenler metronomla aynı anda geçiyor (günlük + kulak testi).
- [x] **M2-08** 🤖 `SectorDef` + S1–S3 kaynakları: ad anahtarları TR/EN, BPM, hız, uzunluk, izinli tehlikeler, zorluk aralığı, geçici palet. Sektör ilerleyişi ve hız basamağı (`climb_speed` `TuningConfig`'ten buraya taşınır). Debug `5` tuşu (sonraki sektör).
  *Kabul:* Her sektörde tırmanış hızı doğru (test); S1 → S2 → S3 geçiliyor.
- [x] **M2-09** 🤖 Sektör geçişi: "nefes alma" boşluğu, `Events.sector_entered`, HUD'da sektör afişi (TR/EN), geçici palet tonu.
  *Kabul:* Geçişte engel yok, afiş görünüyor (Redmi ekran görüntüsü).
- [x] **M2-10** 🤖 Zorluk eğrisi: sektör içi hedef zorluk, parça ağırlıkları, son N parçayı tekrar etmeme.
  *Kabul:* Sektör sonunda seçilen parçaların zorluk ortalaması başından belirgin yüksek (günlükle ölçülü).

**Yeni tehlikeler ve sistemler**

- [x] **M2-11** 🤖 Duvar boşluğu: parçalar boşluk aralıkları tanımlar, koridor o aralıkta duvarsız kalır. Koridordan düşme → `player_died(FELL)`. Coyote süresi (`TuningConfig`).
  *Kabul:* Boşluktan düşülüyor; boşluğa girdikten hemen sonraki çevirme kaybolmuyor (test).
- [x] **M2-12** 🤖 Veri bloğu ve vuruşa bağlı lazer kapısı + her biriyle en az 3 parça.
  *Kabul:* Doğrulama temiz; lazer vuruşla aynı anda açılıp kapanıyor.
- [x] **M2-13** 🤖 Glimmer: havuzlu toplanabilir (parça içinde), toplama alanı, `glimmer_collected`, `RunStats`, HUD sayacı, riskli yola yerleşim kuralı.
  *Kabul:* Toplama sinyalle HUD'a yansıyor; tur sonunda `RunResult.glimmers` doğru.
- [x] **M2-14** 🤖 `GrazeDetector` + kombo (2,5 sn zincir, ×2 / ×3), `near_miss` / `combo_ended`.
  *Kabul:* Kıl payı güvenilir algılanıyor, yanlış pozitif yok (test).
- [x] **M2-15** 🤖 `PressureSystem` + geçici çöküş duvarı görseli, `player_died(WALL)`, `wall_proximity_changed`; Glimmer ve kıl payı duvarı iter.
  *Kabul:* Sürünme, itme/çekme ve duvar ölümü çalışıyor (test + Redmi).
- [x] **M2-16** 🤖 Kalkan (test için debug ile verilir): tek darbeyi emer, 1 sn dokunulmazlık, duvarı çeker, `shield_changed`.
  *Kabul:* Tek darbeyi emiyor, duvarı çekiyor (test).
- [x] **M2-17** 🤖 Belirlenimcilik testi: aynı tohum + başlangıç sektörü → aynı parça dizisi ve konumları (gdUnit4).

**Kapanış**

- [x] **M2-18** 👤 Oyun testi: ilk 3 sektör. Zorluk adil mi, "bir tur daha" isteği doğuyor mu? Ayrıca M1'den kalanlar (ADR-028): iki başparmak denemesi (S-07) ve ilk his izlenimi. M2-07'den: metronom kulak testi (dikenler tıkla aynı anda mı geçiyor, tık geç mi kalıyor? S-03). *(2026-10-13: kullanıcı "her şey güzel görünüyor" dedi. Testte bulunan hızlı çift dokunuş sorunu düzeltildi, ADR-036.)*
- [x] **M2-20** 🤖 Müzik (kullanıcı isteği, 2026-10-13; M2-19'dan önce yapıldı): beş parça her turda rastgele, turun temposu parçanın (ADR-040). `MusicTrack` / `MusicCatalog`, `tools/music_prep.py` (ilk vuruşa kırpma, tam ölçü döngü), metronomun yerine parça, sektör geçişinde ızgara kesintisiz, doğrulayıcı her tempoda. *(Kulak testi geçti, 2026-10-13: "her şey güzel".)*
- [x] **M2-19** 🤝 Planlama Gözden Geçirmesi → 🚪 **Birleşik kapı: M1 + M2** (ADR-028). P-04 (planlama belgeleri) de burada kapanır. *(Gözden geçirme yapıldı 2026-10-13: belgeler düzeltildi, M3 20 atomik göreve bölündü, ADR-041. ✅ M1 + M2 senin tarafından onaylandı, 2026-10-13; P-04 kapandı; D-05 kararı ADR-042.)*

## M3 — Görsel ve işitsel kimlik

**Hedef:** Oyunun profesyonel göründüğü ve duyulduğu an.
*(M2 gözden geçirmesinde atomik hale getirildi, 2026-10-13; ADR-041.)*

- Görünüş veriyle kurulur: palet, bileşen ve shader değerleri. Sonradan istenen görünüş yeniden yapılandırması (bkz. "Sonra") kodu değil veriyi değiştirsin.
- Yeni her efekt Redmi'de denenmeden bitmiş sayılmaz (.clauderules §6). Ölçüt: 60 FPS'te kare süresi ≤ 10 ms.
- Görsel değişiklikler çarpışma kutularına dokunmaz; parça doğrulaması aynı sonucu verir.

**Neon altyapısı**

- [x] **M3-01** 🤖 Neon bileşenleri: `glow_bench.gd` tekniğinden yeniden kullanılabilir `NeonLine` (çizgi + parlama kopyaları) ve `NeonShape` (şekil + ışık lekesi). Parlama katman sayısı efekt kalitesine göre değişir (`Settings.effect_quality`). Ölçüm sahnesi `glow_bench.tscn` bu bileşenlerle yeniden kurulur.
  *Kabul:* Ölçüm sahnesi aynı görünüyor; Redmi'de kare süresi M0-09 ölçümüyle aynı; kalite seviyesi katman sayısını değiştiriyor (test).
- [x] **M3-02** 🤖 `SectorPalette` kaynağı: çevre, vurgu, arka plan. Tehlike kırmızısı, Glimmer yeşili ve oyuncu beyazı sabittir. S1–S3 için geçici paletler (GDD §12 tonları). `SectorDef.ambient_color` ve `Corridor.set_tint` bunun yerine geçer; sektöre girişte yumuşak geçiş.
  *Kabul:* S1→S2→S3'te renkler paletten geliyor; hiçbir çevre rengi kırmızı ya da yeşil değil (test).
- [x] **M3-03** 🤖 Neon koridor duvarları: kenar çizgileri `NeonLine`, boşluk kenarlarında temiz kesik, vuruşta hafif nabız. Sesi kapalı oynayan da ritmi görsün (GDD §16).
  *Kabul:* Boşluk kenarı görselde ve çarpışmada aynı yerde (test); S1 ve boşluklu S2'nin Redmi ekran görüntüsü.

**Varlık görselleri**

- [x] **M3-04** 🤖 Çekirdek: beyaz neon elmas + ışık lekesi; iz (`Line2D`: geçmiş konumlar, genişlik eğrisi, renk geçişi); neon kalkan halkası.
  *Kabul:* İzin uzunluğu ekran yenileme hızından bağımsız (60 ve 120 Hz'de aynı, test); Redmi ekran görüntüsü.
- [x] **M3-05** 🤖 Diken ve veri bloğu: sivri kırmızı neon diken; köşeli blok ve süzülme hissi (yalnızca görsel, ADR-035).
  *Kabul:* Çarpışma kutuları değişmedi (doğrulama aynı); Redmi ekran görüntüsü.
- [x] **M3-06** 🤖 Lazer ve Glimmer: lazerin yanık ve sönük hâli, yanmadan hemen önce bir uyarı ışıması (oyuncu ne zaman yanacağını görebilmeli); yuvarlak, yeşil, parıldayan Glimmer. Şekil dili denetimi (GDD §6).
  *Kabul:* Lazer görüntüsü çarpışmayla aynı karelerde yanıyor (test); gri tonlu kare yakalamada tehlike, Glimmer ve oyuncu yalnızca şekilden ayırt ediliyor.

**Dünya ve geçişler**

- [x] **M3-07** 🤖 Arka plan: veri ağı shader'ı (ızgara + yavaş paralaks), vuruşta nabız; düşük kalitede düz renk.
  *Kabul:* Redmi'de kare süresi ve GPU doluluğu ölçüldü (≤ 10 ms); üç kalite seviyesinin ekran görüntüsü.
- [x] **M3-08** 🤖 Sektör geçişinde renk dalgası: yeni palet aşağıdan yukarıya yayılır, afiş dalgayla gelir (GDD §12).
  *Kabul:* Kare dizisinde dalga aşağıdan yukarıya ilerliyor; geçişte engel yok (mevcut test).
- [x] **M3-09** 🤖 Çöküş duvarı: glitch görseli (shader, kaliteye bağlı; yalnızca duvarın alanında, tam ekran değil: M3-07 ölçümü) + yaklaşma vinyetinin inceltilmesi.
  *Kabul:* Duvar yakınken engeller okunuyor (Redmi ekran görüntüsü); kare süresi ölçüldü.

**Oyun hissi**

- [x] **M3-10** 🤖 Kamera sarsıntısı (travma² × gürültü, yalnızca görsel) + ölümde kısa donma.
  *Kabul:* Ölümden yeni tura hâlâ < 0,5 sn; sarsıntı oyuncunun üstündeki görüş mesafesini değiştirmiyor (testler).
- [x] **M3-11** 🤖 Sıkışma-uzama (çevirme ve iniş, yalnızca görsel) + havuzlu parçacıklar (`CPUParticles2D`): iniş kıvılcımı, Glimmer patlaması, ölüm patlaması.
  *Kabul:* Tur sırasında düğüm sayısı sabit (test); Redmi'de kare süresi ölçüldü.
- [x] **M3-12** 🤖 Kıl payı geri bildirimi: yavaş çekim (0,5×, 0,25 sn), zincirin ilk halkasında ve kombo eşiklerinde; müzik de aynı oranda yavaşlar. "KIL PAYI!" yazısı (TR/EN) ve kombo göstergesi (×2 / ×3).
  *Kabul:* Yavaş çekimde müzik kaymıyor (günlük); harita değişmiyor (belirlenimcilik testi); yazı iki dilde.
- [x] **M3-13** 🤖 Hız hissi: hız çizgileri ve uzayan iz, sektör hızıyla yoğunlaşır (GDD §13).
  *Kabul:* S1 ile S3'ün kare yakalamasında fark görünüyor; Redmi'de kare süresi ölçüldü.
- [x] **M3-14** 🤖 Rekor çizgisi: dünyada, rekor yüksekliğinde parlayan yatay çizgi (GDD §8). Şimdilik oturum rekoru; kalıcı rekor M4'te.
  *Kabul:* Çizgi rekor yüksekliğinde (test); dünya HUD'a erişmiyor (sahne denetimi).

**Ses**

- [x] **M3-15** 🤖 Ses efektleri (insan yapımı, ücretsiz kütüphanelerden: Kenney CC0, gerekirse Freesound yalnızca CC0 / CC-BY; ADR-042): `AudioManager` efekt havuzu (sabit sayıda çalar, tur sırasında düğüm oluşturulmaz), olay → ses eşlemesi bir veri kaynağında. İlk set: çevirme, tutunma, Glimmer, kıl payı, kombo eşiği, kalkan kırılması, ölüm, sektör geçişi, rekor kırma. `CREDITS.md`.
  *Kabul:* Her olay doğru sesi çalıyor (test); ses düzeyleri müzikle dengeli (ölçüm); Redmi günlüğünde hata yok.
- [x] **M3-16** 🤖 Gerilim: çöküş duvarı yaklaştıkça müziğe alçak geçiren süzgeç (boğuklaşma) ve gerilim sesi (GDD §14).
  *Kabul:* Süzgeç duvarın yakınlığıyla değişiyor (test); Redmi'de sesli deneme.
- [x] **M3-21** 🤖 Özgün müzik (kullanıcı isteği, 2026-10-20: "yeterince akıcı değil; sen kendin Age of Empires'takine benzer bir müzik üret"): Claude besteler, CC0 gerçek enstrüman kayıtlarıyla (VCSL, VSCO 2 CE) kodla seslendirir ve mikse eder; eski beş parçanın yerine.
  *Kabul:* Parçalar tam ölçülük, dikişsiz döngü ve vuruş ızgarasında (test); tempolar doğrulayıcıdan geçiyor; ses düzeyi efektlerle dengeli (ölçüm); `CREDITS.md` güncel; Redmi'de çalıyor, günlük temiz.

**Kimlik ve kapanış**

- [x] **M3-17** 🤝 Font (S-06) ve kesin sektör renkleri: Claude 2–3 font adayı (SIL OFL, Türkçe karakterli) ve palet seçeneklerini telefon ekran görüntüleriyle sunar, sen seçersin.
  *Kabul:* Seçilen font `assets/fonts/`'ta ve `CREDITS.md`'de; paletler kesin, GDD §12 güncel.
- [x] **M3-18** 🤖 HUD stili: seçilen font, neon yazılar (yükseklik, rekor, Glimmer, sektör afişi, kombo).
  *Kabul:* Üç ekran oranında ekran görüntüsü (`6` tuşu); HUD dokunuşu yutmuyor (test).
- [x] **M3-19** 🤖 Redmi'de performans kontrolü: en yoğun sahne (S3, bütün efektler), üç kalite seviyesi.
  *Kabul:* Yüksek kalitede 60 FPS'te kare süresi ≤ 10 ms; ölçüm tablosu `architecture.md` §16'da. Sektör geçişindeki renk dalgası da ölçülür (M3-08'de en kötü durumda ≈ +0,5–1 ms). Çöküş duvarı ekrandayken de ölçülür (M3-09 tezgâhında ≈ +0,5–0,8 ms; tezgâhın toplamı 10,9–11,3 ms). Oyunun HUD'u tek başına ≈ 1 ms GPU (M3-09 ölçümü): ölçüt tutmazsa ilk bakılacak yer (M3-18).
- [x] **M3-20** 🤝 Oyun testi (sesi açık ve kapalı: ritim görüntüden de hissediliyor mu?) + Planlama Gözden Geçirmesi → 🚪
  ✅ M3 senin tarafından onaylandı, 2026-10-21 ("denemeler başarılı").

## M4 — Meta döngü

**Hedef:** Her turun sonunda elinde bir şey kalması.
*(M3 gözden geçirmesinde atomik hale getirildi, 2026-10-21; ADR-066.)*

- Menüler ve ekranlar M5'te gelir. M4'teki ilerleme, debug panelinin **İlerleme** sayfasıyla denenir (M4-03'ten itibaren; cüzdan, yükseltme satın alma, iz kuşanma, başlangıç sektörü, kaydı sıfırlama). Bu sayfa yalnızca debug yapısında var.
- Oynanış yükseltmeleri haritayı değiştirmez: aynı tohum aynı parça dizisini verir (belirlenimcilik testi). Etkiler tur başında `Run`'a tek bir yükleme olarak verilir; günlük meydan okumada (M7-03) bu yükleme boş verilir.
- Ekonomi değerleri veride durur (`data/upgrades/`, `data/trails/`); sayılar M4-14'teki simülasyonla dengelenir.

**Kayıt ve cüzdan**

- [x] **M4-01** 🤖 `SaveManager`: şema 1 (`architecture.md` §11.2), yayın yapısında şifreli, debug yapısında düz JSON; atomik yazma (`.tmp` → geri okuma → `.bak` → `.dat`), yükleme sırası (`.dat` → `.bak` → yeni kayıt), sürüm geçişi zinciri, eksik alanların varsayılanla tamamlanması.
  *Kabul:* Testler: yazıp okuma; bozuk `.dat`'ta `.bak`'tan, ikisi de bozuksa yeni kayıtla açılış; yarıda kalan `.tmp` eski kaydı bozmuyor; şifreli dosya düz metin değil; eski sürümlü kayıt yükseltiliyor. Redmi'de kayıt dosyası oluşuyor.
- [x] **M4-02** 🤖 `Progression` ve kalıcı rekor: cüzdan, rekor, en yüksek sektör ve istatistikler kayıttan yüklenir. Tur sonunda kazanç hesaplanır (toplanan Glimmer + sektör tamamlama bonusu 25 × sektör numarası) ve kaydedilir; uygulama arka plana geçince ve kapanırken de kaydedilir. Oturum rekoru (`GameManager.best_height_m`) kalkar: rekor çizgisi ve HUD'un rekor satırı kalıcı rekordan gelir.
  *Kabul:* Kazanç hesabı ve kayıt testte. Redmi'de oyun kapatılıp açılınca rekor çizgisi ilk turda yerinde, cüzdan korunuyor (günlük).
- [x] **M4-03** 🤖 Yükseltme verisi ve satın alma: `UpgradeDef` (`data/upgrades/*.tres`; GDD §10'daki seviye maliyetleri ve etkileri) + katalog, `Progression.buy_upgrade(id)` (cüzdan yetmezse ya da en üst seviyedeyse olmaz), `Events.upgrade_purchased`. Debug paneline **İlerleme** sayfası: cüzdan, seviyeler, satın alma, +1000 Glimmer, kaydı sıfırlama.
  *Kabul:* Satın alma kuralları ve maliyetlerin GDD ile aynı olduğu testte. Redmi'de panelden alınan seviye uygulama yeniden açılınca duruyor.

**Yükseltme etkileri**

- [x] **M4-04** 🤖 Mıknatıs ve Glimmer Çarpanı: mıknatıs yarıçapına (90–250 px) giren Glimmer'lar oyuncuya doğru akar; Glimmer Çarpanı tur sonu kazancını artırır (+%10 / seviye).
  *Kabul:* Seviye arttıkça daha uzaktaki Glimmer toplanıyor, harita değişmiyor, tur sırasında düğüm oluşmuyor (test); çarpan testte; Redmi'de çekim görünüyor.
- [x] **M4-05** 🤖 Kalkan yükseltmesi: 1. seviyede tur kalkanla başlar; 2.–5. seviyede kırılan kalkan 1500 / 1200 / 900 / 600 m sonra yenilenir.
  *Kabul:* Başlangıç kalkanı ve yenilenme mesafesi testte; günlükte `shield_changed`.
- [x] **M4-06** 🤖 Başlangıç Sıçraması: tur başında dokunulmaz, hızlı bir sıçrama (100–500 m), yoldaki Glimmer'ları toplar. Bitince oyuncu bir duvara iner ve müziğin vuruşuyla hizalı devam eder.
  *Kabul:* Sıçrama boyu seviyeyle değişiyor, sıçramada ölüm yok, sonrasında dikenler yine vuruşta geçiliyor, harita aynı (testler); Redmi'de deneme.
- [x] **M4-07** 🤖 İkinci Şans ve diriliş (GDD §7): ölümde, hak varsa, yakındaki tehlikeler temizlenir, çöküş duvarı geri itilir, 2 sn dokunulmazlık verilir, müzik sürer; tur başına en çok 1 ücretsiz diriliş. Sonuç ekranı gelene kadar diriliş kendiliğinden olur (M5-03'te düğmeye bağlanır).
  *Kabul:* Dirilişten sonra tur sürüyor, ikinci ölüm turu bitiriyor, tur sırasında düğüm oluşmuyor (test); günlükte `player_revived`.

**Kozmetik ve ilerleme**

- [x] **M4-08** 🤖 Kozmetik izler: `TrailDef` (`data/trails/`; renk geçişi, kalınlık, parlama). 4–6 satın alınan iz (300–3000 Glimmer) ve başarım izleri (Büyük Depolama Birimi, toplam 500 kıl payı; 7 günlük seri M7-03'te). Satın alma ve kuşanma; çekirdek beyaz kalır.
  *Kabul:* Satın alma, kuşanma ve başarımla açılma testte; kuşanılan iz turda görünüyor (Redmi ekran görüntüsü, iki iz).
- [x] **M4-09** 🤖 Sektör kontrol noktaları: ulaşılan her sektörün başı açılır ve kaydedilir. Tur seçilen açık sektörden başlar (seçim şimdilik İlerleme sayfasında, menüde M5-02); skor mutlak yükseklikten sayılır.
  *Kabul:* S2'ye varınca S2 açılıyor, kilitli sektör seçilemiyor, seçim uygulama yeniden açılınca duruyor (test).

**İçerik: S4, S5 ve final**

- [x] **M4-10** 🤖 Yeni tehlikeler: dönen şekil (vuruş temposunda dönen köşeli engel) ve hareketli blok (duvarlar arasında ritimle gidip gelen). Görüntü çarpışmayla aynı adımda; parça doğrulayıcısı hareketli tehlikeleri vuruş vuruş dener.
  *Kabul:* Görüntü ve çarpışma her 120 Hz adımında aynı (test); doğrulayıcı geçilemeyen hareketli deseni yakalıyor (test); varlık galerisinde Redmi ekran görüntüsü.
- [x] **M4-11** 🤖 S4 ÇEKİRDEK: `SectorDef` (18 m/sn, 1750 m, duvar sürünmesi 0,675 m/sn), eflatun palet (renk kuralına uygun, rekor sarısından ayrı), yeni tehlikeli desen parçaları, zorluk aralığı.
  *Kabul:* Doğrulayıcı her tempoda geçiyor; S3 → S4 geçişi testte; Redmi'de S4 ekran görüntüsü ve kare süresi.
- [x] **M4-12** 🤖 S5 BOZULMA: `SectorDef` (20 m/sn, 2500 m, 0,8 m/sn), beyaz + glitch paleti (renk kayması yalnızca kendi alanında, kaliteye bağlı), bütün tehlikeleri karıştıran yoğun desenler.
  *Kabul:* Doğrulayıcı geçiyor; Redmi'de S5'te yüksek kalitede kare süresi ≤ 10 ms.
- [x] **M4-13** 🤖 Büyük Depolama Birimi ve Taşma: 7500 m'de final anı (afiş, renk patlaması, ses; başarım izi açılır), ardından sonsuz Taşma modu (22 m/sn tavan, döngüsel palet, önceki sektörlerin desenlerinden remiks).
  *Kabul:* Final 7500 m'de bir kez oynuyor ve başarım izi açılıyor; Taşma'da hız tavanı ve ≥ 1,2 sn görüş kuralı tutuyor (test); Redmi'de ölümsüz turla final anının görüntüsü.

**Denge ve kapanış**

- [x] **M4-14** 🤖 Ekonomi simülasyonu (`tools/`): beceri profillerine göre tur kazançları → "kaç turda ne alınır?". Değerler GDD §9.3 hedeflerine çekilir: ilk yükseltme 2.–3. turda, hepsi yaklaşık 2 haftada (≈ 22.000 Glimmer).
  *Kabul:* Simülasyon tablosu `architecture.md`'de, hedefler tutuyor; değişen değerler GDD'de.
- [x] **M4-15** 🤝 Oyun testi ("bir tur daha" döngüsü, İlerleme sayfası, S4–S5, final) + Planlama Gözden Geçirmesi → 🚪 (kullanıcı onayı 2026-11-08: "m4-15'i onaylıyorum"; İlerleme sayfaları "iyi")
- [x] **M4-16** 🤖 Glimmer yoğunluğu (kullanıcı kararı 2026-11-08, kapıda): parçalara riskli yollarda Glimmer dizileri eklenir, her Glimmer +1 sayar (`glimmer_value` 1); S1'de ≈ saniyede bir, yoğunluk üst sektörlerde artar (GDD §9.1). Tempo M4-14 benzetimiyle yeniden GDD §9.3'e çekilir.
  *Kabul:* Doğrulayıcı her Glimmer'ı adil ve riskli yolda buluyor; Glimmer tehlike çizimine binmiyor (ölçülür, test); ekonomi hedef testi `glimmer_value` 1 ile geçiyor; Redmi'de en yoğun sektörde kare süresi bozulmuyor.

## M5 — Arayüz ve akış

**Hedef:** Oyun baştan sona, menüleriyle birlikte oynanıyor.

**Akış (M4 Planlama Gözden Geçirmesi, ADR-086):** İlk açılışta menü yok, oyun doğrudan başlar (GDD §18); FTUE bitince açılışlar ana menüden. Ölüm → sonuç ekranı → "Tekrar" (yeni tur) ya da "Menü". Ekranlar `Main/UI` içinde tek tek açılır, hepsi `Events` ile konuşur (.clauderules §3). Her ekran için ortak ölçülü kabul (*UI kabulü*): beş en-boy oranında (9:16, 9:19,5, 9:21, 3:4, 4:3; M6-02'den beri 11 oran) görünür öğeler çakışmıyor ve ekranın içinde; her düğme ≥ 48 dp, komşu düğmeler arası ≥ 8 dp; metin kontrastı ≥ 4,5 (büyük metin ≥ 3); TR ve EN metinler gerçek fontla kutusuna sığıyor; Redmi'den ekran görüntüsü.

- [x] **M5-01** 🤖 `GameManager` durum makinesi ve sahne geçişleri: izinli geçiş tablosu (`BOOT → MENU → RUNNING ⇄ PAUSED → RESULTS → RUNNING | MENU | SHOP`), izinsiz geçiş reddedilir ve debug günlüğüne yazılır; durum değişimi `Events.app_state_changed` ile duyurulur; `Main` duruma göre dünyayı kurar / bekletir. Ekranlar gelene dek geçici akış sürer (ölümden sonra kendiliğinden yeni tur).
  *Kabul:* Her izinli ve izinsiz geçiş testte; `Main` menü durumunda tur başlatmıyor, "Başla" niyetiyle başlatıyor (test); ölümden yeni tura süre Redmi'de bozulmuyor (≤ 400 ms, şimdi 370–381 ms).
- [x] **M5-02** 🤖 Ana menü (GDD §20): Başla, sektör seçimi (yalnızca açık kontrol noktaları, M4-09), Yükseltmeler, İzler, Ayarlar; Günlük düğmesi M7-03'te. Ortak arayüz parçaları burada kurulur: neon düğme (`NeonButton`, Exo 2, `NeonLabel` görünümü), ekran açma / kapama, düğme dokunuşunun oyuncuyu çevirmemesi.
  *Kabul:* UI kabulü; menüdeki dokunuş oyuncuyu çevirmiyor (test); kilitli sektör seçilemiyor (test); seçilen sektör kayda geçiyor ve tur oradan başlıyor.
- [x] **M5-03** 🤖 Sonuç ekranı (GDD §20): yükseklik, rekor durumu ("YENİ REKOR" ya da "rekora X m"), kazanılan Glimmer (toplanan + sektör bonusu + Çarpan, `Earnings` ile), büyük "Tekrar" (tek dokunuş), "Yükseltmeler", "Menü". İkinci Şans hakkı varsa "Dirilt" düğmesi (`Events.revive_requested`); `AUTO_REVIVE_DELAY` ve `AUTO_RESTART_DELAY` geçici akışları kalkar (M4-07). Reklamlı diriliş yeri M7-05'e ayrılır.
  *Kabul:* UI kabulü; ekrandaki kazanç `Progression` cüzdanına eklenenle aynı (test); "Dirilt" yalnızca hak varken görünüyor ve tur kaldığı yerden sürüyor (test); "Tekrar"dan yeni turun ilk karesine Redmi'de ≤ 400 ms.
- [x] **M5-04** 🤖 Yükseltmeler ve izler ekranları (GDD §10, §11; mantık M4-03 / M4-08'de): kartlar mevcut seviye, sonraki etki, maliyet; alınamayan kart soluk; izlerde kuşanma ve kilit koşulu. Debug İlerleme sayfası yalnızca debug'da kalır.
  *Kabul:* UI kabulü (en uzun etki metni dahil); satın alma ve kuşanma `Progression`'daki gibi (test); cüzdan yetmezken düğme kapalı (test); iz önizleme renkleri OKLab ile mevcut iz testinden geçiyor.
- [x] **M5-05** 🤖 Ayarlar: müzik, efekt, titreşim, dil, efekt kalitesi, 60 FPS sınırı, Hakkında; başka cihazlarda gerekirse ses kaydırma (S-03). Değişiklik hemen uygulanır ve `user://settings.cfg`'ye yazılır.
  *Kabul:* UI kabulü; her ayar kaydedilip yeniden açılışta geri geliyor (test); dil değişince açık ekranın bütün metinleri yeniden yazılıyor (test); ses kaydırıcısı 0'da ilgili veri yolu sessiz (ölçülür).
- [x] **M5-06** 🤖 Duraklatma (HUD'da sağ üst düğme) + arka plana geçince otomatik duraklatma ve kayıt; devamda 3-2-1 geri sayım, müzik vuruşa yeniden kilitlenir.
  *Kabul:* Duraklatmada fizik ve müzik duruyor, devamda müzik–vuruş farkı ≤ 1 kare (ölçülür); arka plana geçişte kayıt yazılıyor (test); duraklat düğmesi ≥ 48 dp ve oyuncuyu çevirmiyor.
- [x] **M5-07** 🤖 İlk açılış deneyimi (GDD §18): menüsüz doğrudan oyun, metinsiz nabızlı "dokun" eli (`tap_hint.tscn`), ilk parça uzun boş duvar + tek diken, ilk ölümden sonra "Yükseltmeler" düğmesi parlar; FTUE bitti bayrağı kayda yazılır.
  *Kabul:* Boş kayıtla açılış menüsüz tura giriyor, bayraklı kayıtla menüye (test); ilk parça benzetimde tepki süreli botla geçiliyor; el ikonu ilk dokunuşta kayboluyor (test).
- [x] **M5-08** 🤖 Titreşim (GDD §19): çevirmede çok hafif, kıl payında kısa, ölümde belirgin; ayardan kapanır.
  *Kabul:* Olay → titreşim süresi tablosu testte; ayar kapalıyken hiç çağrı yok (test); Redmi'de `adb` günlüğünden titreşim çağrıları sayılıyor.
- [x] **M5-09** 🤖 Hakkında / lisanslar ekranı: Godot MIT lisans metni (zorunlu) ve `CREDITS.md`'deki her dış varlık.
  *Kabul:* `CREDITS.md`'deki her satır ekranda (test, katalog dolaşılır); Godot lisans metni `Engine.get_license_text()`'ten; kaydırma ve UI kabulü.
- [x] **M5-10** 🤖 Menü müziği ve arayüz sesleri (GDD §19): özgün menü parçası (`tools/music/`, ADR-065) ve düğme / satın alma / rekor sesleri; menü ↔ tur müzik geçişi.
  *Kabul:* Menü parçası öbür parçalarla ±1 LU, tepe ≤ −1 dBTP (ölçülür); yeni efektler M3-15 düzey kurallarında (test); geçişte boşluk ya da çakışma yok (ölçülür).
- [x] **M5-11** 👤 Türkçe ve İngilizce metinlerin gözden geçirilmesi
- [x] **M5-12** 🤝 İlk kez açan biri gibi test + Planlama Gözden Geçirmesi → 🚪 ✅ M5 senin tarafından onaylandı, 2026-11-22 (ADR-102).

## M6 — Cihaz uyumu ve performans

**Hedef:** Farklı telefonlarda aynı kalite.

- [x] **M6-01** 🤖 Güvenli alan (çentik, yuvarlak köşe). *Yeniden açıldı (ADR-102), kapandı (ADR-108).*
  *Kabul:* UI kabulü iki kötü profilde de geçiyor: (a) üst 150, yan ve alt 60 px; (b) üst 150, yan ve alt 40 px + 150 px köşe. Sütunlar daralır, dokunma hedefleri ≥ 144 px kalır (ölçek küçültülmez); profil küçültülürse test düşer. `Main`'e sıfırdan farklı pay verilen test var; `_apply_safe_area` çağrısı kaldırılınca düşer. Redmi ekran görüntüsü okuma kipi kapalıyken alınır.
- [x] **M6-02** 🤖 Ekran oranı matrisi: 16:9, 18:9, 20:9, 21:9, 4:3, katlanabilir
  *Kabul:* 11 oranda yerleşim ve oyun dünyası testi (ADR-100). Sığma ve kontrast tek oranda (ADR-102).
- [x] **M6-03** 🤖 Performans ölçümü + indirme boyutu (hedef < 40 MB). *Kapandı (ADR-109); dalga ve takılma kümesi ölçütün üstünde, M6-11 ve M6-10'a devredildi.*
  *Kabul:* Redmi'de yükseltmesiz, duvar karelerin ≥ %95'inde ekranda: S3–Taşma'nın her biri üç kalitede, sektör giriş dalgası ayrı (en az 3 örnek). S3 M3-19 ile, S5 ve Taşma M4-13 ile karşılaştırılır, S4 yeni taban; yüksek ≤ 10 ms, p95 ve takılma sayısı M3-19 ile yan yana. En büyük mimari < 40 MB (`size_report.py`).
- [x] **M6-10** 🤖 Takılma kümesi (S-09). *Kapandı (ADR-110): neden oyunun dışında (başka uygulamaların CPU yükü 8 çekirdeği dolduruyor), yapay yükle kanıtlandı; oyunda giderilemez, sayılarla yazıldı.*
  *Kabul:* 2026-11-21'deki küme (uygulama açılışından 56,5–67,1 sn, tur başından 52,6–63,1 sn; 11 kare 29–75 ms) aynı koşulda 3 kez denenir (tohum sabitlenemez); nedeni bulunup giderilir ya da yinelenmediği sayılarla yazılır.
- [x] **M6-04** 🤖 Android emülatöründe düşük seviyeli cihaz profili testi. *Kapandı (ADR-111): 720p / 2 GB'da açılış, menü ve 334 sn'lik tur çökmeden, bellek 283 → 303 MB; ARM yapısı emülatörün çevirmeninde düştüğü için geçici x86_64 yapısıyla.*
  *Kabul:* 720p, 2 GB profilde açılış, menü ve 5 dk tur çökmeden; kare süresi ve bellek yazılır (emülatör GPU'su gerçek cihaz sayılmaz). Yeni lisans kabulü gerekirse kullanıcıya bırakılır.
- [x] **M6-11** 🤖 Zayıf cihazda efekt kalitesi (M6-03 ve M6-04'ün ölçümleriyle). *Kapandı (ADR-112): oyuncu seçmediyse 30 sn boyunca 50 FPS altı kaliteyi bir kademe düşürür; ölçülen koşullar tetiklemiyor (test), oyuncunun seçimi ezilmiyor (test); dalga değişmedi.*
  *Kabul:* Varsayılan kalite ya da otomatik düşürme kuralı ölçüme dayanır ve testte; oyuncunun seçtiği ayar hiç ezilmez.
- [x] **M6-05** 🤖 Pil ve ısınma kontrolü. *Üst katmansız (D-15: A, ADR-114): kümesiz evrelerde 9,11 → 9,45 ms (+%3,6), iki ölçüt de tutuyor. İlk ölçümde (ADR-113) oyunun üstünde odak aracının iki göstergesi vardı: 10,20 → 10,41 ms; göstergelerin payı ≈ 1 ms. Pil tüketimi kablosuz ölçüm istiyor, kullanıcıya bırakıldı.*
  *Kabul:* 30 dk turda sıcaklık ve kare süresi dakikada bir; son 5 dk'nın ortalaması ilk 5 dk'dan en çok %10 kötü ve ≤ 10 ms. Telefon ayarı değiştirilmez; pil tüketimi kablosuz ölçüm istiyorsa kullanıcıya bırakılır.
- [x] **M6-06** 🤖 Uygulama ikonu ve açılış ekranı
  *Kabul:* Özgün; uyarlanabilir ikonda ana şekil 66/108 güvenli alanda; 48 dp'de şekil–zemin kontrastı ≥ 3; açılışta beyaz kare yok (ölçülür). Zevk kullanıcıya bırakılır. Motor yüklenirken görünen boot ekranı (`application/boot_splash`) burada düz zeminle kurulur; stüdyo logosu oraya konacaksa M6-13 değiştirir ve beyaz kare ölçüsünü yeniden çalıştırır.
  *Durum (2026-11-30, ADR-115):* İkon ve düz boot ekranı tamam, ölçüler testte (güvenli alan 31,1 / 33 dp, 48 dp kontrast ≥ 5,48). Sistem açılış ekranı açık temada beyaz (`tools/phone_launch.py`, Redmi); düzeltme Gradle ister: karar D-16.
  *Durum (2026-12-15, ADR-118):* İkon kullanıcının tasarımıyla değişti (mercan zemin, gece dairesi, altıgenler, iki çekirdek); ölçüler katman katman testte (güvenli alan 33,3 / 33,4 dp, 48 dp'de daire ↔ zemin ≥ 3,13, çizgiler ↔ daire %5'lik dilimde 3,95). Kapanış hâlâ D-16'yı bekliyor.
  *Durum (2026-12-16, ADR-119):* Tamam. D-16 = B: Gradle açıldı (M7-01). Dışa aktarmada tema yeniden yazılıyor, açılış zemini `#ff050a1a` (eski APK'da `@mipmap/icon_background`). Emülatör (Android 16, açık tema, `phone_launch.py --serial`): yeni yapı 0/5 turda beyaz; eski yapı aynı koşulda 16 beyaz kare (≈ 2,3 sn, payı 0,93). Redmi'de bakış `standard_queue`'da.
- [x] **M6-13** 🤝 Stüdyo giriş ekranı (BEŞ Studio; kullanıcı isteği 2026-11-23, ADR-105, ADR-117). Plan JPEG'den 2–3 tasarımdı; kullanıcı 2026-12-15'te ekibin açılış animasyonunu verdi, logo tasarımın vektör yollarından çizilir. Ölçüm emülatörde; Redmi ölçümü ve his `standard_queue`'da.
  *Kabul:* İki parça. **Boot ekranı** (motor yüklenirken, dokunuş almaz): logo kullanılırsa beyaz kare yok, zemin oyun sahnesine renk sıçraması olmadan geçer (ölçülür). **Oyun içi giriş sahnesi:** ekranda kalma süresi veride (`TuningConfig`) ve testte sınırlı; tek dokunuş sahneyi geçer (test); arka plandan dönüşte gösterilmez (test); logo 11 oranda güvenli alanda, tam görünür (UI kabulü). **Bekleme:** dokunuş gönderilmeden, uygulamanın açılmasından ilk oynanabilir kareye (menünün ya da ilk açılışta turun ilk çizilen karesi, günlükten) süre Redmi'de, değişiklikten önce aynı yolla ölçülen tabana göre 5 açılışın ortancasında en çok giriş süresi + 0,5 sn fazla (kullanıcı kararı 2026-12-15: tasarım tam uzunluğuyla, 0,93 × 6 = 5,58 sn; önceki ölçüt 1 sn idi, ADR-117); logo–zemin kontrastı ≥ 3; geçişlerde beyaz kare yok (ölçülür); indirme boyutu < 40 MB kalır (bugün 0,61 MB pay); oyuna giren logo CREDITS ve Hakkında kataloğuna işlenir. Hareketin ve sürenin hissi sana bırakılır.
- [x] **M6-12** 🤖 Çöküş duvarı dengesi (D-13; kullanıcı kararı 2026-11-23, ADR-104)
  *Kabul:* Mıknatısın çektiği Glimmer duvarı itmez, cüzdana yine girer (test); gerilim başlangıcı 11 oranda aynı mesafede (test); gerilim başlangıç mesafesi tek bir `TuningConfig` değeri (başlangıç önerisi bugünkü 20:9 değeri, 20 m); S4–S6 sürünmesi benzetimle kalibre edilir. Görevin başında Claude, sektör başına sayısal hedef bantları önerir (düzenli oyuncu mıknatıssız: duvarın göründüğü süre ve en çok yakalanma oranı; tam mıknatısla: duvarın en az göründüğü süre) ve onayına sunar (gözden geçir notu); kalıcı test bu bantların dışında düşer. Eski ve yeni değerler (ADR-104 tabanı) yan yana yazılır; parça doğrulaması ve ekonomi hedef testi geçer.
  *Durum (2026-11-30, ADR-116):* Tamam. Sürünme S4 0,675 → 0,6, S5 ve Taşma 0,8 → 0,65; gerilim 20 m'de (`wall_tension_distance`). Bantlar ve "yoldaki Glimmer" yorumu gözden geçir notuyla kuyrukta.
- [x] **M6-07** 👤 🔔 **Google Play Console hesabını aç** (25 $; kimlik doğrulaması günler sürebilir)
- [x] **M6-08** 👤 Tanıdıkların telefonlarında test (APK / web linki)
- [x] **M6-09** 🤝 Planlama Gözden Geçirmesi → 🚪 (kullanıcı onayı 2026-12-16)

## M7 — Sosyal katman ve gelir

**Hedef:** Oyuncuların yarışması ve oyunun gelir getirmesi.

- [x] **M7-01** 🤖 Gradle derlemesi + Android derleme şablonu (ADR-119: `android/` depoda değil, `deploy.ps1` yoksa kurar; yayın APK'sı cihaz başına 39,24 MB)
- [ ] **M7-02** 🤖 Play Games Services: giriş, liderlik tablosu, başarımlar (S-05)
- [x] **M7-03** 🤖 Günlük meydan okuma (D-04: sınırsız deneme, en iyi sonuç sayılır; ADR-123)
- [ ] **M7-04** 🤖 Paylaşım kartı (görüntü üretimi + Android paylaşım)
- [x] **M7-05** 🤖 AdMob ödüllü reklamlar: diriliş, 2× Glimmer, reklam serisi (D-03: zorunlu reklam yok; seri formülü GDD §21, ADR-084). Benzetime reklam izleyen oyuncu eklenir; tempo testi onu da ölçer
- [ ] **M7-06** 🤖 KVKK / GDPR onay akışı (UMP)
- [ ] **M7-07** 🤝 Gizlilik politikası sayfası (GitHub Pages)
- [ ] **M7-08** 🤝 Bulut kaydı ve analitik kararı (isteğe bağlı)
- [ ] **M7-09** 🤝 Oyun testi + Planlama Gözden Geçirmesi → 🚪

## M8 — Kapalı test ve yayın

**Hedef:** Play Store'da.

- [ ] **M8-01** 🤝 ~~Paket adına geçiş~~ (2026-12-16'da M7'de yapıldı, ADR-121) + yayın anahtarı + yedekleme + Play App Signing
- [ ] **M8-02** 🤖 AAB derlemesi, hedef API şartının kontrolü, yayın ön ayarında debug dosyalarının dışlanması (`addons/debug_menu/*`, `scenes/debug/*`, `scripts/debug/*`)
- [ ] **M8-03** 🤝 Mağaza sayfası: ikon, ekran görüntüleri, dikey tanıtım videosu, TR/EN açıklamalar
- [ ] **M8-04** 🤝 İsim ve marka son kontrolü
- [ ] **M8-05** 👤 Dahili test
- [ ] **M8-06** 👤 Kapalı test: **en az 12 kişi, 14 gün kesintisiz** (Google'ın zorunlu kuralı)
- [ ] **M8-07** 🤖 Test geri bildirimleriyle düzeltmeler
- [ ] **M8-08** 🤝 Üretime yayın 🚀

## Sonra (kullanıcı isteği, 2026-10-13)

- [ ] 🤝 **Görünüş ve hikâye yeniden yapılandırması:** güncel plandaki adımlar bitince ele alınır. Yayından önce mi sonra mı olacağı M7 sonunda konuşulur.

## Yayın sonrası (kullanıcı kararı, 2026-12-18)

- [ ] 🤝 **Glimmer harcama yerleri ve yeni kozmetikler** (ADR-126 eki, GDD §21): benzetimde reklam izleyen oyuncu bütün yükseltmeleri 11 günde bitiriyor; sonrasında Glimmer'ın harcanacağı yer az. Yayından sonra gerçek veriye bakılır (7. ve 30. gün tutma, oyuncu başına günlük reklam, Glimmer birikimi). Buna göre harcama yerleri artırılır, yeni sürümde daha çok kozmetik (iz, koleksiyon) gelir. *Kabul:* benzetime "bütün yükseltmelerden sonra Glimmer'ın harcanabileceği gün sayısı" metriği eklenir ve hedef bantla test edilir.

---

## Sürekli işler (her aşamada)

- Her görev sonunda planlama rutini (`CLAUDE.md`) ve commit.
- **Pazarlama arşivi:** Güzel anları telefonun ekran kaydıyla kısa dikey videolar olarak sakla. Yayına geldiğimizde TikTok / Reels / Shorts içeriğin hazır olur.
- **12 test kullanıcısı:** Şimdiden isim topla (Android telefonu olan aile ve arkadaşlar).
