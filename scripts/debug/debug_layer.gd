extends Control
## Debug katmanı (M1-02, architecture.md §13). Main bunu yalnızca debug build'de yükler.
## Oyun dünyasını tanımaz; dünyaya ait istekler Events sinyalleriyle iletilir.
## Yalnızca geliştirici görür; bu yüzden metinler tr() ile değil doğrudan yazılır.

## godot-debug-menu görünüm sayısı (eklentinin Style enum'u): gizli → kısa → ayrıntılı.
const MENU_STYLE_COUNT: int = 3
const DEBUG_MENU_PATH: String = "res://addons/debug_menu/debug_menu.tscn"
## Telefonda okunabilsin diye eklentinin katmanı büyütülür.
const DEBUG_MENU_SCALE: float = 2.0
## Başlatma argümanı (`-- --invincible`): uzun denemelerde ölümsüzlük baştan açık olur.
const INVINCIBLE_ARG: String = "--invincible"
## Başlatma argümanı (`-- --start-sector=2`): ilk tur o sektörden başlar (kare yakalama, M2-11).
const START_SECTOR_ARG: String = "--start-sector="
## Başlatma argümanı (`-- --quality=low`): efekt kalitesi bu oturum için (kaydedilmez; M3-07).
## `--perf=` ile birlikte verilirse ölçüm kaliteyi döndürmez, sabit tutar (M6-05).
const QUALITY_ARG: String = "--quality="
## Başlatma argümanı (`-- --record=40`): rekor baştan bu yükseklikte, ilk turda rekor
## çizgisi görünür (kare yakalama, M3-14).
const RECORD_ARG: String = "--record="
## Başlatma argümanı (`-- --perf=6`): oyunun içinde performans ölçümü, evre süresi sn (M3-19,
## PerfProbe). `-- --auto-tap=0.5` ölçüm sırasında bu aralıkla dokunuş gönderir.
const PERF_ARG: String = "--perf="
const AUTO_TAP_ARG: String = "--auto-tap="
## Başlatma argümanı (`-- --upgrade=magnet:5`, tekrarlanabilir): yükseltme seviyesi baştan bu
## (kare yakalama, M4-04). Kalıcıdır: bir sonraki kayıt anında (debug) kayda yazılır.
const UPGRADE_ARG: String = "--upgrade="
## Başlatma argümanı (`-- --trail=trail_gold`): iz bedelsiz verilir ve kuşanılır (kaydedilir;
## kare yakalama, M4-08).
const TRAIL_ARG: String = "--trail="
## Başlatma argümanı (`-- --safe-area=60,150,60,60`): cihazın güvenli alanı yerine bu paylar
## (tuval px; sol, üst, sağ, alt). Çentiksiz cihazda kötü telefon profilini dener (M6-01).
const SAFE_AREA_ARG: String = "--safe-area="
## Başlatma argümanı (`-- --tuning=wall_max_distance:12`, tekrarlanabilir): TuningConfig'in bir
## sayısal değeri bu oturum için (kaydedilmez). Ölçümde duvarı ekranda tutar (M6-03).
const TUNING_ARG: String = "--tuning="
## Başlatma argümanı (`-- --max-fps=40`): zayıf cihaz benzetimi, kare hızı tavanı (M6-11; otomatik
## kalite düşürmeyi gerçek turda denemek için). Tavan ilk ayar kaydına kadar sürer; otomatik düşürme
## de kaydettiği için yalnızca ilk kademe görülür.
const MAX_FPS_ARG: String = "--max-fps="
## Başlatma argümanı (`-- --no-intro`): stüdyo giriş ekranı gösterilmez, açılış doğrudan menüye ya
## da ilk tura gider (kare yakalama ve ölçüm, M6-13). Yalnızca debug sürümünde; okuyan StudioIntro.
const NO_INTRO_ARG: String = StudioIntro.NO_INTRO_ARG
## Run'ın kullandığı ayar kaynağı (önbellekte tek örnek; ayar paneliyle aynı).
const TUNING_PATH: String = "res://data/tuning/default_tuning.tres"
## Kalite argümanının değerleri ve düğme yazıları, GameTypes.Quality sırasıyla.
const QUALITY_ARGS: Array[String] = ["low", "medium", "high"]
const QUALITY_LABELS: Array[String] = ["Kalite D", "Kalite O", "Kalite Y"]
## Ekran oranı denemesi (yalnızca PC, architecture.md §3): dikey pencere boyutları.
const ASPECT_WINDOWS: Array[Vector2i] = [
	Vector2i(450, 800), Vector2i(450, 1000), Vector2i(600, 800),
]
const ASPECT_NAMES: Array[String] = ["16:9", "20:9", "4:3"]
## Yavaş çekim tuşunun zaman ölçeği. Müzik gelince AudioManager pitch_scale'i buna uydurur.
const SLOW_MOTION_SCALE: float = 0.3

