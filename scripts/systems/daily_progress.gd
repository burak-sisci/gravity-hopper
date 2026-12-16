class_name DailyProgress
extends RefCounted
## Günlük meydan okumanın kalıcı durumu (M7-03, GDD §17): kaydın "daily" bölümünün üstünde
## "günün en iyisi" ve "ardışık gün serisi" kuralları. Progression sahibidir (`Progression.daily`)
## ve sözlüğü kayıtla paylaşır; bu sınıf yazmaz, değişiklik Progression'ın kayıt anında diske iner.
## Günler UTC'dir (DailyChallenge): günün anahtarı turun BAŞLADIĞI gündür.
##
## Bölümün alanları: last_date + best_height_m = o günün en iyisi (yeni günde sıfırlanmış sayılır);
## streak_date = günlük turun en son bitirildiği gün, streak_days = o güne dek ardışık gün sayısı.

var _data: Dictionary


func _init(daily_data: Dictionary) -> void:
	_data = daily_data


## Verilen günün (tarih anahtarı) en iyi yüksekliği (m); o gün için kayıt yoksa 0.
func best_for(date_key: String) -> int:
	return int(_data["best_height_m"]) if String(_data["last_date"]) == date_key else 0


## Bugünün (UTC) en iyi yüksekliği (m).
func best_today() -> int:
	return best_for(DailyChallenge.key_of(DailyChallenge.today()))


## Şu anki ardışık gün serisi: en son bitirilen gün bugün ya da dünse kayıttaki sayı, daha eskiyse
## bir gün kaçmıştır ve 0.
func streak() -> int:
	var last: int = DailyChallenge.day_from_key(String(_data["streak_date"]))
	if last == DailyChallenge.INVALID_DAY or DailyChallenge.today() - last > 1:
		return 0
	return int(_data["streak_days"])


## Kayıtlı seri (gün kaçmış olsa da son kaydedilen sayı). Başarım izinin koşulu bunu okur: sayı
## yalnızca bir tur kaydedilince değişir.
func recorded_streak() -> int:
	return int(_data["streak_days"])


## Biten günlük turu işler: günün en iyisini ve seriyi günceller, sonuca yazar (daily_best_m,
## daily_new_best, daily_streak). Turun günü kayıttakinden farklıysa günün en iyisi sıfırdan
## başlar. Kayıttan eski tarihli tur yalnızca saat geri alınınca olur (tek tur aynı anda sürer);
## o zaman kayıttaki gelecek tarih güvenilmez sayılır ve tur yeni doğru kabul edilir. Yoksa
## ilerleme o tarihe dek donardı.
func record(result: RunResult) -> void:
	var day: int = DailyChallenge.day_from_key(result.daily_date)
	var best_day: int = DailyChallenge.day_from_key(String(_data["last_date"]))
	if day != best_day:
		_data["last_date"] = result.daily_date
		_data["best_height_m"] = 0
	result.daily_new_best = result.height_m > int(_data["best_height_m"])
	if result.daily_new_best:
		_data["best_height_m"] = result.height_m
	result.daily_best_m = int(_data["best_height_m"])
	var streak_day: int = DailyChallenge.day_from_key(String(_data["streak_date"]))
	if day != streak_day:
		var consecutive: bool = streak_day != DailyChallenge.INVALID_DAY and day == streak_day + 1
		_data["streak_days"] = int(_data["streak_days"]) + 1 if consecutive else 1
		_data["streak_date"] = result.daily_date
	result.daily_streak = int(_data["streak_days"])
