extends GdUnitTestSuite
## HUD (M1-10, architecture.md §12): yalnızca Events'i dinler; metinler çeviri anahtarlarından
## gelir ve dil değişince yenilenir. Neon yazılar (M3-18) dokunuş yutmaz; gösterebilecekleri
## harfleri önceden çizer (M3-19). Final (M4-13): Büyük Depolama Birimi afişi; bütün afişler iki
## dilde kutularına sığar. Duraklat (M5-06): sağ üstteki düğme HUD'da dokunuşu yutan tek öğe;
## dokunuşu oyuncuyu çevirmez, turu duraklatır; üst şerit her oranda ölçülerde.
## Günlük meydan okuma (M7-03): hud_daily_test.gd'de; yeni yazı üst şeritte çakışmaz.

const UI: GDScript = preload("res://tests/ui/ui_acceptance.gd")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/hud.tscn")
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const TUNING: TuningConfig = preload("res://data/tuning/default_tuning.tres")
## Oyunun açılıp oyuncunun duvara yaslanması için beklenen fizik adımı.
const SETTLE_FRAMES: int = 40
## Dokunuştan önce oyuncunun duvara varmasını en çok bu kadar adım bekle.
const WALL_WAIT_FRAMES: int = 120
## Afiş en çok bu kadar satıra kırılabilir (64 px yazı, 160 px kutu).
const MAX_BANNER_LINES: int = 2
## Sayaçların sığma ölçüsündeki en kötü değerler (M4-14): Glimmer değeri 10 olunca tur sayacı dört
## basamağa çıkar (benzetimde en iyi turlar binlerde); bir basamak pay. Yükseklik tavanı ≈ 12.000 m.
const WORST_GLIMMERS: int = 99999
const WORST_HEIGHT_M: int = 99999
## Üst satırdaki yükseklik ve Glimmer yazıları arasında kalması gereken en az boşluk (px).
const MIN_COUNTER_GAP: float = 24.0
## Devamdan sonra tamponlanmış bir çevirmenin uygulanacağı süreden uzun bekleme (fizik adımı).
const TUNING_BUFFER_FRAMES: int = 20

var _hud: Control
var _locale: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	_hud = auto_free(HUD_SCENE.instantiate()) as Control
	add_child(_hud)


func after_test() -> void:
	TranslationServer.set_locale(_locale)
	Events.debug_invincibility_changed.emit(false)
	Engine.time_scale = 1.0


func test_height_follows_events() -> void:
	Events.run_started.emit(1, 1)
	Events.height_changed.emit(37)
	assert_str(_height_label().text).is_equal("37 m")
	assert_bool(_best_label().visible).is_false()


## Rekor kalıcıdır (M4-02): HUD onu Events.best_height_changed'den alır (Progression her tur
## başında ve rekor kırılınca duyurur); kısa turun rekoru düşürmemesi progression_test'te.
func test_best_follows_the_persistent_record() -> void:
	Events.run_started.emit(1, 1)
	Events.best_height_changed.emit(0)
	assert_bool(_best_label().visible).is_false()
	Events.best_height_changed.emit(37)
	assert_bool(_best_label().visible).is_true()
	assert_str(_best_label().text).is_equal("BEST 37 m")
	Events.run_started.emit(2, 1)
	assert_str(_height_label().text).is_equal("0 m")
	assert_str(_best_label().text).is_equal("BEST 37 m")


func test_language_change_rewrites_text() -> void:
	Events.best_height_changed.emit(37)
	TranslationServer.set_locale("tr")
	await get_tree().process_frame
	assert_str(_best_label().text).is_equal("EN İYİ 37 m")


func test_glimmer_counter() -> void:
	Events.run_started.emit(1, 1)
	assert_str(_glimmer_label().text).is_equal("0 GLIMMER")
	Events.glimmer_collected.emit(1)
	Events.glimmer_collected.emit(3)
	assert_str(_glimmer_label().text).is_equal("4 GLIMMER")
	Events.run_started.emit(2, 1)
	assert_str(_glimmer_label().text).is_equal("0 GLIMMER")


