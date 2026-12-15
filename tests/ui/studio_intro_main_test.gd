extends GdUnitTestSuite
## Stüdyo girişi ve Main (M6-13): gerçek açılış yolu (Main kök sahne: menü ve ilk tur), giriş
## sürerken tur ve menünün açılmaması, giriş sırasındaki başlat isteği, arka plana gidiş-dönüşte
## girişin yinelenmemesi, hand-over'da zemin rengi sıçramaması (menü zemini ve oyunun temizleme
## rengine OKLab farkı) ve sıfır soldurmalı dokunuşun güvenle işlenmesi.

const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const TUNING_PATH: String = "res://data/tuning/default_tuning.tres"
const MENU_SCENE_PATH: String = "res://scenes/ui/main_menu.tscn"
const FRAME: float = 1.0 / 60.0
## Hand-over'da zemin rengi sıçramasının en büyük OKLab farkı (gözün ayırdığı en küçük fark
## ≈ 0,02; yarısı).
const MAX_FRAME_DELTA_E: float = 0.01

var _previous_scene: Node
var _launched_main: Node


func before_test() -> void:
	StudioIntro.reset_shown_for_tests()
	SafeArea.simulate = false
	SafeArea.simulated_insets = Vector4.ZERO


func after_test() -> void:
	if is_instance_valid(_launched_main):
		_leave_main_scene(_launched_main)
	StudioIntro.reset_shown_for_tests()
	GameManager.reset()
	Progression.reset()


