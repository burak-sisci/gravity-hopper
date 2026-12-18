extends GdUnitTestSuite
## Sahte reklam arka ucu (M7-05, ADR-126): belirlenimli, yönetilebilir sonuçlar; AdService'in ve
## arayüzün testleri buna dayanır. Dört sonuç: ödül, ödülsüz kapanış, dolum yok, gösterim hatası.

var _log: Array[String] = []


func before_test() -> void:
	_log.clear()


func test_reward_flow_emits_shown_reward_closed_in_order() -> void:
	var fake: FakeAdBackend = _fake()
	fake.request_load(false)
	assert_bool(fake.is_loaded()).is_true()
	assert_bool(fake.show()).is_true()
	assert_array(_log).is_equal(["loaded", "shown", "reward_earned", "closed"])
	assert_bool(fake.is_loaded()).is_false()


func test_close_early_never_rewards() -> void:
	var fake: FakeAdBackend = _fake()
	fake.show_script = FakeAdBackend.ShowScript.CLOSE_EARLY
	fake.request_load(false)
	fake.show()
	assert_array(_log).is_equal(["loaded", "shown", "closed"])


func test_no_fill_fails_the_load_and_nothing_can_be_shown() -> void:
	var fake: FakeAdBackend = _fake()
	fake.load_ok = false
	fake.request_load(true)
	assert_array(_log).is_equal(["load_failed"])
	assert_bool(fake.is_loaded()).is_false()
	assert_bool(fake.show()).is_false()
	assert_bool(fake.last_personalized).is_true()


func test_show_error_never_opens_full_screen() -> void:
	var fake: FakeAdBackend = _fake()
	fake.show_script = FakeAdBackend.ShowScript.SHOW_ERROR
	fake.request_load(false)
	fake.show()
	assert_array(_log).is_equal(["loaded", "show_failed"])


func test_manual_ads_stay_on_screen_until_finished() -> void:
	var fake: FakeAdBackend = _fake()
	fake.manual = true
	fake.request_load(false)
	fake.show()
	assert_bool(fake.is_playing()).is_true()
	assert_array(_log).is_equal(["loaded", "shown"])
	# Ekrandayken ikinci gösterim olmaz.
	assert_bool(fake.show()).is_false()
	fake.finish()
	assert_array(_log).is_equal(["loaded", "shown", "reward_earned", "closed"])
	assert_bool(fake.is_playing()).is_false()
	# Bitmiş reklam bir daha bitirilemez.
	fake.finish()
	assert_int(_log.size()).is_equal(4)


func test_timed_ads_finish_after_the_delay() -> void:
	var fake: FakeAdBackend = FakeAdBackend.new(get_tree())
	fake.delay_sec = 0.1
	_listen(fake)
	fake.request_load(false)
	fake.show()
	assert_bool(fake.is_playing()).is_true()
	await get_tree().create_timer(0.3).timeout
	assert_array(_log).is_equal(["loaded", "shown", "reward_earned", "closed"])


func test_counters() -> void:
	var fake: FakeAdBackend = _fake()
	fake.request_load(false)
	fake.show()
	fake.request_load(false)
	assert_int(fake.load_count).is_equal(2)
	assert_int(fake.show_count).is_equal(1)


func _fake() -> FakeAdBackend:
	var fake: FakeAdBackend = FakeAdBackend.new()
	_listen(fake)
	return fake


func _listen(fake: FakeAdBackend) -> void:
	for signal_name: String in ["loaded", "load_failed", "shown", "reward_earned", "closed",
			"show_failed"]:
		Signal(fake, signal_name).connect(func() -> void: _log.append(signal_name))