func test_wall_vignette_follows_proximity() -> void:
	var vignette: Control = _hud.get_node("%WallVignette") as Control
	assert_float(vignette.modulate.a).is_equal(0.0)
	Events.wall_proximity_changed.emit(0.5)
	assert_float(vignette.modulate.a).is_equal_approx(0.5, 0.0001)
	assert_int(vignette.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	Events.run_started.emit(3, 1)
	assert_float(vignette.modulate.a).is_equal(0.0)


## İnceltilmiş vinyet (M3-09): iki kenar şeridi, koridorun içine taşmıyor, dokunuş yutmuyor.
func test_wall_vignette_stays_outside_corridor() -> void:
	var strips: Array[Node] = _hud.get_node("%WallVignette").get_children()
	assert_int(strips.size()).is_equal(2)
	var width: float = _hud.get_viewport_rect().size.x
	var margin: float = (width - TuningConfig.to_px(TUNING.corridor_width)) * 0.5
	for node: Node in strips:
		var strip: Control = node as Control
		var rect: Rect2 = strip.get_global_rect()
		assert_int(strip.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
		assert_float(rect.size.x).is_greater(0.0)
		assert_bool(rect.end.x <= margin or rect.position.x >= width - margin).override_failure_message(
				"%s koridorun içine taşıyor: %s" % [strip.name, rect]).is_true()


func test_sector_banner_shows_name_and_fades() -> void:
	Events.run_started.emit(1, 1)
	assert_bool(_banner().visible).is_false()
	Events.sector_entered.emit(2)
	# Afiş dalgayla gelir (M3-08): renk dalgası ekranın altından afişin hizasına varınca.
	assert_bool(_banner().visible).is_false()
	var waited: int = 0
	while not _banner().visible and waited < 120:
		await get_tree().process_frame
		waited += 1
	assert_int(waited).is_greater(1)
	assert_float(waited / 60.0).is_less_equal(Neon.STYLE.wave_time + 0.1)
	assert_str(_banner().text).is_equal("SECTOR 2 · DATA STREAM")
	TranslationServer.set_locale("tr")
	await get_tree().process_frame
	assert_str(_banner().text).is_equal("SEKTÖR 2 · VERİ AKIŞI")
	# Büyüyerek oturur (0,25 sn), 2 sn görünür, 0,4 sn'de söner (60 Hz'de 159 kare).
	for i: int in 170:
		await get_tree().process_frame
	assert_bool(_banner().visible).is_false()


func test_banner_on_start_from_later_sector() -> void:
	Events.run_started.emit(1, 3)
	assert_bool(_banner().visible).is_true()
	assert_str(_banner().text).is_equal("SECTOR 3 · FIREWALL")
	Events.run_started.emit(2, 1)
	assert_bool(_banner().visible).is_false()


## Final (M4-13): Büyük Depolama Birimi'nde aynı karedeki sektör afişi final afişine döner; iki
## dilde, oyuncu renginde ve sektör afişinden uzun görünür.
func test_finale_banner_replaces_the_sector_banner() -> void:
	Events.run_started.emit(1, 5)
	Events.sector_entered.emit(6)
	Events.great_storage_reached.emit()
	assert_bool(_banner().visible).is_false()
	var waited: int = 0
	while not _banner().visible and waited < 120:
		await get_tree().process_frame
		waited += 1
	assert_float(waited / 60.0).is_less_equal(Neon.STYLE.wave_time + 0.1)
	assert_str(_banner().text).is_equal("THE GREAT STORAGE")
	assert_that((_banner() as NeonLabel).color).is_equal(Neon.STYLE.player_color)
	TranslationServer.set_locale("tr")
	await get_tree().process_frame
	assert_str(_banner().text).is_equal("BÜYÜK DEPOLAMA BİRİMİ")
	# Sektör afişinin söndüğü an (0,25 + 2 + 0,4 sn = 159 kare) geçti, final afişi sürüyor;
	# 0,25 + 3,5 + 0,4 sn = 249 karede söner.
	for i: int in 170:
		await get_tree().process_frame
	assert_bool(_banner().visible).is_true()
	assert_str(_banner().text).is_equal("BÜYÜK DEPOLAMA BİRİMİ")
	for i: int in 90:
		await get_tree().process_frame
	assert_bool(_banner().visible).is_false()


## Çeviri sığar (ölçülür, M4-13): her sektör afişi ve final afişi iki dilde de gerçek fontla en
## çok MAX_BANNER_LINES satır; bütün satırlar görünür ve afiş güvenli alanın içinde. Ölçü oyunun
## taban boyutunda ("expand" uyarlamasında mantıksal genişlik hiçbir ekranda bundan dar olmaz) ve
## en dar kötü telefon profilinde (afiş 1000 → 960 px, M6-01).
func test_every_banner_fits_in_both_languages() -> void:
	var viewport: SubViewport = auto_free(SubViewport.new()) as SubViewport
	viewport.size = Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width"),
			ProjectSettings.get_setting("display/window/size/viewport_height"))
	add_child(viewport)
	var hud: Control = HUD_SCENE.instantiate() as Control
	viewport.add_child(hud)
	UI.apply_safe_profile(hud, 0)
	var banner: Label = hud.get_node("%SectorBanner") as Label
	var sectors: SectorCatalog = (hud as Object).get("sectors") as SectorCatalog
	var screen: Rect2 = UI.safe_rect(hud, 0)
	for locale: String in ["en", "tr"]:
		TranslationServer.set_locale(locale)
		var texts: Array[String] = [tr("HUD_FINALE")]
		for index: int in range(1, sectors.count() + 1):
			texts.append(tr("HUD_SECTOR") % [index, tr(sectors.def_at(index).name_key)])
		for text: String in texts:
			banner.text = text
			banner.visible = true
			await get_tree().process_frame
			var lines: int = banner.get_line_count()
			var rect: Rect2 = banner.get_global_rect()
			assert_int(lines).override_failure_message("%s: '%s' %d satır" % [
				locale, text, lines]).is_less_equal(MAX_BANNER_LINES)
			assert_int(banner.get_visible_line_count()).is_equal(lines)
			# Yazı kutusunu büyütmedi (64 px'te iki satır 160 px'lik kutuya sığar).
			assert_float(rect.size.y).is_less_equal(banner.offset_bottom - banner.offset_top)
			assert_bool(screen.encloses(rect)).override_failure_message("%s: '%s' ekran dışı %s" % [
				locale, text, rect]).is_true()


## Sayaçlar sığar (ölçülür, M4-14): en kötü yükseklik, rekor ve Glimmer sayısı iki dilde gerçek
## fontla kendi kutusuna sığar; soldaki iki yazının (yükseklik, rekor) her biri ile sağa yaslı
## Glimmer arasında MIN_COUNTER_GAP kalır. Ölçü oyunun taban genişliğinde ve en dar kötü telefon
## profilinde (yanlardan 20 px daralmış ekran, M6-01).
func test_counters_fit_at_worst_values() -> void:
	var viewport: SubViewport = auto_free(SubViewport.new()) as SubViewport
	viewport.size = Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width"),
			ProjectSettings.get_setting("display/window/size/viewport_height"))
	add_child(viewport)
	var hud: Control = HUD_SCENE.instantiate() as Control
	viewport.add_child(hud)
	UI.apply_safe_profile(hud, 0)
	await get_tree().process_frame
	var height: Label = hud.get_node("%HeightLabel") as Label
	var best: Label = hud.get_node("%BestLabel") as Label
	var glimmer: Label = hud.get_node("%GlimmerLabel") as Label
	# Kutular yazı değişmeden önce: taşan yazı etiketi büyütür, ölçüyü gizlerdi.
	var height_box: Rect2 = height.get_global_rect()
	var best_box: Rect2 = best.get_global_rect()
	var glimmer_box: Rect2 = glimmer.get_global_rect()
	for locale: String in ["en", "tr"]:
		TranslationServer.set_locale(locale)
		var height_width: float = _text_width(height, tr("HUD_HEIGHT") % WORST_HEIGHT_M)
		var best_width: float = _text_width(best, tr("HUD_BEST") % WORST_HEIGHT_M)
		var glimmer_width: float = _text_width(glimmer, tr("HUD_GLIMMERS") % WORST_GLIMMERS)
		assert_float(height_width).override_failure_message("%s: yükseklik %.0f px > kutu %.0f" % [
			locale, height_width, height_box.size.x]).is_less_equal(height_box.size.x)
		assert_float(best_width).override_failure_message("%s: rekor %.0f px > kutu %.0f" % [
			locale, best_width, best_box.size.x]).is_less_equal(best_box.size.x)
		assert_float(glimmer_width).override_failure_message("%s: Glimmer %.0f px > kutu %.0f" % [
			locale, glimmer_width, glimmer_box.size.x]).is_less_equal(glimmer_box.size.x)
		var glimmer_start: float = glimmer_box.end.x - glimmer_width
		for left: Array in [["yükseklik", height_box.position.x + height_width],
				["rekor", best_box.position.x + best_width]]:
			var gap: float = glimmer_start - float(left[1])
			assert_float(gap).override_failure_message("%s: %s ~ Glimmer %.0f px < %.0f" % [
				locale, left[0], gap, MIN_COUNTER_GAP]).is_greater_equal(MIN_COUNTER_GAP)