## Debug tuşları: tuş kodu → işlev (architecture.md §13 tablosu).
var _key_actions: Dictionary[int, Callable] = {}
var _debug_menu: CanvasLayer
var _aspect_index: int = 0
var _invincible: bool = false
## Oyuncunun bulunduğu sektör (run_started ve sector_entered'dan izlenir).
var _sector: int = 1
## Son duyurulan yükseklik (m; olay günlüğü için).
var _height: int = 0
## Turun ilk çizilen karesini günlüğe yazan bağlantı (tek atımlık; aynı Callable ile denetlenir).
var _first_frame_log: Callable = _log_event.bind("run_first_frame")
## Menünün ekrana çizilen ilk karesini günlüğe yazan bağlantı (aynı yöntemle).
var _menu_first_frame_log: Callable = _log_event.bind("menu_first_frame")

@onready var _tuning_panel: Control = %TuningPanel
@onready var _progress_panel: ProgressPanel = %ProgressPanel
@onready var _invincible_button: Button = %InvincibleButton
@onready var _collisions_button: Button = %CollisionsButton
@onready var _slow_button: Button = %SlowButton
@onready var _quality_button: Button = %QualityButton


func _ready() -> void:
	_bind_key(KEY_1, KEY_KP_1, _toggle_tuning_panel)
	# Tuşlar düğmenin basılı durumunu değiştirir; düğmenin toggled sinyali işi yapar.
	_bind_key(KEY_2, KEY_KP_2, func() -> void: _invincible_button.button_pressed = not _invincible)
	_bind_key(KEY_3, KEY_KP_3, func() -> void:
		_collisions_button.button_pressed = not get_tree().debug_collisions_hint)
	_bind_key(KEY_4, KEY_KP_4, func() -> void:
		_slow_button.button_pressed = is_equal_approx(Engine.time_scale, 1.0))
	_bind_key(KEY_5, KEY_KP_5, _on_next_sector_pressed)
	_bind_key(KEY_8, KEY_KP_8, _on_shield_pressed)
	_bind_key(KEY_6, KEY_KP_6, _cycle_aspect)
	_bind_key(KEY_7, KEY_KP_7, _cycle_fps)
	_bind_key(KEY_0, KEY_KP_0, _toggle_progress_panel)
	_bind_key(KEY_9, KEY_KP_9, _cycle_quality)
	_key_actions[KEY_R] = _on_restart_pressed
	_debug_menu = (load(DEBUG_MENU_PATH) as PackedScene).instantiate() as CanvasLayer
	add_child(_debug_menu)
	get_viewport().size_changed.connect(_place_debug_menu)
	_place_debug_menu()
	_connect_event_log()
	var perf_sec: float = 0.0
	var tap_interval: float = 0.0
	var fixed_quality: int = -1
	for arg: String in OS.get_cmdline_user_args():
		if arg == INVINCIBLE_ARG:
			_invincible_button.button_pressed = true
		elif arg.begins_with(START_SECTOR_ARG):
			# Main, start_requested'i bu karenin sonunda dinlemeye başlar; istek bir sonraki karede.
			Events.start_requested.emit.call_deferred(int(arg.trim_prefix(START_SECTOR_ARG)))
		elif arg.begins_with(QUALITY_ARG):
			# Main kaliteyi debug katmanını yükledikten hemen sonra uygular; duyuru gerekmez.
			var quality: int = QUALITY_ARGS.find(arg.trim_prefix(QUALITY_ARG))
			if quality >= 0:
				Settings.effect_quality = quality as GameTypes.Quality
				Settings.auto_quality = false
				fixed_quality = quality
		elif arg.begins_with(RECORD_ARG):
			# Main ilk turu debug katmanını yükledikten hemen sonra kurar ve rekoru o an okur.
			# Kalıcı rekordur: tur sonunda (debug) kayda da yazılır.
			Progression.best_height_m = int(arg.trim_prefix(RECORD_ARG))
		elif arg.begins_with(UPGRADE_ARG):
			# Main ilk turun yükünü debug katmanını yükledikten hemen sonra alır.
			var parts: PackedStringArray = arg.trim_prefix(UPGRADE_ARG).split(":")
			if parts.size() == 2:
				Progression.set_upgrade_level(StringName(parts[0]), int(parts[1]))
		elif arg.begins_with(TRAIL_ARG):
			var trail: StringName = StringName(arg.trim_prefix(TRAIL_ARG))
			Progression.grant_trail(trail)
			Progression.equip_trail(trail)
		elif arg.begins_with(SAFE_AREA_ARG):
			# Main güvenli alanı debug katmanını yükledikten hemen sonra uygular.
			var sides: PackedFloat64Array = arg.trim_prefix(SAFE_AREA_ARG).split_floats(",")
			if sides.size() == 4:
				SafeArea.simulated_insets = Vector4(sides[0], sides[1], sides[2], sides[3])
				SafeArea.simulate = true
		elif arg.begins_with(TUNING_ARG):
			# Run ayar kaynağını tur başında okur; ilk tur bu karenin sonunda kurulur.
			if not apply_tuning_arg(load(TUNING_PATH) as TuningConfig, arg.trim_prefix(TUNING_ARG)):
				push_warning("DebugLayer: geçersiz ayar argümanı: %s" % arg)
		elif arg.begins_with(MAX_FPS_ARG):
			Engine.max_fps = int(arg.trim_prefix(MAX_FPS_ARG))
		elif arg.begins_with(PERF_ARG):
			perf_sec = float(arg.trim_prefix(PERF_ARG))
		elif arg.begins_with(AUTO_TAP_ARG):
			tap_interval = float(arg.trim_prefix(AUTO_TAP_ARG))
	if perf_sec > 0.0:
		# Ölçüm kaliteyi kendisi döndürür; otomatik düşürme karışmaz (M6-11).
		Settings.auto_quality = false
		var probe: PerfProbe = PerfProbe.new()
		probe.phase_sec = perf_sec
		probe.tap_interval = tap_interval
		# --quality= ile birlikte: kalite evreden evreye dönmez (uzun ısınma ölçümü, M6-05).
		probe.fixed_quality = fixed_quality
		add_child(probe)
	_show_quality()
	# Yeni turdaki oyuncu ölümsüzlük durumunu bilmez; her tur başında yeniden duyurulur.
	Events.run_started.connect(func(_run_seed: int, start_sector: int) -> void:
		_sector = start_sector
		if _invincible:
			Events.debug_invincibility_changed.emit(true))
	Events.sector_entered.connect(func(index: int) -> void: _sector = index)


