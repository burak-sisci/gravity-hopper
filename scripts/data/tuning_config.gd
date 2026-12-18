class_name TuningConfig
extends Resource
## Oyun hissinin ayar değerleri (architecture.md §10). Geçerli değerler
## data/tuning/default_tuning.tres dosyasındadır; buradaki varsayılanlar yalnızca başlangıçtır.
##
## Birimler tasarım belgesiyle aynıdır: mesafe metre, hız m/sn, süre saniye. Kod piksele
## to_px() ile çevirir. Her alanın aralığı ve birimi, canlı ayar panelinin (M1-11)
## kaydırıcılarını kendiliğinden kurmak için kullanılır.

## Dünya birimi: 1 m = 50 px (architecture.md §3). Ayarlanan bir değer değildir.
const PX_PER_M: float = 50.0

@export_group("Hareket")
# Tırmanış hızı burada değil: sektörün içinde sabittir ve SectorDef'ten gelir (M2-08).
## Oyuncuyu aktif duvara çeken yan ivme. Yüksek değer, çevirmeden sonra daha çabuk hızlanır.
@export_range(50.0, 600.0, 5.0, "suffix:m/sn²") var gravity_accel: float = 300.0
## Duvardan duvara geçişteki en yüksek yan hız. Geçiş süresini bu ve ivme birlikte belirler.
@export_range(10.0, 120.0, 1.0, "suffix:m/sn") var max_side_speed: float = 64.0

@export_group("Adalet")
## Havadayken yapılan dokunuşun saklanma süresi. Oyuncu bu süre içinde duvara değerse
## çevirme kaybolmaz, uygulanır (dokunma tamponu). Geçişten (≈ 0,37 sn) uzun olduğu için geçişin
## herhangi bir anındaki dokunuş inişte uygulanır: hızlı çift dokunuş "git ve geri dön" olur
## (kullanıcı geri bildirimi, ADR-036; M1'de 0,12 sn idi).
@export_range(0.0, 0.6, 0.01, "suffix:sn") var input_buffer_time: float = 0.45
## Çarpışma kutusunun görsele oranı. Küçük değer daha affedicidir.
@export_range(0.4, 1.0, 0.05) var hurtbox_scale: float = 0.7
## Duvar biter bitmez (boşluk) çevirme bu süre daha yapılabilir; süre dolunca koridorun dışındaki
## oyuncu düşmüş sayılır (coyote süresi, GDD §4).
@export_range(0.0, 0.25, 0.01, "suffix:sn") var coyote_time: float = 0.1
## Kalkan bir darbeyi emdikten sonraki dokunulmazlık (GDD §7).
@export_range(0.2, 3.0, 0.1, "suffix:sn") var shield_grace: float = 1.0

@export_group("Baskı")
## Tur başında çöküş duvarının oyuncunun altındaki mesafesi ve en fazla mesafe (GDD §14).
@export_range(5.0, 60.0, 1.0, "suffix:m") var wall_start_distance: float = 20.0
@export_range(10.0, 80.0, 1.0, "suffix:m") var wall_max_distance: float = 30.0
## Gerilim başlangıcı (D-13, M6-12): duvar oyuncuya bu mesafeden yakınken vinyet ve gerilim sesi
## açılır; her ekran oranında aynı (görsel duvar ekranın altına ondan önce ya da sonra girebilir).
@export_range(5.0, 60.0, 1.0, "suffix:m") var wall_tension_distance: float = 20.0
## Duvarı iten ve çeken olaylar (GDD §14): Glimmer, kıl payı, kalkanla darbe (M2-16).
@export_range(0.0, 5.0, 0.5, "suffix:m") var glimmer_push: float = 1.0
@export_range(0.0, 10.0, 0.5, "suffix:m") var near_miss_push: float = 3.0
@export_range(0.0, 20.0, 0.5, "suffix:m") var shield_pull: float = 8.0

