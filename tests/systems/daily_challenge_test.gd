extends GdUnitTestSuite
## Günlük meydan okumanın saf kuralları (M7-03, GDD §17): tohum UTC tarihinden, tam sayı
## karışımıyla gelir. Aynı gün aynı tohum (her cihazda), farklı günler farklı tohum (üç yılda
## çakışma yok); gün sınırı UTC gece yarısıdır (yerel saat dilimi karışmaz); tarih anahtarı
## gidiş-dönüş tutarlı. Saat enjekte edilir (DailyChallenge.clock).

## Tarama aralığı: üç tam yıl (2026-01-01 .. 2028-12-31 = 1096 gün).
const SCAN_FROM: String = "2026-01-01"
const SCAN_DAYS: int = 1096
## Cihazdan bağımsız bilinen değer (Python'daki SplitMix64 ile ayrıca hesaplandı): 2026-12-15.
const KNOWN_KEY: String = "2026-12-15"
const KNOWN_SEED: int = 3884274657


func after_test() -> void:
	DailyChallenge.clock = Callable()


func test_same_date_gives_the_same_seed_and_it_is_the_known_value() -> void:
	var day: int = DailyChallenge.day_from_key(KNOWN_KEY)
	assert_int(DailyChallenge.seed_for(day)).is_equal(KNOWN_SEED)
	assert_int(DailyChallenge.seed_for_date(2026, 12, 15)).is_equal(KNOWN_SEED)
	for i: int in 5:
		assert_int(DailyChallenge.seed_for(day)).is_equal(KNOWN_SEED)


## Üç yılın her günü ayrı tohum verir, hiçbiri sıfır değildir ve hepsi 32 bite sığar.
func test_three_years_of_dates_never_collide() -> void:
	var first: int = DailyChallenge.day_from_key(SCAN_FROM)
	var seen: Dictionary[int, int] = {}
	for offset: int in SCAN_DAYS:
		var seed_value: int = DailyChallenge.seed_for(first + offset)
		assert_int(seed_value).is_between(1, DailyChallenge.SEED_MASK)
		assert_bool(seen.has(seed_value)).override_failure_message(
				"%s ve %s aynı tohum: %d" % [
					DailyChallenge.key_of(first + offset),
					DailyChallenge.key_of(seen.get(seed_value, 0)), seed_value]).is_false()
		seen[seed_value] = first + offset
	assert_int(seen.size()).is_equal(SCAN_DAYS)


## Ardışık günlerin tohumları birbirine benzemez (çığ etkisi): komşu günler yakın sayı vermez.
func test_neighbouring_days_are_far_apart() -> void:
	var first: int = DailyChallenge.day_from_key(SCAN_FROM)
	var close: int = 0
	for offset: int in SCAN_DAYS - 1:
		var gap: int = absi(DailyChallenge.seed_for(first + offset)
				- DailyChallenge.seed_for(first + offset + 1))
		if gap < 1 << 20:
			close += 1
	# Rastgele iki 32 bitlik sayının 2^20'den yakın olma olasılığı 2^-11; 1095 çiftte en çok birkaç.
	assert_int(close).is_less_equal(3)


## Gün sınırı UTC gece yarısı: 23:59:59 ile 00:00:00 farklı günlerdir, aynı günün her saniyesi aynı.
func test_day_changes_exactly_at_utc_midnight() -> void:
	var midnight: int = _unix(2026, 12, 16, 0, 0, 0)
	var this_day: int = DailyChallenge.day_of(midnight - 1)
	var next_day: int = DailyChallenge.day_of(midnight)
	assert_int(next_day).is_equal(this_day + 1)
	assert_str(DailyChallenge.key_of(this_day)).is_equal("2026-12-15")
	assert_str(DailyChallenge.key_of(next_day)).is_equal("2026-12-16")
	assert_int(DailyChallenge.day_of(_unix(2026, 12, 16, 23, 59, 59))).is_equal(next_day)
	assert_int(DailyChallenge.seed_for(this_day)).is_not_equal(DailyChallenge.seed_for(next_day))


## Bugün, enjekte edilen UTC saniyesinden gelir; yerel saat dilimi ya da sistem saati karışmaz.
func test_today_follows_the_injected_clock_in_utc() -> void:
	DailyChallenge.clock = func() -> int: return _unix(2026, 12, 15, 23, 30, 0)
	assert_str(DailyChallenge.key_of(DailyChallenge.today())).is_equal("2026-12-15")
	assert_int(DailyChallenge.seed_for(DailyChallenge.today())).is_equal(KNOWN_SEED)
	DailyChallenge.clock = func() -> int: return _unix(2026, 12, 16, 0, 0, 1)
	assert_str(DailyChallenge.key_of(DailyChallenge.today())).is_equal("2026-12-16")
	# Saat enjekte edilmezse sistem saati (UTC) kullanılır.
	DailyChallenge.clock = Callable()
	assert_int(absi(DailyChallenge.now_unix() - int(Time.get_unix_time_from_system()))).is_less(5)


func test_key_round_trips_and_bad_keys_are_invalid() -> void:
	var first: int = DailyChallenge.day_from_key(SCAN_FROM)
	for offset: int in SCAN_DAYS:
		var key: String = DailyChallenge.key_of(first + offset)
		assert_int(DailyChallenge.day_from_key(key)).is_equal(first + offset)
	assert_str(DailyChallenge.key_of(first + 59)).is_equal("2026-03-01")
	# Artık yıl: 2028-02-29 var.
	assert_str(DailyChallenge.key_of(DailyChallenge.day_from_key("2028-03-01") - 1)).is_equal(
			"2028-02-29")
	for bad: String in ["", "x", "2026-12", "2026-aa-01", "2026/12/15"]:
		assert_int(DailyChallenge.day_from_key(bad)).is_equal(DailyChallenge.INVALID_DAY)


func _unix(year: int, month: int, day: int, hour: int, minute: int, second: int) -> int:
	return Time.get_unix_time_from_datetime_dict({
		"year": year, "month": month, "day": day,
		"hour": hour, "minute": minute, "second": second,
	})