## "özellik:değer" metnini ayar kaynağına uygular. Özellik sayısal değilse ya da yoksa, değer
## sayı değilse hiçbir şeyi değiştirmez ve false döner.
static func apply_tuning_arg(tuning: TuningConfig, text: String) -> bool:
	var parts: PackedStringArray = text.split(":")
	if parts.size() != 2 or not parts[1].is_valid_float():
		return false
	var property: StringName = StringName(parts[0])
	var current: Variant = tuning.get(property)
	if typeof(current) == TYPE_FLOAT:
		tuning.set(property, parts[1].to_float())
	elif typeof(current) == TYPE_INT and parts[1].is_valid_int():
		tuning.set(property, parts[1].to_int())
	else:
		return false
	return true


func _unhandled_key_input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var action: Callable = _key_actions.get(key.keycode, Callable())
	if action.is_valid():
		get_viewport().set_input_as_handled()
		action.call()


## Telefondaki debug düğmesi ayar panelini açıp kapatır.
func _on_debug_button_pressed() -> void:
	_toggle_tuning_panel()


## Ayar panelindeki "İlerleme" düğmesi: İlerleme sayfası ayar panelinin yerini alır (M4-03).
func _on_progress_pressed() -> void:
	_tuning_panel.visible = false
	_progress_panel.visible = true


## Tuşlar da düğmenin basılı durumunu değiştirir; böylece düğme ve tuş hep aynı durumu gösterir.
func _on_invincible_toggled(enabled: bool) -> void:
	_invincible = enabled
	Events.debug_invincibility_changed.emit(enabled)
	print("DEBUG ölümsüzlük %s" % ("açık" if enabled else "kapalı"))


## Çarpışma şekillerini gösterir. Var olan şekiller yeniden çizilsin diye ağaca çizim çağrısı
## yayılır; dünyaya tek tek erişilmez.
func _on_collisions_toggled(enabled: bool) -> void:
	get_tree().debug_collisions_hint = enabled
	get_tree().root.propagate_call(&"queue_redraw")
	print("DEBUG çarpışma kutuları %s" % ("açık" if enabled else "kapalı"))


func _on_slow_toggled(enabled: bool) -> void:
	Engine.time_scale = SLOW_MOTION_SCALE if enabled else 1.0
	print("DEBUG zaman ölçeği %.2f" % Engine.time_scale)