@export_group("Kıl payı")
## Kıl payı alanının çarpışma kutusundan her yandaki fazlası (GDD §15; başlangıç 40 px).
@export_range(0.2, 2.0, 0.1, "suffix:m") var graze_margin: float = 0.8
## Bu süre içinde gelen yeni kıl payı komboyu uzatır.
@export_range(0.5, 5.0, 0.1, "suffix:sn") var combo_window: float = 2.5
## Glimmer çarpanı ×2 ve ×3 olduğu kombo uzunlukları (ilk değerler).
@export_range(2, 10, 1) var combo_x2_at: int = 3
@export_range(3, 20, 1) var combo_x3_at: int = 6
## Kıl payı yavaş çekimi (M3-12, GDD §15): zincirin ilk halkasında ve çarpanın büyüdüğü halkada
## oyun ve müzik bu ölçeğe yavaşlar. 1 = kapalı.
@export_range(0.1, 1.0, 0.05) var slow_motion_scale: float = 0.5
## Yavaş çekimin gerçek zamanla toplam süresi (dönüş dahil). 0 = kapalı.
@export_range(0.0, 1.0, 0.01, "suffix:sn") var slow_motion_time: float = 0.25
## Sürenin sonunda ölçeğin yumuşakça 1'e döndüğü kısım.
@export_range(0.0, 0.5, 0.01, "suffix:sn") var slow_motion_return: float = 0.08

@export_group("Toplama")
## Oyuncunun Glimmer toplama alanının yarıçapı (gövdeden büyük: affedici toplama, M2-13).
@export_range(0.5, 4.0, 0.1, "suffix:m") var pickup_radius: float = 1.5
## Mıknatıs (M4-04): yakalanan Glimmer oyuncuya bu hızla akmaya başlar ve bu ivmeyle hızlanır.
## İlk hız en yüksek tırmanış hızından düşük olsa da ivme, oyuncunun altında kalan Glimmer'ı da
## yarım saniyenin altında yetiştirir; düşük ilk hız çekimi gözle görülür kılar.
@export_range(5.0, 60.0, 1.0, "suffix:m/sn") var magnet_pull_speed: float = 15.0
@export_range(20.0, 400.0, 10.0, "suffix:m/sn²") var magnet_pull_accel: float = 120.0

@export_group("Kamera ve dünya")
## Kameranın oyuncunun üstünde gösterdiği mesafe; her cihazda aynıdır (sabit ileri görüş kuralı).
## Üst sınır, en kısa ekranda (16:9, 38,4 m) oyuncunun altında pay kalacak şekilde seçildi.
@export_range(10.0, 34.0, 0.5, "suffix:m") var lookahead: float = 28.0
## İki duvar arasındaki mesafe. Taban genişliğe (1080 px = 21,6 m) sığmalıdır.
@export_range(12.0, 21.6, 0.2, "suffix:m") var corridor_width: float = 18.0
## Tur başında ilk desen parçasına kadar boş mesafe. Vuruş ızgarası bozulmasın diye yukarı,
## tam vuruşa yuvarlanır (S1'de 25 m → 4 vuruş = 28,8 m).
@export_range(5.0, 60.0, 1.0, "suffix:m") var run_start_gap: float = 25.0
## Yeni sektörün başındaki engelsiz "nefes alma" süresi (GDD §12: 2–3 sn). Yeni sektörün hızıyla
## ölçülür ve tam vuruşa yukarı yuvarlanır.
@export_range(0.0, 5.0, 0.1, "suffix:sn") var sector_breath: float = 2.5

@export_group("Zorluk")
## Sektör içi hedef zorluğun çevresinde seçim genişliği (zorluk birimi). Küçük değer hedefe yakın
## parçaları seçer; büyük değer daha karışık bir akış verir (M2-10).
@export_range(0.3, 3.0, 0.1) var difficulty_spread: float = 0.5
## Son kaç parça yeniden seçilmez. Sektör sonunda sığan başka parça yoksa kural esner.
@export_range(0, 6, 1) var no_repeat_count: int = 3

@export_group("Oyun hissi")
## Ölümde dünyanın donduğu süre (vuruş, lazer, dalga, iz); ardından kamera sarsılır (GDD §19).
## Yeniden başlama süresinin içindedir, turu uzatmaz.
@export_range(0.0, 0.3, 0.01, "suffix:sn") var death_freeze: float = 0.1
## Ölümün, kalkan kırılmasının ve Büyük Depolama Birimi'ne varışın (M4-13) kameraya verdiği
## sarsıntı (travma, 0–1).
@export_range(0.0, 1.0, 0.05) var death_trauma: float = 0.8
@export_range(0.0, 1.0, 0.05) var shield_trauma: float = 0.5
@export_range(0.0, 1.0, 0.05) var finale_trauma: float = 0.4
## Tam travmadaki en büyük yatay kayma. Sarsıntı travmanın karesiyle büyür.
@export_range(0.0, 2.0, 0.1, "suffix:m") var shake_offset: float = 1.0
## Travmanın saniyede sönen miktarı.
@export_range(0.5, 5.0, 0.1, "suffix:/sn") var shake_decay: float = 1.5
## Sarsıntının gürültü hızı: yüksek değer daha sık titrer.
@export_range(5.0, 40.0, 1.0, "suffix:Hz") var shake_frequency: float = 20.0

