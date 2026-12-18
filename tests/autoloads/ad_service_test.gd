extends GdUnitTestSuite
## AdService (M7-05, GDD §21, ADR-126): ödüllü reklam akışı, hazırlık, onay kapısı, seri ödülü ve
## seri kuralları (bozulma / bozulmama), oyun sesinin kısılması ve günlük sınır. Her şey sahte arka
## ucla (FakeAdBackend) ve geçici kayıtla çalışır; gerçek ağ ve gerçek kayıt yoktur.
## Seri akışı ad_service_flow_test.gd'de.

const BASE_DAY: int = 20800
const SECONDS_PER_DAY: int = 86400
## Orta aşama turları (≈ 140): T = %5 → 7 (GDD §21 örneği).
const MID_RUN_EARNED: int = 140

var _now: int = 0
var _fake: FakeAdBackend
var _started: Array[GameTypes.AdPurpose] = []
var _finished: Array[Array] = []
var _availability: Array[bool] = []


func before_test() -> void:
	Progression.reset()
	GameManager.reset()
	_now = BASE_DAY * SECONDS_PER_DAY + 12 * 3600
	DailyChallenge.clock = func() -> int: return _now
	_started.clear()
	_finished.clear()
	_availability.clear()
	Events.ad_started.connect(_on_ad_started)
	Events.ad_finished.connect(_on_ad_finished)
	Events.ad_availability_changed.connect(_on_availability_changed)
	for index: int in 5:
		Progression.ads.record_run(MID_RUN_EARNED, 5)
	_fake = FakeAdBackend.new()
	AdService.set_consent(GameTypes.AdConsent.NON_PERSONALIZED)


func after_test() -> void:
	Events.ad_started.disconnect(_on_ad_started)
	Events.ad_finished.disconnect(_on_ad_finished)
	Events.ad_availability_changed.disconnect(_on_availability_changed)
	AdService.use_backend(null)
	AdService.set_consent(GameTypes.AdConsent.NON_PERSONALIZED)
	Events.ad_streak_screen_closed.emit()
	AudioServer.set_bus_mute(AudioServer.get_bus_index(AudioManager.MASTER_BUS), false)
	DailyChallenge.clock = Callable()
	GameManager.reset()
	Progression.reset()


## Test koşucusunda varsayılan arka uç yok: reklam özelliği kapalı, hiçbir test yanlışlıkla reklam
## teklifi görmez. (Öteki testler de buna güvenir.)
func test_there_is_no_ad_backend_by_default_under_the_test_runner() -> void:
	AdService.use_backend(null)
	assert_bool(AdService.is_supported()).is_false()
	assert_bool(AdService.is_ready()).is_false()


## Arka uç seçimi (saf karar): test yok, Android'de eklenti varsa gerçek, yoksa hiç; masaüstü ve
## webde yalnızca debug'da benzetim; yayın sürümünde Android dışında reklam yok.
func test_backend_kind_matrix() -> void:
	var none: int = AdService.BackendKind.NONE
	var admob: int = AdService.BackendKind.ADMOB
	var fake: int = AdService.BackendKind.FAKE
	assert_int(AdService.backend_kind(true, "Android", true, true)).is_equal(none)
	assert_int(AdService.backend_kind(false, "Android", false, true)).is_equal(admob)
	assert_int(AdService.backend_kind(false, "Android", true, true)).is_equal(admob)
	assert_int(AdService.backend_kind(false, "Android", true, false)).is_equal(none)
	assert_int(AdService.backend_kind(false, "Android", false, false)).is_equal(none)
	assert_int(AdService.backend_kind(false, "Windows", true, false)).is_equal(fake)
	assert_int(AdService.backend_kind(false, "Web", true, false)).is_equal(fake)
	assert_int(AdService.backend_kind(false, "Windows", false, false)).is_equal(none)
	assert_int(AdService.backend_kind(false, "Web", false, false)).is_equal(none)
	assert_int(AdService.backend_kind(false, "Linux", false, true)).is_equal(none)


func test_a_backend_loads_one_ad_and_announces_it() -> void:
	AdService.use_backend(_fake)
	assert_bool(AdService.is_supported()).is_true()
	assert_bool(AdService.is_ready()).is_true()
	assert_int(_fake.load_count).is_equal(1)
	assert_array(_availability).is_equal([true])
	assert_bool(_fake.last_personalized).is_false()