func _on_restart_pressed() -> void:
	Events.retry_requested.emit()


## Oyuncuya kalkan verir (M2-16; Kalkan yükseltmesi M4-05).
func _on_shield_pressed() -> void:
	Events.debug_shield_requested.emit()


## Sonraki sektörün başından yeni tur (kontrol noktası yolu; son sektörde aynı sektör).
func _on_next_sector_pressed() -> void:
	Events.start_requested.emit(_sector + 1)


## Üst sıradaki rakam tuşu ve sayısal tuş takımındaki karşılığı aynı işi yapar.
func _bind_key(key: Key, keypad_key: Key, action: Callable) -> void:
	_key_actions[key] = action
	_key_actions[keypad_key] = action


func _toggle_tuning_panel() -> void:
	_tuning_panel.visible = not _tuning_panel.visible
	if _tuning_panel.visible:
		_progress_panel.visible = false


func _toggle_progress_panel() -> void:
	_progress_panel.visible = not _progress_panel.visible
	if _progress_panel.visible:
		_tuning_panel.visible = false


## Pencereyi sıradaki ekran oranına getirir. Telefonda pencere boyutu değişmez, tuş etkisizdir.
func _cycle_aspect() -> void:
	if OS.has_feature("mobile"):
		return
	_aspect_index = (_aspect_index + 1) % ASPECT_WINDOWS.size()
	get_window().size = ASPECT_WINDOWS[_aspect_index]
	print("ASPECT %s pencere=%s" % [ASPECT_NAMES[_aspect_index], ASPECT_WINDOWS[_aspect_index]])


## Efekt kalitesi: yüksek → orta → düşük → yüksek. Yalnızca bu oturum için (kaydedilmez);
## Main ayar değişikliğini duyunca neon bileşenlerine ve arka plana uygular.
func _cycle_quality() -> void:
	var quality: int = posmod(Settings.effect_quality - 1, GameTypes.Quality.size())
	Settings.effect_quality = quality as GameTypes.Quality
	Settings.auto_quality = false
	Events.settings_changed.emit()
	_show_quality()
	print("DEBUG kalite %s" % QUALITY_ARGS[quality])


func _show_quality() -> void:
	_quality_button.text = QUALITY_LABELS[Settings.effect_quality]


func _cycle_fps() -> void:
	var style: int = _debug_menu.get(&"style")
	_debug_menu.set(&"style", (style + 1) % MENU_STYLE_COUNT)


