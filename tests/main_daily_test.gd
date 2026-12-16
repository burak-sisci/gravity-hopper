extends GdUnitTestSuite
## Günlük meydan okuma tur akışında (M7-03, GDD §17): Günlük isteği bugünün (UTC) tohumuyla tur
## kurar; herkes aynı haritayı ve müzik parçasını alır, S1'den başlar, yük yükseltmesizdir
## (kuşanılan iz kalır), rekor çizgisi günün en iyisindedir ve tanıtım parçası yoktur. Tekrar
## günlük turu yeniler (sınırsız deneme); Başla normal kipe döner. Günlük tur kontrol noktası
## açmaz. Sonuç ekranı ve HUD günlük kipte açılır. Testler geçici kayıtla ve enjekte saatle
## çalışır.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
## Haritanın oluştuğu ilk karelerde yerleştirilen parçalar karşılaştırılır.
const MAP_FRAMES: int = 5
const TEARDOWN_FRAMES: int = 30
const TODAY: String = "2026-12-15"
const GOLD: StringName = &"trail_gold"

var _main: Node
var _started: Array[Array] = []
var _daily_started: Array[Array] = []
var _placed: Array[StringName] = []
var _results: Array[RunResult] = []


func before_test() -> void:
	_started.clear()
	_daily_started.clear()
	_placed.clear()
	_results.clear()
	Progression.reset()
	DailyChallenge.clock = func() -> int: return _unix(TODAY)
	Events.run_started.connect(_on_run_started)
	Events.daily_run_started.connect(_on_daily_run_started)
	Events.chunk_placed.connect(_on_chunk_placed)
	Events.run_ended.connect(_on_run_ended)


func after_test() -> void:
	Events.run_started.disconnect(_on_run_started)
	Events.daily_run_started.disconnect(_on_daily_run_started)
	Events.chunk_placed.disconnect(_on_chunk_placed)
	Events.run_ended.disconnect(_on_run_ended)
	DailyChallenge.clock = Callable()
	GameManager.reset()
	Progression.reset()


func test_daily_request_builds_todays_map_from_sector_one_without_upgrades() -> void:
	for id: StringName in Progression.UPGRADES.ids():
		Progression.set_upgrade_level(id, Progression.UPGRADES.get_def(id).max_level())
	Progression.grant_trail(GOLD)
	Progression.equip_trail(GOLD)
	Progression.select_start_sector(1)
	Events.sector_entered.emit(3)
	Progression.select_start_sector(3)
	_open_main()
	Events.daily_requested.emit()
	await _frames(MAP_FRAMES)
	assert_int(_started.size()).is_equal(1)
	var expected: int = DailyChallenge.seed_for(DailyChallenge.day_from_key(TODAY))
	assert_array(_started[0]).is_equal([expected, 1])
	assert_array(_daily_started).is_equal([[TODAY, 0, 0]])
	assert_bool(GameManager.is_daily_run()).is_true()
	var run: Run = _current_run()
	assert_int(run.run_seed).is_equal(expected)
	assert_int(run.start_sector).is_equal(1)
	assert_bool(run.ftue).is_false()
	assert_float(run.loadout.magnet_m).is_equal(0.0)
	assert_bool(run.loadout.start_shield).is_false()
	assert_float(run.loadout.head_start_m).is_equal(0.0)
	assert_int(run.loadout.revives).is_equal(0)
	assert_str(String(run.loadout.trail.id)).is_equal(String(GOLD))
	assert_int(GameManager.revives_left()).is_equal(0)
	# Müzik parçası tohumdan gelir, herkeste aynı.
	assert_object(run.track).is_same(run.music.pick(expected))
	await _frames(TEARDOWN_FRAMES)


## Aynı gün iki deneme aynı haritayı verir (parça dizisi, tohum, müzik); sınırsız deneme.
func test_every_attempt_of_the_day_has_the_same_map() -> void:
	_open_main()
	Events.daily_requested.emit()
	await _frames(MAP_FRAMES)
	var first_track: MusicTrack = _current_run().track
	var first_chunks: Array[StringName] = _placed.duplicate()
	assert_array(first_chunks).is_not_empty()
	for attempt: int in 3:
		_placed.clear()
		Events.player_died.emit(GameTypes.DeathCause.HAZARD)
		Events.retry_requested.emit()
		await _frames(MAP_FRAMES)
		assert_array(_placed).is_equal(first_chunks)
		assert_object(_current_run().track).is_same(first_track)
	assert_int(_started.size()).is_equal(4)
	for entry: Array in _started:
		assert_array(entry).is_equal(_started[0])
	assert_int(_daily_started.size()).is_equal(4)
	await _frames(TEARDOWN_FRAMES)