## Alt düğüm olarak kurulan Main (testler) ve arka plandan dönüş bildirimleri giriş kurmaz.
func test_main_as_a_child_and_resume_notifications_never_show_the_intro() -> void:
	Progression.ftue_done = true
	GameManager.reset()
	var main: Node = auto_free(MAIN_SCENE.instantiate()) as Node
	add_child(main)
	var layer: CanvasLayer = main.get_node("%IntroLayer") as CanvasLayer
	assert_int(layer.get_child_count()).is_equal(0)
	assert_int(GameManager.state).is_equal(GameTypes.AppState.MENU)
	for what: int in [NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN,
			NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		main.notification(what)
		main.propagate_notification(what)
	assert_int(layer.get_child_count()).is_equal(0)
	# İlk gösterimden sonra Main yeniden kurulsa da (Android) giriş yinelenmez.
	assert_bool(StudioIntro.should_show(true, PackedStringArray())).is_true()
	assert_bool(StudioIntro.should_show(true, PackedStringArray())).is_false()


## Giriş sürerken durum BOOT kalır, hiçbir istek tur ya da menü açmaz; giriş bitince menü açılır.
func test_main_holds_the_launch_until_the_intro_finishes() -> void:
	var main: Node = _main_with_intro()
	var layer: CanvasLayer = main.get_node("%IntroLayer") as CanvasLayer
	var intro: StudioIntro = layer.get_child(0) as StudioIntro
	var world: Node2D = main.get_node("%World") as Node2D
	assert_int(GameManager.state).is_equal(GameTypes.AppState.BOOT)
	Events.play_requested.emit()
	Events.retry_requested.emit()
	assert_int(world.get_child_count()).is_equal(0)
	assert_int(GameManager.state).is_equal(GameTypes.AppState.BOOT)
	# Arka plana gidiş ve dönüş girişi bozmaz.
	main.propagate_notification(NOTIFICATION_APPLICATION_PAUSED)
	main.propagate_notification(NOTIFICATION_APPLICATION_RESUMED)
	GameManager.pause()
	assert_int(GameManager.state).is_equal(GameTypes.AppState.BOOT)
	var logged: Array[bool] = []
	Events.studio_intro_finished.connect(func(skipped: bool) -> void: logged.append(skipped))
	intro.set_time(intro.handover_time())
	assert_array(logged).is_equal([false])
	assert_int(layer.get_child_count()).is_equal(0)
	assert_int(GameManager.state).is_equal(GameTypes.AppState.MENU)
	assert_int(world.get_child_count()).is_equal(0)


## Giriş sırasında gelen başlat isteği (debug `--start-sector=`) giriş bitince turu başlatır.
func test_main_runs_a_start_request_made_during_the_intro_afterwards() -> void:
	var main: Node = _main_with_intro()
	var intro: StudioIntro = (main.get_node("%IntroLayer") as CanvasLayer).get_child(0) \
			as StudioIntro
	Events.start_requested.emit(1)
	assert_int((main.get_node("%World") as Node2D).get_child_count()).is_equal(0)
	assert_int(GameManager.state).is_equal(GameTypes.AppState.BOOT)
	intro.skip()
	for i: int in 30:
		intro._process(FRAME)
	assert_int(GameManager.state).is_equal(GameTypes.AppState.RUNNING)
	assert_int((main.get_node("%World") as Node2D).get_child_count()).is_equal(1)


## Gerçek açılış yolu: Main kök sahne olur (`_ready` içindeki `should_show` dalı). Giriş kurulur,
## menü kapalı ve durum BOOT kalır; bitince menü açılır.
func test_real_launch_path_shows_the_intro_then_the_menu() -> void:
	Progression.ftue_done = true
	GameManager.reset()
	var main: Node = await _launch_as_main_scene()
	var layer: CanvasLayer = main.get_node("%IntroLayer") as CanvasLayer
	var menu: MainMenu = main.get_node("%MainMenu") as MainMenu
	assert_int(layer.get_child_count()).is_equal(1)
	var intro: StudioIntro = layer.get_child(0) as StudioIntro
	assert_bool(menu.visible).is_false()
	assert_int(GameManager.state).is_equal(GameTypes.AppState.BOOT)
	intro.set_time(intro.handover_time())
	assert_int(layer.get_child_count()).is_equal(0)
	assert_int(GameManager.state).is_equal(GameTypes.AppState.MENU)
	assert_bool(menu.visible).is_true()
	_leave_main_scene(main)


## İlk açılış deneyimi (ftue_done = false): giriş bitince ilk tur kurulur, menü açılmaz.
func test_real_launch_path_starts_the_first_run_after_the_intro() -> void:
	Progression.ftue_done = false
	GameManager.reset()
	var main: Node = await _launch_as_main_scene()
	var layer: CanvasLayer = main.get_node("%IntroLayer") as CanvasLayer
	var world: Node2D = main.get_node("%World") as Node2D
	assert_int(layer.get_child_count()).is_equal(1)
	assert_int(world.get_child_count()).is_equal(0)
	assert_int(GameManager.state).is_equal(GameTypes.AppState.BOOT)
	var intro: StudioIntro = layer.get_child(0) as StudioIntro
	intro.skip()
	for i: int in 30:
		intro._process(FRAME)
	assert_int(layer.get_child_count()).is_equal(0)
	assert_int(world.get_child_count()).is_equal(1)
	assert_int(GameManager.state).is_equal(GameTypes.AppState.RUNNING)
	_leave_main_scene(main)


## Hand-over'da renk sıçraması yok: giriş, açılacak ekranın zeminine solar. Menü zemini sahne
## dosyasından bağımsız okunur; ilk turda oyunun temizleme rengi.
func test_intro_hands_over_to_the_color_of_the_next_screen() -> void:
	var menu_scene: Node = (load(MENU_SCENE_PATH) as PackedScene).instantiate()
	var menu_background: Color = (menu_scene.get_node("Background") as ColorRect).color
	menu_scene.free()
	var clear: Color = ProjectSettings.get_setting(
			"rendering/environment/defaults/default_clear_color")
	# Menüye açılış: bitiş zemini menünün zemini.
	var main: Node = _main_with_intro()
	var intro: StudioIntro = (main.get_node("%IntroLayer") as CanvasLayer).get_child(0) \
			as StudioIntro
	var handover: Color = intro.background_color_at(intro.handover_time())
	var menu_jump: float = ColorMetrics.difference(handover, menu_background)
	var skip_end: Color = intro.skip_background_at(0.5, 1.0)
	print("INTRO hand-over -> menu dE %.4f (sinir %.2f); clear dE %.4f" % [
		menu_jump, MAX_FRAME_DELTA_E, ColorMetrics.difference(clear, menu_background)])
	assert_float(menu_jump).is_less_equal(MAX_FRAME_DELTA_E)
	assert_float(ColorMetrics.difference(skip_end, menu_background)).is_less_equal(
			MAX_FRAME_DELTA_E)
	# İlk tur: ekrandaki oyun, temizleme renginin üstünde başlar.
	Progression.ftue_done = false
	GameManager.reset()
	var first: Node = auto_free(MAIN_SCENE.instantiate()) as Node
	add_child(first)
	GameManager.reset()
	first.call("_show_intro")
	var first_intro: StudioIntro = (first.get_node("%IntroLayer") as CanvasLayer).get_child(0) \
			as StudioIntro
	assert_float(ColorMetrics.difference(first_intro.background_color_at(
			first_intro.handover_time()), clear)).is_less_equal(MAX_FRAME_DELTA_E)


## Dokunuş görüntü alanından geçer; soldurma süresi 0 olsa bile (giriş hemen bitip Main düğümü
## kaldırsa da) olay güvenle işlenmiş sayılır.
func test_tap_with_zero_skip_fade_is_handled_before_the_node_goes_away() -> void:
	var main: Node = _main_with_intro()
	var layer: CanvasLayer = main.get_node("%IntroLayer") as CanvasLayer
	var intro: StudioIntro = layer.get_child(0) as StudioIntro
	var instant: TuningConfig = (load(TUNING_PATH) as TuningConfig).duplicate() as TuningConfig
	instant.studio_intro_skip_fade = 0.0
	intro.tuning = instant
	var viewport: Viewport = intro.get_viewport()
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.pressed = true
	viewport.push_input(touch)
	assert_bool(viewport.is_input_handled()).is_true()
	assert_int(layer.get_child_count()).is_equal(0)
	assert_int(GameManager.state).is_equal(GameTypes.AppState.MENU)


## Main'i gerçek açılıştaki gibi kök sahne olarak kurar (`current_scene`, `_ready`'den önce
## ayarlanır): `should_show` dalı ve giriş gerçekten çalışır.
func _launch_as_main_scene() -> Node:
	_previous_scene = get_tree().current_scene
	var main: Node = MAIN_SCENE.instantiate()
	_launched_main = main
	main.tree_entered.connect(func() -> void: get_tree().current_scene = main, CONNECT_ONE_SHOT)
	get_tree().root.add_child(main)
	await get_tree().process_frame
	return main


func _leave_main_scene(main: Node) -> void:
	_launched_main = null
	get_tree().current_scene = _previous_scene
	get_tree().root.remove_child(main)
	main.free()


## Giriş gösteren Main: gerçek açılışta kök sahne olur; testte alt düğüm olduğundan girişi
## `_show_intro` ile elle başlatırız (durum BOOT'a döndürülür).
func _main_with_intro() -> Node:
	Progression.ftue_done = true
	GameManager.reset()
	var main: Node = auto_free(MAIN_SCENE.instantiate()) as Node
	add_child(main)
	GameManager.reset()
	main.call("_show_intro")
	return main