## Kıl payı yazısı ve kombo göstergesi (M3-12): iki dilde; yazı söner, gösterge zincirle biter.
func test_near_miss_text_and_combo() -> void:
	Events.run_started.emit(1, 1)
	assert_bool(_near_miss().visible).is_false()
	assert_bool(_combo().visible).is_false()
	Events.near_miss.emit(1, 1)
	assert_bool(_near_miss().visible).is_true()
	assert_str(_near_miss().text).is_equal("NEAR MISS!")
	assert_bool(_combo().visible).is_false()
	Events.near_miss.emit(3, 2)
	assert_bool(_combo().visible).is_true()
	assert_str(_combo().text).is_equal("×2")
	TranslationServer.set_locale("tr")
	await get_tree().process_frame
	assert_str(_near_miss().text).is_equal("KIL PAYI!")
	Events.near_miss.emit(6, 3)
	assert_str(_combo().text).is_equal("×3")
	# Yazı 0,15 + 0,45 + 0,3 sn sonra söner; gösterge zincir bitene kadar kalır.
	for i: int in 60:
		await get_tree().process_frame
	assert_bool(_near_miss().visible).is_false()
	assert_bool(_combo().visible).is_true()
	Events.combo_ended.emit()
	assert_bool(_combo().visible).is_false()
	Events.near_miss.emit(3, 2)
	Events.run_started.emit(2, 1)
	assert_bool(_combo().visible).is_false()
	assert_bool(_near_miss().visible).is_false()


