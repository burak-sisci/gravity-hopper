class_name AdProgress
extends RefCounted
## Reklamların kalıcı durumu (M7-05, GDD §21): kaydın "ads" bölümünün üstünde "son turların
## kazancı" ve "bugünkü seri reklamı sayısı". Progression sahibidir (`Progression.ads`) ve sözlüğü
## kayıtla paylaşır; bu sınıf yazmaz, değişiklik Progression'ın kayıt anında diske iner.
## Günler UTC'dir (DailyChallenge): günlük sayaç gece yarısında sıfırlanmış sayılır.
##
## Bölümün alanları: recent_earned = en son biten turların kazancı (en yeni sonda; reklam bonusu
## hariç, GDD §21 "turların kazancı"); streak_day + streak_count = o UTC günde izlenen seri reklamı.

var _data: Dictionary


func _init(ads_data: Dictionary) -> void:
	_data = ads_data


## Son `count` turun kazancı (eskiden yeniye); daha az tur varsa hepsi.
func recent_earned(count: int) -> Array[int]:
	var all: Array[int] = []
	for value: Variant in _data["recent_earned"] as Array:
		# Bozuk kayıtta sayı olmayan öğe düşer (conform boş şablonda türü denetlemez).
		if value is int or (value is float and is_finite(value)):
			all.append(maxi(int(value), 0))
	return all.slice(maxi(all.size() - count, 0))


## Biten turun kazancını listeye ekler; liste en çok `keep` tur tutar.
func record_run(earned: int, keep: int) -> void:
	var list: Array = _data["recent_earned"]
	list.append(earned)
	while list.size() > maxi(keep, 1):
		list.pop_front()


## Liste boşsa (M7-05'ten önceki kayıt) tek bir başlangıç değeriyle doldurur: oyuncunun bütün
## turlarının ortalama kazancı. Yoksa güncellemeden sonraki ilk turlara kadar seri tabanı en düşükte
## (2) kalırdı (Redmi'de 2026-12-18'de görüldü). Tur yoksa ya da liste doluysa bir şey yapmaz.
func seed_if_empty(total_earned: int, runs: int) -> void:
	var list: Array = _data["recent_earned"]
	if not list.is_empty() or runs <= 0 or total_earned <= 0:
		return
	list.append(roundi(float(total_earned) / float(runs)))


## Bugün (UTC) izlenen seri reklamı sayısı; gün değişmişse 0.
func streak_ads_today() -> int:
	return int(_data["streak_count"]) \
			if String(_data["streak_day"]) == DailyChallenge.key_of(DailyChallenge.today()) else 0


## Bir seri reklamı izlendi: bugünün sayacı bir artar (yeni günde 1'den başlar).
func record_streak_ad() -> void:
	var today: String = DailyChallenge.key_of(DailyChallenge.today())
	_data["streak_count"] = streak_ads_today() + 1
	_data["streak_day"] = today
