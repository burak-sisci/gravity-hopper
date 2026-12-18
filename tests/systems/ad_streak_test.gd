extends GdUnitTestSuite
## Reklam serisinin saf kuralları (M7-05, GDD §21, ADR-084): n. reklam T × 2^(min(n, 5) − 1);
## T = son 5 turun ortalama kazancının %5'i, en az 2. GDD'deki iki örnek ve sınırlar sayı sayı
## doğrulanır; her değer TuningConfig'ten gelir (ayar değişince hesap değişir).

const TUNING: TuningConfig = preload("res://data/tuning/default_tuning.tres")
## GDD §21 örnekleri: 1. gün (tur ≈ 35) T = 2; orta aşama (tur ≈ 140) T = 7.
const EARLY_REWARDS: Array[int] = [2, 4, 8, 16, 32, 32, 32]
const MID_REWARDS: Array[int] = [7, 14, 28, 56, 112, 112, 112]


func test_default_tuning_matches_the_gdd_numbers() -> void:
	assert_float(TUNING.ad_streak_base_percent).is_equal(0.05)
	assert_int(TUNING.ad_streak_min_base).is_equal(2)
	assert_int(TUNING.ad_streak_history_runs).is_equal(5)
	assert_int(TUNING.ad_streak_cap_step).is_equal(5)
	assert_int(TUNING.ad_streak_daily_limit).is_equal(10)


func test_base_reward_is_five_percent_of_the_last_five_runs() -> void:
	# Tur ≈ 35 → %5 = 1,75 → 2; tur ≈ 140 → 7.
	assert_int(AdStreak.base_reward([35, 35, 35, 35, 35] as Array[int], TUNING)).is_equal(2)
	assert_int(AdStreak.base_reward([140, 140, 140, 140, 140] as Array[int], TUNING)).is_equal(7)
	# Yalnızca son 5 tur sayılır: eski büyük turlar etkilemez.
	assert_int(AdStreak.base_reward([5000, 5000, 100, 100, 100, 100, 100] as Array[int], TUNING)) \
			.is_equal(5)
	# Ortalama: (100 + 200 + 300 + 400 + 600) / 5 = 320 → %5 = 16.
	assert_int(AdStreak.base_reward([100, 200, 300, 400, 600] as Array[int], TUNING)) \
			.is_equal(16)
	# Beşten az tur varsa var olanların ortalaması.
	assert_int(AdStreak.base_reward([400, 600] as Array[int], TUNING)).is_equal(25)


func test_base_reward_has_a_minimum_of_two() -> void:
	assert_int(AdStreak.base_reward([] as Array[int], TUNING)).is_equal(2)
	assert_int(AdStreak.base_reward([0, 0, 0, 0, 0] as Array[int], TUNING)).is_equal(2)
	assert_int(AdStreak.base_reward([10] as Array[int], TUNING)).is_equal(2)
	# %5 × 49 = 2,45 → 2; %5 × 50 = 2,5 → 3 (en yakın tam sayı).
	assert_int(AdStreak.base_reward([49] as Array[int], TUNING)).is_equal(2)
	assert_int(AdStreak.base_reward([50] as Array[int], TUNING)).is_equal(3)


func test_reward_doubles_each_step_and_stops_at_the_cap() -> void:
	for index: int in EARLY_REWARDS.size():
		assert_int(AdStreak.reward_for(index + 1, 2, TUNING)).is_equal(EARLY_REWARDS[index])
		assert_int(AdStreak.reward_for(index + 1, 7, TUNING)).is_equal(MID_REWARDS[index])
	# Sıra 0 ve negatif 1. adım sayılır (ödül tabandan küçük olamaz).
	assert_int(AdStreak.reward_for(0, 7, TUNING)).is_equal(7)
	assert_int(AdStreak.reward_for(-3, 7, TUNING)).is_equal(7)


func test_a_full_day_pays_111_times_the_base() -> void:
	for base: int in [2, 7, 16, 100]:
		assert_int(AdStreak.total_reward(TUNING.ad_streak_daily_limit, base, TUNING)) \
				.is_equal(111 * base)
	# 14 sınırsız ikiye katlama değil: ilk 5 adım 31 × T, sonra 16 × T'den sabit (GDD §21 ölçümü
	# "sınırsız ikiye katlamada 14 reklam 32.766" ile kıyas: burada en çok 111 × T).
	assert_int(AdStreak.total_reward(5, 1, TUNING)).is_equal(31)
	assert_int(AdStreak.total_reward(0, 9, TUNING)).is_equal(0)


func test_step_advances_and_resets_and_the_shown_step_stops_at_the_cap() -> void:
	var streak: AdStreak = AdStreak.new()
	assert_int(streak.step).is_equal(1)
	assert_int(streak.next_reward(7, TUNING)).is_equal(7)
	for expected: int in range(2, 8):
		streak.advance()
		assert_int(streak.step).is_equal(expected)
		assert_int(streak.next_reward(7, TUNING)).is_equal(MID_REWARDS[expected - 1])
		assert_int(streak.shown_step(TUNING)).is_equal(mini(expected, 5))
	streak.reset()
	assert_int(streak.step).is_equal(1)
	assert_int(streak.shown_step(TUNING)).is_equal(1)


## Her sayı TuningConfig'ten gelir: ayar değişince hesap değişir (sihirli sayı yok).
func test_every_number_comes_from_the_tuning() -> void:
	var tuning: TuningConfig = TUNING.duplicate() as TuningConfig
	tuning.ad_streak_base_percent = 0.10
	tuning.ad_streak_min_base = 5
	tuning.ad_streak_history_runs = 2
	tuning.ad_streak_cap_step = 3
	tuning.ad_streak_daily_limit = 4
	# Son 2 tur (200, 400) → ortalama 300 → %10 = 30; en az 5.
	assert_int(AdStreak.base_reward([1, 200, 400] as Array[int], tuning)).is_equal(30)
	assert_int(AdStreak.base_reward([] as Array[int], tuning)).is_equal(5)
	# 3. adımda katlama durur: 30, 60, 120, 120.
	assert_int(AdStreak.reward_for(4, 30, tuning)).is_equal(120)
	assert_int(AdStreak.total_reward(tuning.ad_streak_daily_limit, 30, tuning)).is_equal(330)