## Neon yazılar (M3-18): duraklat düğmesi dışında HUD'daki hiçbir Control dokunuşu yutmaz.
func test_hud_controls_ignore_mouse() -> void:
	var pause: Control = _hud.get_node("%PauseButton") as Control
	assert_int(pause.mouse_filter).is_equal(Control.MOUSE_FILTER_STOP)
	var controls: Array[Node] = _hud.find_children("*", "Control", true, false)
	assert_int(controls.size()).is_greater(6)
	for node: Node in controls:
		if node == pause or pause.is_ancestor_of(node):
			continue
		assert_int((node as Control).mouse_filter).override_failure_message(
				"%s dokunuşu yutuyor" % node.name).is_equal(Control.MOUSE_FILTER_IGNORE)
	assert_int(_hud.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)


## Oyunun içinde: görünür her yazının ortasına dokunuş oyuncuyu çevirir (telefondaki gibi).
func test_taps_on_labels_flip_player() -> void:
	GameManager.reset()
	var main: Node = auto_free(MAIN_SCENE.instantiate()) as Node
	add_child(main)
	Events.play_requested.emit()
	Events.debug_invincibility_changed.emit(true)
	await _physics_frames(SETTLE_FRAMES)
	var player: Player = main.get_node("%World").get_child(0).get_node("Player") as Player
	var labels: Array[Node] = main.get_node("UI/Hud").find_children("*", "NeonLabel", true, false)
	assert_int(labels.size()).is_equal(7)
	for node: Node in labels:
		var label: NeonLabel = node as NeonLabel
		label.visible = true
		label.modulate.a = 1.0
		label.text = "TEST 123"
	for node: Node in labels:
		# Dokunuş oyuncu duvara yaslıyken verilir; havadaki dokunuş tampona girer.
		var waited: int = 0
		while not player.is_on_wall() and waited < WALL_WAIT_FRAMES:
			await get_tree().physics_frame
			waited += 1
		var was_right: bool = player.is_gravity_right()
		_push_touch((node as Control).get_global_rect().get_center())
		await _physics_frames(2)
		assert_bool(player.is_gravity_right()).override_failure_message(
				"%s dokunuşu yuttu" % node.name).is_not_equal(was_right)