func test_a_rewarded_ad_finishes_with_a_reward_and_reloads() -> void:
	AdService.use_backend(_fake)
	assert_bool(AdService.show_rewarded(GameTypes.AdPurpose.DOUBLE)).is_true()
	assert_array(_started).is_equal([GameTypes.AdPurpose.DOUBLE])
	assert_array(_finished).is_equal([[GameTypes.AdPurpose.DOUBLE, GameTypes.AdOutcome.REWARDED]])
	# Kullanılan reklamın yerine yenisi yüklendi; düğmeler kısa süre kapanıp yeniden açıldı.
	assert_int(_fake.load_count).is_equal(2)
	assert_bool(AdService.is_ready()).is_true()
	assert_bool(AdService.is_showing()).is_false()
	assert_array(_availability).is_equal([true, false, true])


func test_closing_early_gives_no_reward() -> void:
	_fake.show_script = FakeAdBackend.ShowScript.CLOSE_EARLY
	AdService.use_backend(_fake)
	AdService.show_rewarded(GameTypes.AdPurpose.STREAK)
	assert_array(_finished).is_equal([[GameTypes.AdPurpose.STREAK, GameTypes.AdOutcome.CLOSED_EARLY]])
	assert_int(Progression.glimmers).is_equal(0)
	assert_int(AdService.streak_ads_left()).is_equal(10)


func test_a_show_error_ends_with_an_error_and_unmutes() -> void:
	_fake.show_script = FakeAdBackend.ShowScript.SHOW_ERROR
	AdService.use_backend(_fake)
	AdService.show_rewarded(GameTypes.AdPurpose.REVIVE)
	assert_array(_started).is_equal([GameTypes.AdPurpose.REVIVE])
	assert_array(_finished).is_equal([[GameTypes.AdPurpose.REVIVE, GameTypes.AdOutcome.ERROR]])
	assert_bool(_master_muted()).is_false()
	assert_bool(AdService.is_showing()).is_false()


func test_no_fill_means_not_ready_and_a_request_reports_no_fill() -> void:
	_fake.load_ok = false
	AdService.use_backend(_fake)
	assert_bool(AdService.is_ready()).is_false()
	assert_bool(AdService.is_supported()).is_true()
	assert_bool(AdService.show_rewarded(GameTypes.AdPurpose.DOUBLE)).is_false()
	# Reklam hiç açılmadı (ses kısılmaz), sonuç dolum yok; yeni yükleme denendi.
	assert_array(_started).is_empty()
	assert_array(_finished).is_equal([[GameTypes.AdPurpose.DOUBLE, GameTypes.AdOutcome.NO_FILL]])
	assert_int(_fake.load_count).is_equal(2)
	# Dolum sonradan gelirse hazır olur (süreölçer gelmeden, elle).
	_fake.load_ok = true
	AdService._on_retry_due(AdService._load_token)
	assert_bool(AdService.is_ready()).is_true()


func test_one_ad_at_a_time() -> void:
	_fake.manual = true
	AdService.use_backend(_fake)
	assert_bool(AdService.show_rewarded(GameTypes.AdPurpose.DOUBLE)).is_true()
	assert_bool(AdService.is_showing()).is_true()
	assert_bool(AdService.is_ready()).is_false()
	assert_bool(AdService.show_rewarded(GameTypes.AdPurpose.REVIVE)).is_false()
	assert_array(_started).is_equal([GameTypes.AdPurpose.DOUBLE])
	assert_array(_finished).is_empty()
	_fake.finish()
	assert_array(_finished).is_equal([[GameTypes.AdPurpose.DOUBLE, GameTypes.AdOutcome.REWARDED]])
	assert_bool(AdService.is_showing()).is_false()


## Oyun sesi reklam ekrandayken kısılır, reklam bitince açılır (ölçülür: Master yolu); Müzik ve
## Efekt yollarının ayarına dokunulmaz.
func test_game_audio_is_muted_while_an_ad_is_on_screen() -> void:
	var music: int = AudioServer.get_bus_index(AudioManager.MUSIC_BUS)
	var sfx: int = AudioServer.get_bus_index(AudioManager.SFX_BUS)
	var levels_before: Array = [AudioServer.is_bus_mute(music),
			AudioServer.get_bus_volume_db(music),
			AudioServer.is_bus_mute(sfx), AudioServer.get_bus_volume_db(sfx)]
	_fake.manual = true
	AdService.use_backend(_fake)
	assert_bool(_master_muted()).is_false()
	AdService.show_rewarded(GameTypes.AdPurpose.DOUBLE)
	assert_bool(_master_muted()).is_true()
	assert_array([AudioServer.is_bus_mute(music), AudioServer.get_bus_volume_db(music),
			AudioServer.is_bus_mute(sfx), AudioServer.get_bus_volume_db(sfx)]).is_equal(
			levels_before)
	_fake.finish()
	assert_bool(_master_muted()).is_false()
	# Ödülsüz kapanışta da açılır.
	_fake.show_script = FakeAdBackend.ShowScript.CLOSE_EARLY
	AdService.show_rewarded(GameTypes.AdPurpose.DOUBLE)
	assert_bool(_master_muted()).is_true()
	_fake.finish()
	assert_bool(_master_muted()).is_false()


