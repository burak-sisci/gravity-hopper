extends GdUnitTestSuite
## HUD günlük kipte (M7-03, GDD §17): daily_run_started rekor satırını günün en iyisine çevirir ve
## altına "GÜNLÜK MEYDAN OKUMA" yazar; normal tur (run_started) ikisini geri alır. İki dilde en kötü
## değerlerle kutularına sığar. HUD'un öteki testleri hud_test.gd'de.

const UI: GDScript = preload("res://tests/ui/ui_acceptance.gd")
const HUD_SCENE: PackedScene = preload("res://scenes/ui/hud.tscn")
## Sayaçların sığma ölçüsündeki en kötü değerler (hud_test.gd ile aynı).
const WORST_GLIMMERS: int = 99999
const WORST_HEIGHT_M: int = 99999
## Yazılar ile sağdaki Glimmer yazısı arasında kalması gereken en az boşluk (px).
const MIN_COUNTER_GAP: float = 24.0

var _hud: Control
var _locale: String


func before_test() -> void:
	_locale = TranslationServer.get_locale()
	TranslationServer.set_locale("en")
	_hud = auto_free(HUD_SCENE.instantiate()) as Control
	add_child(_hud)


func after_test() -> void:
	TranslationServer.set_locale(_locale)


## Günlük kip (M7-03): daily_run_started rekor satırını günün en iyisine çevirir, başlığı gösterir;
## normal tur (run_started) ikisini geri alır; normal rekor duyuruları günlük satırı bozmaz. İki
## dilde en kötü değerlerle satır ve başlık kutularına sığar, sağdaki Glimmer'dan ≥ 24 px uzak.
func test_daily_mode_shows_the_days_best_and_the_title() -> void:
	var title: Label = _hud.get_node("%DailyLabel") as Label
	Events.best_height_changed.emit(500)
	Events.run_started.emit(1, 1)
	assert_bool(title.visible).is_false()
	assert_str(_best_label().text).is_equal("BEST 500 m")
	Events.run_started.emit(2, 1)
	Events.daily_run_started.emit("2026-12-15", 0, 0)
	assert_bool(title.visible).is_true()
	assert_str(title.text).is_equal("DAILY CHALLENGE")
	assert_bool(_best_label().visible).is_false()
	Events.daily_run_started.emit("2026-12-15", 240, 3)
	assert_str(_best_label().text).is_equal("TODAY'S BEST 240 m")
	assert_bool(_best_label().visible).is_true()
	# Tur sırasında gelen normal rekor duyurusu günlük satırı ezmez.
	Events.best_height_changed.emit(600)
	assert_str(_best_label().text).is_equal("TODAY'S BEST 240 m")
	TranslationServer.set_locale("tr")
	await get_tree().process_frame
	assert_str(_best_label().text).is_equal("BUGÜN EN İYİ 240 m")
	assert_str(title.text).is_equal("GÜNLÜK MEYDAN OKUMA")
	TranslationServer.set_locale("en")
	Events.run_started.emit(3, 1)
	assert_bool(title.visible).is_false()
	assert_str(_best_label().text).is_equal("BEST 600 m")


## Günlük satır ve başlık en kötü değerle kutusuna sığar (iki dil, en dar kötü telefon profili).
func test_daily_texts_fit_in_both_languages() -> void:
	var viewport: SubViewport = auto_free(SubViewport.new()) as SubViewport
	viewport.size = Vector2i(ProjectSettings.get_setting("display/window/size/viewport_width"),
			ProjectSettings.get_setting("display/window/size/viewport_height"))
	add_child(viewport)
	var hud: Control = HUD_SCENE.instantiate() as Control
	viewport.add_child(hud)
	UI.apply_safe_profile(hud, 0)
	await get_tree().process_frame
	var best: Label = hud.get_node("%BestLabel") as Label
	var title: Label = hud.get_node("%DailyLabel") as Label
	var glimmer: Label = hud.get_node("%GlimmerLabel") as Label
	title.visible = true
	var best_box: Rect2 = best.get_global_rect()
	var title_box: Rect2 = title.get_global_rect()
	var glimmer_box: Rect2 = glimmer.get_global_rect()
	for locale: String in ["en", "tr"]:
		TranslationServer.set_locale(locale)
		var glimmer_width: float = _text_width(glimmer, tr("HUD_GLIMMERS") % WORST_GLIMMERS)
		var glimmer_start: float = glimmer_box.end.x - glimmer_width
		for entry: Array in [[best, best_box, tr("HUD_DAILY_BEST") % WORST_HEIGHT_M],
				[title, title_box, tr("HUD_DAILY")]]:
			var label: Label = entry[0]
			var box: Rect2 = entry[1]
			var width: float = _text_width(label, entry[2])
			assert_float(width).override_failure_message("%s: '%s' %.0f px > kutu %.0f" % [
				locale, entry[2], width, box.size.x]).is_less_equal(box.size.x)
			assert_float(glimmer_start - (box.position.x + width)).override_failure_message(
					"%s: '%s' ~ Glimmer" % [locale, entry[2]]).is_greater_equal(MIN_COUNTER_GAP)
			assert_array(UI.glyph_problems(UI.label_font(label), entry[2])).is_empty()
		assert_float(title.get_minimum_size().y).is_less_equal(title_box.size.y)
	TranslationServer.set_locale("en")


func _best_label() -> Label:
	return _hud.get_node("%BestLabel") as Label


func _text_width(label: Label, text: String) -> float:
	label.text = text
	return label.get_minimum_size().x
