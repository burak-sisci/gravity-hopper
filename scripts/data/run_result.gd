class_name RunResult
extends RefCounted
## Bitmiş bir turun özeti.
##
## GameManager oluşturur; Progression kazancı ve rekor durumunu ekler (M4-02); sonuç ekranı okur.

## Tırmanılan yükseklik (metre). Oyunun skoru budur.
var height_m: int = 0
## Bu turda toplanan Glimmer (kombo çarpanıyla).
var glimmers: int = 0
## Bu turdaki kıl payı geçiş sayısı.
var near_misses: int = 0
## Turun başladığı sektör (kontrol noktası; 1'den başlar).
var start_sector: int = 1
## Ulaşılan en yüksek sektör (1'den başlar).
var sector_reached: int = 1
## Turun bitiş nedeni.
var cause: GameTypes.DeathCause = GameTypes.DeathCause.HAZARD
## Haritayı üreten tohum (günlük meydan okuma ve hata yeniden üretimi için).
var run_seed: int = 0
## Sektör tamamlama bonusu (Earnings.sector_bonus).
var sector_bonus: int = 0
## Turun Glimmer Çarpanı (yükten; 0,1 = +%10, M4-04).
var glimmer_boost: float = 0.0
## Glimmer Çarpanının eklediği (Glimmer + sektör bonusu üstünden, yuvarlanmış).
var boost_bonus: int = 0
## Cüzdana giren toplam kazanç: toplanan Glimmer + sektör bonusu + çarpan eki.
var earned: int = 0
## Tur sonu reklamıyla eklenen kazanç (M7-05; "×2" = kazancın bir kopyası); reklam izlenmediyse 0.
var ad_bonus: int = 0
## Kazanç reklamla ikiye katlandı mı (tur başına bir kez).
var ad_doubled: bool = false
## Bu tur rekor kırdı mı.
var new_record: bool = false
## Bu turdan sonraki kalıcı rekor (m); sonuç ekranının "rekora X m" satırı için.
var best_height_m: int = 0
## İlk açılış deneyiminin turu muydu (M5-07; Progression yazar). Sonuç ekranı Yükseltmeler
## düğmesini parlatır.
var first_run: bool = false
## Günlük meydan okuma turuysa turun BAŞLADIĞI UTC günü ("2026-12-15"); normal turda boş
## (M7-03). Tur gece yarısını aşsa da gün başlangıçtakidir.
var daily_date: String = ""
## Günlük turda: günün bu turdan sonraki en iyi yüksekliği (m).
var daily_best_m: int = 0
## Günlük turda: bu tur günün en iyisini geçti mi.
var daily_new_best: bool = false
## Günlük turda: bu turdan sonraki ardışık gün serisi.
var daily_streak: int = 0


## Günlük meydan okuma turu mu.
func is_daily() -> bool:
	return not daily_date.is_empty()


## Cüzdana giren her şey: tur kazancı + reklam ikilemesi (M7-05).
func total_earned() -> int:
	return earned + ad_bonus