## Duraklat (M5-06): her oranda üst şeritteki yazılar ve düğme ekranda, çakışmasız; düğme
## ≥ 48 dp, yazısı sığar ve okunur. Yalnızca süren turda görünür.
func test_pause_button_layout_and_visibility() -> void:
	for profile: int in UI.SAFE_PROFILES.size():
		for aspect: float in UI.ASPECTS:
			var viewport: SubViewport = auto_free(SubViewport.new()) as SubViewport
			viewport.size = UI.canvas_size(aspect)
			add_child(viewport)
			var hud: Control = HUD_SCENE.instantiate() as Control
			viewport.add_child(hud)
			UI.apply_safe_profile(hud, profile)
			await get_tree().process_frame
			var items: Array[Control] = []
			for path: String in ["%HeightLabel", "%BestLabel", "%GlimmerLabel", "%PauseButton"]:
				items.append(hud.get_node(path) as Control)
			# Günlük kipte rekor satırının altındaki başlık da üst şeritte çakışmaz.
			var daily_label: Control = hud.get_node("%DailyLabel") as Control
			daily_label.visible = true
			items.append(daily_label)
			var problems: Array[String] = UI.profile_problems(items, hud, profile)
			assert_array(problems).override_failure_message("profil %d %.3f: %s" % [profile, aspect,
					problems]).is_empty()
			assert_array(UI.button_fit_problems(hud.get_node("%PauseButton") as Button)).is_empty()
			hud.queue_free()
	assert_array(UI.button_contrast_problems(Color.BLACK)).is_empty()
	var pause: Control = _hud.get_node("%PauseButton") as Control
	for state: GameTypes.AppState in GameTypes.AppState.values():
		Events.app_state_changed.emit(state)
		assert_bool(pause.visible).is_equal(state == GameTypes.AppState.RUNNING)


## Oyunun içinde duraklat düğmesine dokunuş turu duraklatır ama oyuncuyu çevirmez (devamdan sonra
## da çevirme gelmez; dokunuş tampona girmemiştir).
func test_pause_button_tap_pauses_without_flipping() -> void:
	GameManager.reset()
	var main: Node = auto_free(MAIN_SCENE.instantiate()) as Node
	add_child(main)
	Events.play_requested.emit()
	Events.debug_invincibility_changed.emit(true)
	await _physics_frames(SETTLE_FRAMES)
	var player: Player = main.get_node("%World").get_child(0).get_node("Player") as Player
	var waited: int = 0
	while not player.is_on_wall() and waited < WALL_WAIT_FRAMES:
		await get_tree().physics_frame
		waited += 1
	var was_right: bool = player.is_gravity_right()
	var button: Control = main.get_node("UI/Hud").get_node("%PauseButton") as Control
	_push_touch(button.get_global_rect().get_center())
	assert_int(GameManager.state).is_equal(GameTypes.AppState.PAUSED)
	GameManager.resume()
	await _physics_frames(TUNING_BUFFER_FRAMES)
	assert_bool(player.is_gravity_right()).override_failure_message(
			"duraklat dokunuşu oyuncuyu çevirdi").is_equal(was_right)
	GameManager.reset()


