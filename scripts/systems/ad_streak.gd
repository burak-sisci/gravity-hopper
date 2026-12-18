class_name AdStreak
extends RefCounted
## Reklam serisinin saf kuralları (M7-05, GDD §21, ADR-084): taban ödül T, n. reklamın ödülü ve
## serinin adımı. Sahne ve autoload bilmez; AdService adımı tutar, Progression kalıcı veriyi.
##
## Ödül: n. reklam T × 2^(min(n, cap) − 1). T = son birkaç turun ortalama kazancının yüzdesi,
## yuvarlanır, en az ad_streak_min_base. Her sayı TuningConfig'ten gelir ("Reklam" grubu).
## Adım (step): sıradaki reklamın sırası, 1'den başlar. Seri bozulunca (reset) 1'e döner; reklam
## ağı reklam veremezse (dolum yok) adım değişmez, seri bozulmaz.

## Sıradaki reklamın sırası (1'den).
var step: int = 1


## Taban ödül T: son `history_runs` turun ortalama kazancının yüzdesi, en yakın tam sayıya
## yuvarlanır, en az `ad_streak_min_base`. Hiç tur yoksa en az değer.
static func base_reward(recent_earned: Array[int], tuning: TuningConfig) -> int:
	var count: int = mini(recent_earned.size(), tuning.ad_streak_history_runs)
	if count <= 0:
		return tuning.ad_streak_min_base
	var total: int = 0
	for index: int in range(recent_earned.size() - count, recent_earned.size()):
		total += recent_earned[index]
	var mean: float = float(total) / count
	return maxi(roundi(mean * tuning.ad_streak_base_percent), tuning.ad_streak_min_base)


## Seride `step`. reklamın ödülü (taban ödül `base`).
static func reward_for(step_index: int, base: int, tuning: TuningConfig) -> int:
	var doublings: int = mini(maxi(step_index, 1), tuning.ad_streak_cap_step) - 1
	return base * (1 << doublings)


## Aralıksız izlenen `ads` reklamın toplam ödülü (günlük sınırda 111 × T).
static func total_reward(ads: int, base: int, tuning: TuningConfig) -> int:
	var total: int = 0
	for index: int in range(1, ads + 1):
		total += reward_for(index, base, tuning)
	return total


## Serideki sıradaki reklamın ödülü.
func next_reward(base: int, tuning: TuningConfig) -> int:
	return reward_for(step, base, tuning)


## Ekranda gösterilen adım (1..cap): katlama durduktan sonra son adımda kalır.
func shown_step(tuning: TuningConfig) -> int:
	return mini(step, tuning.ad_streak_cap_step)


## Ödül alındı: sıradaki reklam bir üst adımda.
func advance() -> void:
	step += 1


## Seri bozuldu: sıradaki reklam yeniden 1. adımdan.
func reset() -> void:
	step = 1