@export_group("Başlangıç Sıçraması")
## Sıçramanın ortalama hız çarpanı (M4-06): ek yol, normal tırmanışın bu kat hızıyla alınır
## (8 → 100 m ≈ 1,2 sn, 500 m ≈ 6 sn; doruk hızı ≈ 1,5 katı).
@export_range(2.0, 20.0, 0.5, "suffix:×") var head_start_speedup: float = 8.0
## Sıçrama bitince kısa dokunulmazlık: inilen yerin hemen önündeki tehlike adil olsun.
@export_range(0.0, 3.0, 0.1, "suffix:sn") var head_start_grace: float = 1.0

@export_group("Diriliş")
## İkinci Şans dirilişinden sonraki dokunulmazlık (M4-07, GDD §7). Çekirdek yanıp söner.
@export_range(0.5, 5.0, 0.1, "suffix:sn") var revive_grace: float = 2.0
## Dirilişte oyuncunun önündeki tehlikeler, sektörün hızıyla bu kadar sürede tırmanılacak yol
## boyunca temizlenir (2,5 sn: S1'de 30 m, ekranın üst kenarına yakın).
@export_range(0.0, 5.0, 0.1, "suffix:sn") var revive_clear_time: float = 2.5
## Oyuncunun bu kadar altındaki tehlikeler de temizlenir (öldüren tehlike oyuncuyla örtüşür).
@export_range(0.0, 10.0, 0.5, "suffix:m") var revive_clear_behind: float = 3.0
## Dirilişte çöküş duvarı en az bu uzaklığa geri itilir (en çok wall_max_distance).
@export_range(5.0, 40.0, 1.0, "suffix:m") var revive_wall_distance: float = 20.0

@export_group("Ekonomi")
## Bir Glimmer parçacığının değeri (GDD §9.1, M4-14): toplanan Glimmer'ın kendi değeri
## (Glimmer.value, normalde 1) bununla çarpılır, sonra kombo çarpanıyla. 1 (M4-16): Glimmer'lar
## sık ve her biri +1 sayar (kullanıcı kararı); M4-14'te seyrekken 10'du (architecture.md §13.1).
@export_range(1, 50, 1, "suffix:Glimmer") var glimmer_value: int = 1
## Sektör tamamlama bonusu: turda geçilen her sektör için bu × sektör numarası Glimmer
## (GDD §9.1; S1 ve S2'yi geçen tur 10 + 20 alır; M4-14 benzetimiyle seçildi).
@export_range(0, 500, 5, "suffix:Glimmer") var sector_bonus: int = 10

@export_group("Reklam")
## Reklam serisinin taban ödülü T: son turların ortalama kazancının bu oranı (GDD §21, ADR-084).
@export_range(0.01, 0.2, 0.01) var ad_streak_base_percent: float = 0.05
## Taban ödülün en azı: ilk günlerde kazanç küçükken de seri anlamlı kalır.
@export_range(1, 20, 1, "suffix:Glimmer") var ad_streak_min_base: int = 2
## Serinin kaç turun ortalamasına bakacağı (son biten turlar).
@export_range(1, 20, 1) var ad_streak_history_runs: int = 5
## Katlamanın durduğu sıra: n. reklam T × 2^(min(n, bu) − 1) verir; bu sıradan sonra ödül sabit.
@export_range(1, 10, 1) var ad_streak_cap_step: int = 5
## Günde (UTC) izlenebilecek en çok seri reklamı.
@export_range(1, 30, 1) var ad_streak_daily_limit: int = 10

@export_group("Stüdyo girişi")
## Tasarımın tam CSS döngüsü T (M6-13): bütün animasyonlar bu sürede oynar. Giriş ekranı döngünün
## %93'ünde (logo büyüyüp kaybolunca) uygulamaya geçer; 6 sn'de ≈ 5,58 sn.
@export_range(3.0, 6.0, 0.1, "suffix:sn") var studio_intro_cycle: float = 6.0
## Girişe dokunulunca her şeyin oyun zeminine soldurulma süresi.
@export_range(0.05, 0.3, 0.05, "suffix:sn") var studio_intro_skip_fade: float = 0.25


## Metreyi (ya da m/sn, m/sn²) piksele çevirir.
static func to_px(meters: float) -> float:
	return meters * PX_PER_M
