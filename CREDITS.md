# GRAVITY HOPPER — Emeği Geçenler ve Lisanslar

> Oyunda kullanılan her dış varlık ve eklenti, **eklendiği commit'te** buraya (sürümüyle) yazılır.
> İzinli lisanslar: görsel/ses **CC0, CC-BY** · kod/eklenti **MIT, BSD, Apache-2.0, zlib** · font **SIL OFL 1.1** (hepsi atıfla).
> **Yasak:** CC-BY-NC (ticari kullanım yasak), CC-BY-SA, GPL/LGPL/AGPL ve lisansı belirsiz her şey. Tek istisna: dağıtılmayan geliştirme araçlarının LGPL bağımlılıkları (ADR-103).

## Motor ve oyuna dahil edilen yazılımlar

| Bileşen | Sürüm | Lisans | Not |
| --- | --- | --- | --- |
| Godot Engine | 4.7.2 | MIT | Godot ve içerdiği üçüncü taraf bileşenlerin lisans metni oyun içindeki "Hakkında" ekranında gösteriliyor (M5-09: `Engine.get_license_text()`, `get_copyright_info()`, `get_license_info()`). Bu dosyadaki oyuna giren her satır `data/credits/credits.tres`'te de olmalı; test eşler |
| godot-play-game-services ([godot-sdk-integrations/godot-play-game-services](https://github.com/godot-sdk-integrations/godot-play-game-services)), © 2023 Jacob Ibáñez Sánchez | 3.4.0 (sürüm zip'i `addons.zip`) | MIT (`addons/GodotPlayGameServices/LICENSE`) | Play Games girişi, liderlik tablosu, başarımlar (M7-02, ADR-120). Google'ın `play-services-games-v2` kütüphanesi Gradle'da iner; Google şartlarına tabidir |
| godot-admob ([godot-mobile-plugins/godot-admob](https://github.com/godot-mobile-plugins/godot-admob)), © 2024-present Cengiz (cengiz-pz) | 7.0 (sürüm zip'i `admob.zip`) | MIT (`addons/AdmobPlugin/LICENSE`) | Ödüllü reklam ve UMP onayı (M7-05, M7-06, ADR-120). Depoda yalnızca Google'ın test kimlikleri (`android_export.cfg`). Google Mobile Ads SDK Gradle'da iner; Google şartlarına tabidir |
| godot-share ([godot-mobile-plugins/godot-share](https://github.com/godot-mobile-plugins/godot-share)), © 2024-present Cengiz (cengiz-pz); ortak `GMPShared` (`GmpLogger.gd`, `SpmDependency.gd`), © 2026-present Godot Mobile Plugins | 6.0 (sürüm zip'i `share.zip`) | MIT (`addons/SharePlugin/LICENSE`, `addons/GMPShared/LICENSE`) | Paylaşım kartı (M7-04, ADR-120). **Yerel değişiklik:** `SharePlugin.gd` gelen paylaşım etkinliğini (`ShareTargetActivity`) manifeste eklemez. `GMPShared/menu` alınmadı |

## Görseller

| Varlık | Kaynak | Yazar | Lisans | Kullanıldığı yer |
| --- | --- | --- | --- | --- |
| BEŞ Studio logosu (vektör yollar, `data/branding/studio_logo.tres`; ekibin açılış animasyonu tasarımından, 2026-12-15) | Stüdyonun kendisi: ekibin açılış animasyonu tasarımı (`BES-Studio.dc.html`) | BEŞ Studio ekibi (ortak üretim) | Stüdyonun kendi eseri (bütün haklar BEŞ Studio'da) | Stüdyo giriş ekranı (`scenes/ui/studio_intro.tscn`; M6-13) |

## Sesler ve müzik

Müzik parçaları özgündür (M3-21, ADR-065): Claude (Anthropic) Gravity Hopper için besteledi ve gerçek enstrüman kayıtlarıyla seslendirdi. Besteler ve miks `tools/music/` altında; kayıtlar aşağıdaki iki CC0 kütüphaneden gelir, depoya girmez (proje dışında önbellekte durur), yalnızca parçaların içinde çalar. 2026-10-20'de indirildi.

| Varlık | Kaynak | Yazar | Lisans | Kullanıldığı yer |
| --- | --- | --- | --- | --- |
| Kervan (`caravan`, 100 BPM, Orta Doğu) | `tools/music/tracks/caravan.py` | Claude (Anthropic), Gravity Hopper için | Özgün (projenin) | Tur müziği (`assets/audio/music/caravan.ogg`) |
| Pagoda (`pagoda`, 90 BPM, Doğu Asya) | `tools/music/tracks/pagoda.py` | Claude (Anthropic), Gravity Hopper için | Özgün (projenin) | Tur müziği (`pagoda.ogg`) |
| Kale (`castle`, 120 BPM, Orta Çağ Avrupa) | `tools/music/tracks/castle.py` | Claude (Anthropic), Gravity Hopper için | Özgün (projenin) | Tur müziği (`castle.ogg`) |
| Liman (`harbor`, 84 BPM, menü müziği; M5-10) | `tools/music/tracks/harbor.py` | Claude (Anthropic), Gravity Hopper için | Özgün (projenin) | Menü müziği (`harbor.ogg`; tur kataloğunda değil) |
| Versilian Community Sample Library (VCSL) | [github.com/sgossner/VCSL](https://github.com/sgossner/VCSL), commit `c1ea7bc` | Versilian Studios (Sam Gossner) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Parçalardaki darbuka, def, tef, çıngırak, zil, rüzgâr çanı, büyük davul, trampet, timpani, telli (strumstick), đàn tranh, halk arpı ve blok flüt kayıtları |
| Versilian Studios Chamber Orchestra 2 Community Edition (VSCO 2 CE) | [github.com/sgossner/VSCO-2-CE](https://github.com/sgossner/VSCO-2-CE), commit `4403009` | Versilian Studios (Sam Gossner) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Parçalardaki flüt, obua, keman, viyola, viyolonsel, kontrbas, korno ve arp kayıtları |

### Ses efektleri (M3-15)

Kenney ses paketlerinden (CC0; atıf zorunlu değil ama veriliyor). Dosyalar değiştirilmedi, yalnızca olay adıyla yeniden adlandırıldı; ses düzeyi `data/audio/sfx_bank.tres`'teki `volume_db` ile ayarlanır (`tools/sfx_prep.py`). Paketler 2026-10-14'te indirildi. Tek istisna gerilim sesi (M3-16): sonu başına çapraz geçişle bindirilerek dikişsiz döngüye çevrildi ve yeniden kodlandı (CC0 değiştirmeye izin verir).

| Varlık | Kaynak | Yazar | Lisans | Kullanıldığı yer |
| --- | --- | --- | --- | --- |
| phaseJump2.ogg (Digital Audio) | [kenney.nl/assets/digital-audio](https://kenney.nl/assets/digital-audio) | Kenney (kenney.nl) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Çevirme (`assets/audio/sfx/flip.ogg`) |
| impactGeneric_light_000.ogg (Impact Sounds) | [kenney.nl/assets/impact-sounds](https://kenney.nl/assets/impact-sounds) | Kenney (kenney.nl) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Duvara tutunma (`assets/audio/sfx/land.ogg`) |
| confirmation_003.ogg (Interface Sounds) | [kenney.nl/assets/interface-sounds](https://kenney.nl/assets/interface-sounds) | Kenney (kenney.nl) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Glimmer toplama (`assets/audio/sfx/glimmer.ogg`) |
| phaserUp4.ogg (Digital Audio) | [kenney.nl/assets/digital-audio](https://kenney.nl/assets/digital-audio) | Kenney (kenney.nl) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Kıl payı (`assets/audio/sfx/near_miss.ogg`) |
| highUp.ogg (Digital Audio) | [kenney.nl/assets/digital-audio](https://kenney.nl/assets/digital-audio) | Kenney (kenney.nl) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Kombo eşiği (×2 / ×3) (`assets/audio/sfx/combo_up.ogg`) |
| glass_004.ogg (Interface Sounds) | [kenney.nl/assets/interface-sounds](https://kenney.nl/assets/interface-sounds) | Kenney (kenney.nl) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Kalkan kırılması (`assets/audio/sfx/shield_break.ogg`) |
| explosionCrunch_000.ogg (Sci-fi Sounds) | [kenney.nl/assets/sci-fi-sounds](https://kenney.nl/assets/sci-fi-sounds) | Kenney (kenney.nl) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Ölüm (`assets/audio/sfx/death.ogg`) |
| zapThreeToneUp.ogg (Digital Audio) | [kenney.nl/assets/digital-audio](https://kenney.nl/assets/digital-audio) | Kenney (kenney.nl) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Sektör geçişi (`assets/audio/sfx/sector.ogg`) |
| jingles_PIZZI10.ogg (Music Jingles) | [kenney.nl/assets/music-jingles](https://kenney.nl/assets/music-jingles) | Kenney (kenney.nl) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Rekor kırma (`assets/audio/sfx/record.ogg`) |
| computerNoise_000.ogg (Sci-fi Sounds), dikişsiz döngüye çevrildi | [kenney.nl/assets/sci-fi-sounds](https://kenney.nl/assets/sci-fi-sounds) | Kenney (kenney.nl) | [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/) | Çöküş duvarı gerilim sesi (`assets/audio/sfx/tension.ogg`, M3-16) |
| Büyük Depolama Birimi finali (M4-13): kodla üretildi, örnek ses yok | `tools/sfx_synth.py` | Claude (Anthropic), Gravity Hopper için | Özgün (projenin) | Final sesi (`assets/audio/sfx/finale.ogg`) |
| Arayüz dokunuşu ve satın alma sesi (M5-10): kodla üretildi, örnek ses yok | `tools/sfx_synth.py` | Claude (Anthropic), Gravity Hopper için | Özgün (projenin) | Düğme ve satın alma sesleri (`ui_tap.ogg`, `purchase.ogg`) |

## Fontlar

| Font | Kaynak | Lisans | Kullanıldığı yer |
| --- | --- | --- | --- |
| Exo 2, Version 2.010 (`Exo2[wght].ttf`, değişken ağırlık; google/fonts `ofl/exo2`, blob `9cb2018`, 2026-10-15'te indirildi, değiştirilmedi). Copyright 2013 The Exo 2 Project Authors | [github.com/googlefonts/Exo-2.0](https://github.com/googlefonts/Exo-2.0) · [fonts.google.com/specimen/Exo+2](https://fonts.google.com/specimen/Exo+2) | [SIL OFL 1.1](https://openfontlicense.org) (`assets/fonts/exo2_OFL.txt`) | Oyunun tüm yazıları (`assets/fonts/exo2.ttf`; kalın kesim `exo2_bold.tres`, M3-17) |
| Unbounded, Version 1.701 (`Unbounded[wght].ttf`, değişken ağırlık; google/fonts `ofl/unbounded`, blob `e3c064d`, 2026-12-15'te indirildi; wght 800 ve 300 durağan örnekleri, sırasıyla B,E,S ve S,t,u,d,i,o harflerine kırpıldı, fontTools 4.62.0 ile). Copyright 2022 The Unbounded Project Authors | [github.com/googlefonts/unbounded](https://github.com/googlefonts/unbounded) · [fonts.google.com/specimen/Unbounded](https://fonts.google.com/specimen/Unbounded) | [SIL OFL 1.1](https://openfontlicense.org) (`assets/fonts/unbounded_OFL.txt`) | BEŞ Studio yazısı, stüdyo giriş ekranı (`assets/fonts/unbounded_bes_800.ttf`, `unbounded_studio_300.ttf`; M6-13) |

## Geliştirme araçları ve eklentileri (yayın sürümüne girmez)

| Araç | Sürüm | Lisans | Kullanım | Durum |
| --- | --- | --- | --- | --- |
| numpy ([numpy.org](https://numpy.org)) + soundfile ([bastibe/python-soundfile](https://github.com/bastibe/python-soundfile)) | numpy 2.5.4, soundfile 0.14.0 (libsndfile 1.2.2 içinde) | BSD-3-Clause (numpy, soundfile); libsndfile LGPL-2.1 | `tools/music/` (müzik üreteci, M3-21; M2-20'de `tools/music_prep.py`) ve `tools/sfx_prep.py` (efekt ses düzeyi ölçümü, M3-15), `tools/sfx_synth.py` (özgün efekt sesi üretimi, M4-13). Yalnızca geliştirme ortamında (`%LOCALAPPDATA%\gravity-hopper\venv`); oyuna ve depoya girmez, ürettiği ses dosyaları bu lisanslara bağlı değil | ✅ M2-20'de kuruldu; LGPL istisnası ADR-103 (kullanıcı kararı D-14, 2026-11-23) |
| gdtoolkit (`gdlint`) ([Scony/godot-gdscript-toolkit](https://github.com/Scony/godot-gdscript-toolkit)) | 4.5.0 (bağımlılıklar: lark 1.2.2, docopt-ng 0.9.0, radon 6.0.1, PyYAML 6.0.3) | MIT | Kod denetimi. Python paketi; proje dışındaki sanal ortamda (`%LOCALAPPDATA%\gravity-hopper\venv`), depoda değil | ✅ M0-12'de kuruldu |
| fontTools ([fonttools/fonttools](https://github.com/fonttools/fonttools)) | 4.62.0 | MIT | Unbounded değişken fontundan durağan örnek çıkarma ve harf kırpma (`varLib.instancer`, `subset`; M6-13). Yalnızca geliştirme ortamında (`%LOCALAPPDATA%\gravity-hopper\venv`); oyuna ve depoya girmez, ürettiği font dosyaları OFL kapsamında | ✅ M6-13'te kuruldu |
| godot-debug-menu ([godot-extended-libraries/godot-debug-menu](https://github.com/godot-extended-libraries/godot-debug-menu)), © 2023-present Hugo Locurcio and contributors | commit `ff12461` (2025-11-19; v1.2.0 + 7 düzeltme) | MIT (`addons/debug_menu/LICENSE.md`) | FPS ve kare süresi ölçümü, yalnızca debug build. Yalnızca `debug_menu.gd`, `.tscn`, `.uid` ve lisans alındı; editör eklentisi alınmadı | ✅ M0-09'da eklendi |
| gdUnit4 ([godot-gdunit-labs/gdUnit4](https://github.com/godot-gdunit-labs/gdUnit4)), © 2023 Mike Schulze | 6.2.2 (Godot 4.5–4.7.1 için listelenmiş, 4.7.2'de denendi) | MIT (`addons/gdUnit4/LICENSE`) | Otomatik testler (`tests/`), `tools/check.ps1` 8. adım. Dışa aktarmada dışlanır (`addons/gdUnit4/*`) | ✅ M2-01'de eklendi |

## Stüdyo kimliği (kaynak dosyalar, oyunda değil)

> Kaynak dosyalar `branding/` altında; klasörde `.gdignore` olduğu için Godot içe aktarmaz ve oyuna girmez. Oyuna giren logo (M6-13) yukarıdaki **Görseller** tablosunda ve Hakkında kataloğundadır (`data/credits/credits.tres`): ekibin açılış animasyonu tasarımındaki vektör yolları.

| Varlık | Kaynak | Yazar | Lisans | Durum |
| --- | --- | --- | --- | --- |
| Uygulama ikonu (`branding/icon/*.svg`; kullanıcının `SonIcon.dc.html` tasarımından koordinatları değiştirilmeden aktarıldı, 2026-12-15) | Stüdyonun kendisi: ikon tasarımı | BEŞ Studio ekibi | Stüdyonun kendi eseri (bütün haklar BEŞ Studio'da) | Uygulama ikonu (Android başlatıcı ikonu, `icon.svg`); oyun içinde gösterilmez |
| BEŞ Studio logosu, kaynak görsel (`branding/bes_studio_logo.jpeg`, 1254 × 1254 JPEG, 89,6 KB; 2026-11-23'te değiştirilmeden kopyalandı) | Stüdyonun kendisi | BEŞ Studio ekibi (ortak üretim) | Stüdyonun kendi eseri (bütün haklar BEŞ Studio'da) | Yalnızca kaynak; oyuna girmez |