## Olay günlüğü: önemli Events sinyalleri "EVENT ..." satırı olarak yazılır. Telefondaki
## denemeler günlükten (adb logcat) doğrulanır. Yeni olaylar ilgili görevde eklenir.
func _connect_event_log() -> void:
	Events.player_flipped.connect(_log_event.bind("player_flipped"))
	Events.player_revived.connect(_log_event.bind("player_revived"))
	Events.retry_requested.connect(_log_event.bind("retry_requested"))
	Events.revive_requested.connect(_log_event.bind("revive_requested"))
	Events.revive_offered.connect(func(height_m: int) -> void:
		_log_event("revive_offered height=%d" % height_m))
	Events.app_state_changed.connect(func(state: GameTypes.AppState) -> void:
		_log_event("app_state_changed state=%s" % GameTypes.AppState.keys()[state]))
	# Reklamlar (M7-05): telefondaki denemeler (diriliş, ×2, seri, ses kısma) günlükten doğrulanır.
	Events.ad_revive_offered.connect(func(height_m: int) -> void:
		_log_event("ad_revive_offered height=%d" % height_m))
	Events.ad_revive_requested.connect(_log_event.bind("ad_revive_requested"))
	Events.ad_double_requested.connect(_log_event.bind("ad_double_requested"))
	Events.ad_streak_screen_requested.connect(_log_event.bind("ad_streak_screen_requested"))
	Events.ad_streak_watch_requested.connect(_log_event.bind("ad_streak_watch_requested"))
	Events.ad_streak_screen_closed.connect(_log_event.bind("ad_streak_screen_closed"))
	Events.ad_availability_changed.connect(func(available: bool) -> void:
		_log_event("ad_availability_changed available=%s" % available))
	Events.ad_started.connect(func(purpose: GameTypes.AdPurpose) -> void:
		_log_event("ad_started purpose=%s" % GameTypes.AdPurpose.keys()[purpose]))
	Events.ad_finished.connect(func(purpose: GameTypes.AdPurpose,
			outcome: GameTypes.AdOutcome) -> void:
		_log_event("ad_finished purpose=%s outcome=%s" % [
			GameTypes.AdPurpose.keys()[purpose], GameTypes.AdOutcome.keys()[outcome],
		]))
	Events.earnings_doubled.connect(func(extra: int) -> void:
		_log_event("earnings_doubled extra=%d" % extra))
	Events.ad_streak_rewarded.connect(func(amount: int) -> void:
		_log_event("ad_streak_rewarded amount=%d" % amount))
	Events.ad_streak_changed.connect(func(next_step: int, next_reward: int,
			ads_left: int) -> void:
		_log_event("ad_streak_changed step=%d next=%d left=%d" % [
			next_step, next_reward, ads_left,
		]))
	# Stüdyo girişi (M6-13) ve menünün ilk karesi: telefonda açılıştan ilk oynanabilir kareye süre.
	Events.studio_intro_started.connect(_log_event.bind("studio_intro_started"))
	Events.studio_intro_finished.connect(func(skipped: bool) -> void:
		_log_event("studio_intro_finished skipped=%s" % skipped))
	Events.app_state_changed.connect(_on_app_state_log_first_frame)
	Events.player_died.connect(func(cause: GameTypes.DeathCause) -> void:
		_log_event("player_died cause=%s" % GameTypes.DeathCause.keys()[cause]))
	Events.run_started.connect(func(run_seed: int, start_sector: int) -> void:
		_log_event("run_started seed=%d sector=%d" % [run_seed, start_sector]))
	# Yeni turun ekrana çizilen ilk karesi (Tekrar → ilk kare ölçümü, M5-03).
	# Yöntem bağlanır, lambda değil: `self` kullanmayan lambda nesneye bağlı sayılmaz, katman
	# silinince Events'te asılı kalırdı (tests/main_teardown_test.gd).
	Events.run_started.connect(_on_run_started_log_first_frame)
	Events.sector_entered.connect(func(index: int) -> void:
		_log_event("sector_entered index=%d" % index))
	Events.near_miss.connect(func(combo: int, multiplier: int) -> void:
		_log_event("near_miss combo=%d x%d" % [combo, multiplier]))
	Events.shield_changed.connect(func(active: bool) -> void:
		_log_event("shield_changed active=%s" % active))
	Events.head_start_changed.connect(func(active: bool) -> void:
		# Bitişte yükseklik de (başlangıçta henüz yeni turun yüksekliği duyurulmamıştır).
		_log_event("head_start_changed active=%s%s" % [
			active, "" if active else " height=%d" % _height,
		]))
	Events.height_changed.connect(func(meters: int) -> void: _height = meters)
	Events.combo_ended.connect(_log_event.bind("combo_ended"))
	Events.trail_unlocked.connect(func(id: StringName) -> void:
		_log_event("trail_unlocked id=%s" % id))
	Events.trail_equipped.connect(func(id: StringName) -> void:
		_log_event("trail_equipped id=%s" % id))
	Events.chunk_placed.connect(func(chunk_id: StringName, difficulty: int, sector: int) -> void:
		_log_event("chunk_placed id=%s difficulty=%d sector=%d" % [chunk_id, difficulty, sector]))
	Events.run_ended.connect(func(result: RunResult) -> void:
		_log_event("run_ended height=%d cause=%s earned=%d bonus=%d boost=%d record=%s" % [
			result.height_m, GameTypes.DeathCause.keys()[result.cause], result.earned,
			result.sector_bonus, result.boost_bonus, result.new_record,
		]))


## Menü açılınca ekrana çizilen ilk kare günlüğe yazılır (tek atımlık; menüye her dönüşte).
func _on_app_state_log_first_frame(state: GameTypes.AppState) -> void:
	if state == GameTypes.AppState.MENU \
			and not RenderingServer.frame_post_draw.is_connected(_menu_first_frame_log):
		RenderingServer.frame_post_draw.connect(_menu_first_frame_log, CONNECT_ONE_SHOT)


func _on_run_started_log_first_frame(_run_seed: int, _start_sector: int) -> void:
	if not RenderingServer.frame_post_draw.is_connected(_first_frame_log):
		RenderingServer.frame_post_draw.connect(_first_frame_log, CONNECT_ONE_SHOT)


func _log_event(event_name: String) -> void:
	print("EVENT %s t=%d" % [event_name, Time.get_ticks_msec()])


## Menü sağ üste yaslıdır; büyütülünce ekrandan taşmasın diye sola kaydırılır.
func _place_debug_menu() -> void:
	var width: float = get_viewport_rect().size.x
	_debug_menu.scale = Vector2(DEBUG_MENU_SCALE, DEBUG_MENU_SCALE)
	_debug_menu.offset = Vector2(-width * (DEBUG_MENU_SCALE - 1.0), 0.0)