## Isıtma (M3-19): her yazı geçerli dilde gösterebileceği bütün harfleri önceden çizer; afiş
## bütün sektörlerin adlarını ve final yazısını.
func test_labels_warm_every_glyph_they_can_show() -> void:
	var sectors: SectorCatalog = (_hud as Object).get("sectors") as SectorCatalog
	var shown: Dictionary[String, String] = {
		"%HeightLabel": tr("HUD_HEIGHT") % 1234567890,
		"%BestLabel": tr("HUD_BEST") % 1234567890 + tr("HUD_DAILY_BEST") % 1234567890,
		"%DailyLabel": tr("HUD_DAILY"),
		"%GlimmerLabel": tr("HUD_GLIMMERS") % 1234567890,
		"%NearMissLabel": tr("HUD_NEAR_MISS"),
		"%ComboLabel": tr("HUD_COMBO") % 23,
		"%SectorBanner": "",
	}
	for index: int in range(1, sectors.count() + 1):
		shown["%SectorBanner"] += tr("HUD_SECTOR") % [index, tr(sectors.def_at(index).name_key)]
	shown["%SectorBanner"] += tr("HUD_FINALE")
	_assert_warmed(shown)
	TranslationServer.set_locale("tr")
	shown["%BestLabel"] = tr("HUD_BEST") % 1234567890 + tr("HUD_DAILY_BEST") % 1234567890
	shown["%DailyLabel"] = tr("HUD_DAILY")
	shown["%NearMissLabel"] = tr("HUD_NEAR_MISS")
	shown["%SectorBanner"] = tr("HUD_FINALE")
	for index: int in range(1, sectors.count() + 1):
		shown["%SectorBanner"] += tr("HUD_SECTOR") % [index, tr(sectors.def_at(index).name_key)]
	assert_str(shown["%NearMissLabel"]).is_not_equal("NEAR MISS!")
	_assert_warmed(shown)


func _assert_warmed(shown: Dictionary[String, String]) -> void:
	for path: String in shown:
		var warmed: String = (_hud.get_node(path) as NeonLabel).warm_glyphs
		for c: String in shown[path]:
			assert_bool(warmed.contains(c)).override_failure_message(
					"%s: '%s' önceden çizilmiyor" % [path, c]).is_true()


func _height_label() -> Label:
	return _hud.get_node("%HeightLabel") as Label


func _best_label() -> Label:
	return _hud.get_node("%BestLabel") as Label


## Yazının etikette kapladığı genişlik (px): motorun kendi yerleşim ölçüsü (NeonLabel'ın
## LabelSettings fontu, boyutu ve kenar çizgisi dahil).
func _text_width(label: Label, text: String) -> float:
	label.text = text
	return label.get_minimum_size().x


func _glimmer_label() -> Label:
	return _hud.get_node("%GlimmerLabel") as Label


func _banner() -> Label:
	return _hud.get_node("%SectorBanner") as Label


func _near_miss() -> Label:
	return _hud.get_node("%NearMissLabel") as Label


func _combo() -> Label:
	return _hud.get_node("%ComboLabel") as Label


## Telefondaki gibi: dokunuş ve bırakma (debug_layer_test ile aynı yol).
func _push_touch(at: Vector2) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = at
	touch.pressed = true
	get_tree().root.push_input(touch, true)
	var release: InputEventScreenTouch = touch.duplicate() as InputEventScreenTouch
	release.pressed = false
	get_tree().root.push_input(release, true)


func _physics_frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame
