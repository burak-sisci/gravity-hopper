class_name DailyChallenge
extends RefCounted
## Günlük meydan okumanın saf kuralları (M7-03, GDD §17): UTC gününden tohum, tarih anahtarı ve
## tur kuralları. Herkes bir UTC gününde aynı haritayı oynar; tohum yalnızca tarihin tam sayı
## karışımından gelir (String.hash gibi platforma bağlı bir şey yok). Gün, 1970-01-01'den beri
## geçen UTC gün sayısıdır; ardışık günler ardışık sayılardır (seri hesabı bunu kullanır).
## Saat enjekte edilebilir (`clock`): testler günü ve gece yarısını kendileri belirler.

## Bir gün kaç saniye; sistem saati UTC Unix zamanıdır, yerel saat dilimi hiç karışmaz.
const SECONDS_PER_DAY: int = 86400
## Günlük tur her zaman ilk sektörden başlar (kontrol noktası yok, GDD §17).
const START_SECTOR: int = 1
## Geçersiz / boş tarih anahtarının gün sayısı.
const INVALID_DAY: int = -1
## Tohumun 32 bitlik aralığı (normal turların tohumu da 32 bittir, RunRng.make_seed).
const SEED_MASK: int = 0xFFFFFFFF
## Tohum karışımının tuzu: kayıt tarihinin yalın hâlinden (ör. 20261215) tohum çıkmasın.
const SEED_SALT: int = -7046029254386353131
## SplitMix64 karıştırıcısının sabitleri (işaretli 64 bit) ve kaydırmaları. Sağa kaydırma işaretli
## olduğundan mantıksal kaydırma için maske kullanılır.
const MIX_A: int = -4658895280553007687
const MIX_B: int = -7723592293110705685
const SHIFT_1: int = 30
const SHIFT_2: int = 27
const SHIFT_3: int = 31
const MASK_1: int = 0x3FFFFFFFF
const MASK_2: int = 0x1FFFFFFFFF
const MASK_3: int = 0x1FFFFFFFF

## Saat sağlayıcısı: `func() -> int` (UTC Unix saniyesi). Boşsa sistem saati. Yalnızca testler atar.
static var clock: Callable = Callable()


## Şu anın UTC Unix saniyesi.
static func now_unix() -> int:
	if clock.is_valid():
		return int(clock.call())
	return int(Time.get_unix_time_from_system())


## Bugünün (UTC) gün sayısı.
static func today() -> int:
	return day_of(now_unix())


## Unix saniyesinin UTC gün sayısı (gece yarısında artar).
static func day_of(unix: int) -> int:
	return floori(float(unix) / SECONDS_PER_DAY)


## Gün sayısının tarihi (year, month, day; UTC).
static func date_of(day: int) -> Dictionary:
	return Time.get_date_dict_from_unix_time(day * SECONDS_PER_DAY)


## Kayıttaki tarih anahtarı: "2026-12-15".
static func key_of(day: int) -> String:
	var date: Dictionary = date_of(day)
	return "%04d-%02d-%02d" % [date["year"], date["month"], date["day"]]


## Tarih anahtarının gün sayısı; boş ya da bozuksa INVALID_DAY.
static func day_from_key(key: String) -> int:
	var parts: PackedStringArray = key.split("-")
	if parts.size() != 3 or not parts[0].is_valid_int() or not parts[1].is_valid_int() \
			or not parts[2].is_valid_int():
		return INVALID_DAY
	var unix: int = Time.get_unix_time_from_datetime_dict({
		"year": int(parts[0]), "month": int(parts[1]), "day": int(parts[2]),
		"hour": 0, "minute": 0, "second": 0,
	})
	return day_of(unix)


## Günün tohumu: tarihin tam sayı karışımı. Aynı gün her cihazda aynı sayıdır; sıfır olmaz
## (Run'da 0 "tohum verilmedi" demektir).
static func seed_for(day: int) -> int:
	var date: Dictionary = date_of(day)
	return seed_for_date(date["year"], date["month"], date["day"])


## Yıl, ay ve gün sayılarını sırayla karıştırır (her adım SplitMix64 turu).
static func seed_for_date(year: int, month: int, day: int) -> int:
	var mixed: int = mix(SEED_SALT + year)
	mixed = mix(mixed + month)
	mixed = mix(mixed + day)
	mixed &= SEED_MASK
	return mixed if mixed != 0 else 1


## SplitMix64 son karıştırıcısı: yakın girdileri uzak çıktılara dağıtır.
static func mix(value: int) -> int:
	var x: int = value
	x = (x ^ ((x >> SHIFT_1) & MASK_1)) * MIX_A
	x = (x ^ ((x >> SHIFT_2) & MASK_2)) * MIX_B
	return x ^ ((x >> SHIFT_3) & MASK_3)