## Rekor çizgisi günün en iyisinde (normal rekorda değil): günlük tur yüksekliği kaydedilince
## sonraki günlük tur çizgiyi oraya koyar; normal rekor 5000 olsa da.
func test_record_line_follows_the_days_best() -> void:
	Progression.best_height_m = 5000
	_open_main()
	Events.daily_requested.emit()
	await _frames(2)
	assert_int(_current_run().record_height).is_equal(0)
	Events.height_changed.emit(240)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	Events.retry_requested.emit()
	await _frames(2)
	assert_int(_current_run().record_height).is_equal(240)
	assert_array(_daily_started[1]).is_equal([TODAY, 240, 1])
	assert_int(Progression.best_height_m).is_equal(5000)
	await _frames(TEARDOWN_FRAMES)


## Tekrar günlük kipi sürdürür; Başla normal kipe (yükseltmeli yük, kayıtlı kontrol noktası,
## normal tohum) döner; sonraki Tekrar normal kalır.
func test_retry_keeps_the_mode_and_play_returns_to_normal() -> void:
	Progression.set_upgrade_level(&"shield", 1)
	_open_main()
	Events.daily_requested.emit()
	await _frames(2)
	assert_bool(GameManager.is_daily_run()).is_true()
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_bool(_results[0].is_daily()).is_true()
	Events.menu_requested.emit()
	Events.play_requested.emit()
	await _frames(2)
	assert_bool(GameManager.is_daily_run()).is_false()
	assert_bool(_current_run().loadout.start_shield).is_true()
	assert_int(_daily_started.size()).is_equal(1)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	Events.retry_requested.emit()
	await _frames(2)
	assert_bool(GameManager.is_daily_run()).is_false()
	assert_bool(_results[1].is_daily()).is_false()
	assert_int(_daily_started.size()).is_equal(1)
	await _frames(TEARDOWN_FRAMES)


## Günlük turda varılan sektör kontrol noktası açmaz; normal rekor değişmez.
func test_daily_run_does_not_unlock_checkpoints() -> void:
	_open_main()
	Events.daily_requested.emit()
	await _frames(2)
	Events.sector_entered.emit(4)
	Events.height_changed.emit(1800)
	Events.player_died.emit(GameTypes.DeathCause.HAZARD)
	assert_int(Progression.highest_sector).is_equal(1)
	assert_int(Progression.best_height_m).is_equal(0)
	assert_int(_results[0].sector_reached).is_equal(4)
	await _frames(TEARDOWN_FRAMES)


## Menü Günlük düğmesi tur kurar; sonuç ekranı ve HUD günlük kipte (başlık, günün en iyisi, seri).
func test_menu_button_starts_the_daily_and_screens_show_the_mode() -> void:
	_open_main()
	await _frames(2)
	assert_int(GameManager.state).is_equal(GameTypes.AppState.MENU)
	(_main.get_node("%MainMenu").get_node("%DailyButton") as Button).pressed.emit()
	await _frames(2)
	assert_bool(GameManager.is_daily_run()).is_true()
	var hud: Control = _main.get_node("%Hud") as Control
	assert_bool((hud.get_node("%DailyLabel") as Control).visible).is_true()
	Events.height_changed.emit(88)
	Events.player_died.emit(GameTypes.DeathCause.WALL)
	var results: ResultsScreen = _main.get_node("%ResultsScreen") as ResultsScreen
	results.show_now()
	assert_bool((results.get_node("%DailyLabel") as Control).visible).is_true()
	assert_bool((results.get_node("%StreakLabel") as Control).visible).is_true()
	assert_str((results.get_node("%RecordLabel") as Label).text).is_equal(tr("RESULTS_DAILY_NEW_BEST"))
	Events.retry_requested.emit()
	await _frames(2)
	assert_bool(GameManager.is_daily_run()).is_true()
	assert_str((hud.get_node("%BestLabel") as Label).text).is_equal(
			tr("HUD_DAILY_BEST") % 88)
	await _frames(TEARDOWN_FRAMES)


## Deneyimli oyuncu gibi açar: açılış ana menüdür.
func _open_main() -> void:
	GameManager.reset()
	Progression.ftue_done = true
	_main = auto_free(MAIN_SCENE.instantiate()) as Node
	add_child(_main)


func _current_run() -> Run:
	var world: Node2D = _main.get_node("%World") as Node2D
	return world.get_child(world.get_child_count() - 1) as Run


func _frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _unix(date_key: String) -> int:
	return DailyChallenge.day_from_key(date_key) * DailyChallenge.SECONDS_PER_DAY + 3600 * 12


func _on_run_started(run_seed: int, start_sector: int) -> void:
	_started.append([run_seed, start_sector])


func _on_daily_run_started(date_key: String, best_today_m: int, streak_days: int) -> void:
	_daily_started.append([date_key, best_today_m, streak_days])


func _on_chunk_placed(chunk_id: StringName, _difficulty: int, _sector: int) -> void:
	_placed.append(chunk_id)


func _on_run_ended(result: RunResult) -> void:
	_results.append(result)