## Onay kapısı (M7-06 için): kapalıyken istek yok ve hazır reklam yok; açılınca yükleme başlar ve
## kişiselleştirme bayrağı backend'e gider. Varsayılan: kapı açık, kişiselleştirilmemiş.
func test_the_consent_gate_blocks_requests_until_it_opens() -> void:
	AdService.set_consent(GameTypes.AdConsent.BLOCKED)
	AdService.use_backend(_fake)
	assert_int(_fake.load_count).is_equal(0)
	assert_bool(AdService.is_ready()).is_false()
	assert_bool(AdService.is_supported()).is_true()
	assert_bool(AdService.show_rewarded(GameTypes.AdPurpose.DOUBLE)).is_false()
	assert_int(_fake.load_count).is_equal(0)
	AdService.set_consent(GameTypes.AdConsent.PERSONALIZED)
	assert_int(_fake.load_count).is_equal(1)
	assert_bool(_fake.last_personalized).is_true()
	assert_bool(AdService.is_ready()).is_true()
	assert_int(AdService.consent()).is_equal(GameTypes.AdConsent.PERSONALIZED)


func test_a_loaded_ad_is_not_ready_when_the_gate_closes() -> void:
	AdService.use_backend(_fake)
	assert_bool(AdService.is_ready()).is_true()
	AdService.set_consent(GameTypes.AdConsent.BLOCKED)
	assert_bool(AdService.is_ready()).is_false()
	assert_array(_availability).is_equal([true, false])
	AdService.set_consent(GameTypes.AdConsent.NON_PERSONALIZED)
	assert_bool(AdService.is_ready()).is_true()
	assert_array(_availability).is_equal([true, false, true])


func test_debug_outcome_argument_scripts_the_simulated_ad() -> void:
	var fake: FakeAdBackend = FakeAdBackend.new()
	AdService._apply_debug_outcome(fake, PackedStringArray(["--no-intro", "--ad=early"]))
	assert_int(fake.show_script).is_equal(FakeAdBackend.ShowScript.CLOSE_EARLY)
	AdService._apply_debug_outcome(fake, PackedStringArray(["--ad=error"]))
	assert_int(fake.show_script).is_equal(FakeAdBackend.ShowScript.SHOW_ERROR)
	AdService._apply_debug_outcome(fake, PackedStringArray(["--ad=nofill"]))
	assert_bool(fake.load_ok).is_false()


## Hata ayıklama olay günlüğü (architecture.md §13): her yeni reklam sinyali "EVENT ..." satırı
## yazar (kaynakta bağlı olduğu ölçülür; Events'e sinyal eklenip günlüğe eklenmezse düşer).
func test_every_ad_signal_is_in_the_debug_event_log() -> void:
	var source: String = FileAccess.get_file_as_string("res://scripts/debug/debug_layer.gd")
	var signals: Array[String] = ["ad_revive_offered", "ad_revive_requested",
			"ad_double_requested", "ad_streak_screen_requested", "ad_streak_watch_requested",
			"ad_streak_screen_closed", "ad_availability_changed", "ad_started", "ad_finished",
			"earnings_doubled", "ad_streak_rewarded", "ad_streak_changed"]
	for signal_name: String in signals:
		assert_bool(Events.has_signal(signal_name)).is_true()
		assert_str(source).override_failure_message("günlükte yok: %s" % signal_name).contains(
				"Events.%s.connect" % signal_name)
	# Katalogdaki reklam sinyallerinin hepsi yukarıdaki listede (yenisi unutulmasın).
	for info: Dictionary in Events.get_signal_list():
		var found: String = String(info["name"])
		if found.begins_with("ad_") or found == "earnings_doubled":
			assert_bool(found in signals).override_failure_message(
					"listede yok: %s" % found).is_true()


## Sağlayıcı yok: Admob düğümü masaüstünde hiç kurulmaz (test koşucusu dahil).
func test_no_admob_node_is_created_without_the_plugin() -> void:
	assert_bool(AdmobAdBackend.is_available()).is_false()
	for child: Node in AdService.get_children():
		assert_bool(child is Admob).is_false()


func _master_muted() -> bool:
	return AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioManager.MASTER_BUS))


func _on_ad_started(purpose: GameTypes.AdPurpose) -> void:
	_started.append(purpose)


func _on_ad_finished(purpose: GameTypes.AdPurpose, outcome: GameTypes.AdOutcome) -> void:
	_finished.append([purpose, outcome])


func _on_availability_changed(available: bool) -> void:
	_availability.append(available)
