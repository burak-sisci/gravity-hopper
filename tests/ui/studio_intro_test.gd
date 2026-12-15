extends GdUnitTestSuite
## Stüdyo giriş ekranı (M6-13): süre ayarı sınırları, uygulamaya geçişte tek `finished`, dokunuşla
## geçme (süre ve tek sefer; olay görüntü alanından geçer), yalnızca sol fare tuşu, kare adımı,
## yalnızca işlemdeki ilk açılışta gösterilme, zemin renginin sıçramaması (kare başına OKLab
## farkı), CSS anahtar kare değerlerinin sabitlenmesi ve 11 ekran oranında + iki kötü telefon
## profilinde yerleşimin güvenli alanda kalması. Main ile entegrasyon: studio_intro_main_test.gd.

const UI := preload("res://tests/ui/ui_acceptance.gd")
const INTRO_SCENE: PackedScene = preload("res://scenes/ui/studio_intro.tscn")
const TUNING_PATH: String = "res://data/tuning/default_tuning.tres"
const INTRO_SCRIPTS: Array[String] = [
	"res://scripts/ui/studio_intro.gd", "res://scripts/ui/studio_intro_timeline.gd"]
const FRAME: float = 1.0 / 60.0
## Zemin renginin iki kare arasındaki en büyük OKLab sıçraması (gözün ayırdığı en küçük fark
## ≈ 0,02; yarısı).
const MAX_FRAME_DELTA_E: float = 0.01
## Yerleşim ölçüsü zamanları (döngü kesri): tam oturmuş pencere ve "nefes" tepesi (ölçek 1,04).
const SETTLED_FRACTIONS: Array[float] = [0.6, 0.62, 0.75]
## Logonun, güvenli alanın kısa kenarına oranla en küçük boyu.
const MIN_LOGO_SHARE: float = 0.25
const SKIP_TIMES: Array[float] = [0.1, 1.7, 4.0]
const DELTA_E_SKIP_TIMES: Array[float] = [0.5, 2.0, 4.0]

var _finished_count: int = 0


func before_test() -> void:
	_finished_count = 0
	StudioIntro.reset_shown_for_tests()
	SafeArea.simulate = false
	SafeArea.simulated_insets = Vector4.ZERO


func after_test() -> void:
	StudioIntro.reset_shown_for_tests()
	GameManager.reset()
	Progression.reset()


func test_tuning_bounds() -> void:
	var tuning: TuningConfig = load(TUNING_PATH) as TuningConfig
	assert_float(tuning.studio_intro_cycle).is_between(3.0, 6.0)
	assert_float(StudioIntro.HANDOVER_FRACTION * tuning.studio_intro_cycle).is_less_equal(5.6)
	assert_float(tuning.studio_intro_skip_fade).is_greater(0.0)
	assert_float(tuning.studio_intro_skip_fade).is_less_equal(0.3)


## Dokunulmazsa tam hand-over anında, bir kez: ne önce ne sonra.
func test_finishes_once_at_the_handover() -> void:
	var intro: StudioIntro = await _make_intro()
	var handover: float = intro.handover_time()
	var frames: int = 0
	var first_frame: int = -1
	while frames < int(handover * 60.0) + 120:
		intro._process(FRAME)
		frames += 1
		if first_frame < 0 and _finished_count > 0:
			first_frame = frames
		if first_frame < 0:
			assert_bool(intro.is_finished()).is_false()
			assert_float(intro.get_time()).is_less(handover)
	assert_int(_finished_count).is_equal(1)
	assert_bool(intro.is_finished()).is_true()
	assert_bool(intro.was_skipped()).is_false()
	# Hand-over, süre dolunca ilk karede: ≥ %93 ve en çok bir kare sonra.
	assert_float(first_frame * FRAME).is_between(handover - FRAME * 0.5, handover + FRAME * 1.5)
	print("INTRO handover frame=%d time=%.3f (beklenen %.3f)" % [
		first_frame, first_frame * FRAME, handover])


func test_a_tap_skips_within_the_fade_at_any_time() -> void:
	var tuning: TuningConfig = load(TUNING_PATH) as TuningConfig
	var allowed: int = ceili(tuning.studio_intro_skip_fade * 60.0) + 2
	for at: float in SKIP_TIMES:
		_finished_count = 0
		var intro: StudioIntro = await _make_intro()
		intro.set_time(at)
		assert_int(_finished_count).is_equal(0)
		var touch: InputEventScreenTouch = InputEventScreenTouch.new()
		touch.pressed = true
		intro.get_viewport().push_input(InputEventMouseMotion.new())
		assert_bool(intro.get_viewport().is_input_handled()).is_false()
		# Gerçek yol: olay görüntü alanına itilir (düğümün `_input`u doğrudan çağrılmaz).
		intro.get_viewport().push_input(touch)
		assert_bool(intro.get_viewport().is_input_handled()).override_failure_message(
				"dokunuş işlenmiş sayılmadı (%.1f sn)" % at).is_true()
		var frames: int = 0
		while not intro.is_finished() and frames < allowed + 30:
			intro._process(FRAME)
			frames += 1
		assert_int(frames).override_failure_message("geçme %d karede bitti (en çok %d) %.1f sn" % [
			frames, allowed, at]).is_less_equal(allowed)
		assert_int(_finished_count).is_equal(1)
		assert_bool(intro.was_skipped()).is_true()
		# İkinci dokunuş (ve süren soldurmadaki dokunuşlar) zararsız: yeni sinyal yok.
		intro.get_viewport().push_input(touch)
		intro.skip()
		for i: int in 10:
			intro._process(FRAME)
		assert_int(_finished_count).is_equal(1)
		print("INTRO tap at %.1f s finished after %d frames (en çok %d)" % [at, frames, allowed])


## Fare, ui_accept ve ikinci dokunuş da geçer; tekrarı yeni sinyal üretmez.
func test_mouse_and_accept_skip_and_repeats_are_harmless() -> void:
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.pressed = true
	press.button_index = MOUSE_BUTTON_LEFT
	var release: InputEventScreenTouch = InputEventScreenTouch.new()
	release.pressed = false
	var accept: InputEventAction = InputEventAction.new()
	accept.action = &"ui_accept"
	accept.pressed = true
	for event: InputEvent in [press, accept]:
		_finished_count = 0
		var intro: StudioIntro = await _make_intro()
		intro.set_time(1.0)
		intro._input(release)
		for i: int in 5:
			intro._process(FRAME)
		assert_int(_finished_count).override_failure_message("bırakma geçti").is_equal(0)
		assert_bool(intro.is_finished()).is_false()
		intro._input(event)
		intro._input(event)
		for i: int in 40:
			intro._process(FRAME)
		assert_int(_finished_count).is_equal(1)
		assert_bool(intro.was_skipped()).is_true()


## Fare tekerleği, sağ ve orta tuş geçmez (web/masaüstü: yalnızca sol tuş, Player.is_tap gibi).
func test_only_the_left_mouse_button_skips() -> void:
	var intro: StudioIntro = await _make_intro()
	intro.set_time(1.0)
	for button: int in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_RIGHT,
			MOUSE_BUTTON_MIDDLE]:
		var press: InputEventMouseButton = InputEventMouseButton.new()
		press.pressed = true
		press.button_index = button as MouseButton
		intro.get_viewport().push_input(press)
	for i: int in 30:
		intro._process(FRAME)
	assert_int(_finished_count).is_equal(0)
	assert_bool(intro.is_finished()).is_false()


## Kare adımı: ilk kareler 0,05 sn ile kısılır (soğuk açılış); sonra gerçek süre kullanılır ve
## yalnızca çok uzun bir takılma 0,1 sn'ye kısılır (takılma duvar süresine eklenir, animasyonu
## atlatmaz).
func test_frame_step_is_clamped_only_for_cold_start_and_hitches() -> void:
	var intro: StudioIntro = await _make_intro()
	intro._process(0.5)
	assert_float(intro.get_time()).is_equal_approx(StudioIntro.MAX_FRAME_STEP, 0.0001)
	for i: int in StudioIntro.COLD_START_FRAMES:
		intro._process(FRAME)
	var step_start: float = intro.get_time()
	intro._process(0.09)
	assert_float(intro.get_time() - step_start).is_equal_approx(0.09, 0.0001)
	step_start = intro.get_time()
	intro._process(2.0)
	assert_float(intro.get_time() - step_start).is_equal_approx(StudioIntro.HITCH_CAP, 0.0001)


## `wordmark_rect_at` bir sorgudur: başka bir zamanı sormak çizilen karenin yerleşimini bozmaz.
func test_wordmark_rect_query_keeps_the_current_layout() -> void:
	var intro: StudioIntro = await _make_intro()
	var cycle: float = (load(TUNING_PATH) as TuningConfig).studio_intro_cycle
	intro.set_time(0.75 * cycle)
	var fields: Array[String] = ["_studio_left", "_studio_spacing", "_studio_width", "_row_left",
			"_row_width", "_separator_left", "_letter_left"]
	var snapshot: Array = []
	for field: String in fields:
		snapshot.append(intro.get(field))
	var asked: Rect2 = intro.wordmark_rect_at(0.62 * cycle)
	assert_float(asked.size.x).is_greater(0.0)
	for i: int in fields.size():
		assert_str(var_to_str(intro.get(fields[i]))).override_failure_message(
				"%s sorgudan sonra değişti" % fields[i]).is_equal(var_to_str(snapshot[i]))


## Dolgunun kenar çizgisi: logo ×7 büyürken bile tuvalde 1 piksel kalır ve saydam parçada
## çizilmez (saydamken ikinci bindirme parlak halka verirdi; ölçüm: kare 5,45 sn'de p99 ΔE
## 0,150 → 0,029).
func test_fill_edge_line_stays_one_canvas_pixel_and_skips_translucent_pieces() -> void:
	for canvas_per_local: float in [0.5, 1.0, 1.15, 1.15 * 1.04, 1.15 * 7.0, 1.15 * 7.0 * 1.07]:
		assert_float(StudioIntro.edge_width(canvas_per_local) * canvas_per_local
				).is_equal_approx(StudioIntro.AA_EDGE_PX, 0.0001)
	assert_bool(StudioIntro.draws_edge(1.0)).is_true()
	for alpha: float in [0.0, 0.3, 0.55, 0.9, 0.99]:
		assert_bool(StudioIntro.draws_edge(alpha)).override_failure_message(
				"alfa %.2f için kenar çizilir" % alpha).is_false()


func test_should_show_only_on_the_first_launch_of_the_main_scene() -> void:
	var no_args: PackedStringArray = PackedStringArray()
	assert_bool(StudioIntro.should_show(false, no_args)).is_false()
	assert_bool(StudioIntro.should_show(true, no_args)).is_true()
	# Aynı işlemde ikinci kez (arka plandan dönüş) gösterilmez.
	assert_bool(StudioIntro.should_show(true, no_args)).is_false()
	StudioIntro.reset_shown_for_tests()
	var disabled: PackedStringArray = PackedStringArray([StudioIntro.NO_INTRO_ARG])
	assert_bool(OS.is_debug_build()).is_true()
	assert_bool(StudioIntro.should_show(true, disabled)).is_false()
	# Atlanan açılış sayacı tüketmez: argümansız ilk istek hâlâ gösterir.
	assert_bool(StudioIntro.should_show(true, no_args)).is_true()


## CSS anahtar kare değerleri (BES-Studio.dc.html) bağımsız olarak sabitlenir: tablo yanlış
## yazılırsa ya da kaydırılırsa bozulur.
func test_timeline_values_match_the_css_keyframes() -> void:
	var timeline: StudioIntroTimeline = StudioIntroTimeline.new()
	var checks: Array[Array] = [
		# [iz, döngü kesri, CSS değeri, ad]
		[timeline.logo_scale, 0.62, 1.04, "logo scale 62%"],
		[timeline.logo_scale, 0.93, 7.0, "logo scale 93%"],
		[timeline.logo_rotation, 0.5, 360.0, "logo rotate 50%"],
		[timeline.logo_rotation, 0.93, 380.0, "logo rotate 93%"],
		[timeline.logo_opacity, 0.84, 1.0, "logo opacity 84%"],
		[timeline.logo_opacity, 0.93, 0.0, "logo opacity 93%"],
		[timeline.core_rotation, 0.26, -200.0, "core rotate 26%"],
		[timeline.core_scale, 0.33, 1.32, "core scale 33%"],
		[timeline.core_scale, 0.37, 0.92, "core scale 37%"],
		[timeline.outline_dash_offset, 0.12, 1.0, "dash offset 12%"],
		[timeline.outline_dash_offset, 0.23, 0.0, "dash offset 23%"],
		[timeline.fill_opacity, 0.19, 0.0, "fl opacity 19%"],
		[timeline.fill_opacity, 0.25, 1.0, "fl opacity 25%"],
		[timeline.piece_scale, 0.24, 1.07, "pA scale 24%"],
		[timeline.piece_rotation, 0.24, -9.0, "pA rotate 24%"],
		[timeline.piece_x[0], 0.12, 110.0, "pA x 12%"],
		[timeline.piece_y[1], 0.12, 150.0, "pB y 12%"],
		[timeline.letter_y[0], 0.49, 115.0, "c0 y 49%"],
		[timeline.letter_y[0], 0.55, 0.0, "c0 y 55%"],
		[timeline.letter_y[2], 0.59, 0.0, "c2 y 59%"],
		[timeline.studio_spacing, 0.58, 10.0, "studio spacing 58%"],
		[timeline.studio_spacing, 0.68, 2.0, "studio spacing 68%"],
		[timeline.wordmark_opacity, 0.91, 0.0, "wm opacity 91%"],
		[timeline.wordmark_scale, 0.91, 1.12, "wm scale 91%"],
		[timeline.bar_fill_scale, 0.82, 1.0, "barfill 82%"],
		[timeline.bar_opacity, 0.49, 1.0, "bar opacity 49%"],
		[timeline.orbit_rotation, 0.86, 300.0, "orbit rotate 86%"],
		[timeline.shake_x, 0.25, 5.0, "shake x 25%"],
	]
	for check: Array in checks:
		var track: CssKeyframes.Track = check[0] as CssKeyframes.Track
		assert_float(track.sample(check[1] as float)).override_failure_message(
				"%s: beklenen %s" % [check[3], check[2]]).is_equal_approx(check[2] as float, 0.0001)


## Zemin: t = 0'da motorun açılış rengi, hand-over'da (varsayılan) oyunun temizleme rengi.
func test_background_starts_at_boot_color_and_ends_at_game_color() -> void:
	var intro: StudioIntro = auto_free(INTRO_SCENE.instantiate()) as StudioIntro
	var boot: Color = ProjectSettings.get_setting("application/boot_splash/bg_color")
	var clear: Color = ProjectSettings.get_setting(
			"rendering/environment/defaults/default_clear_color")
	assert_bool(intro.background_color_at(0.0).is_equal_approx(boot)).is_true()
	var handover: float = intro.handover_time()
	assert_bool(intro.background_color_at(handover).is_equal_approx(clear)).is_true()
	assert_bool(intro.background_color_at(handover + 1.0).is_equal_approx(clear)).is_true()
	# Ortada tasarım zemini.
	assert_bool(intro.background_color_at(0.6 * intro.handover_time()).is_equal_approx(
			StudioIntro.LOGO.bg)).is_true()


## Renk sıçraması yok: tüm zaman çizelgesinde ve 0,5 / 2 / 4 sn'de başlayan geçmelerde ardışık
## kareler arası OKLab farkı ≤ 0,01.
func test_background_never_jumps_between_frames() -> void:
	var intro: StudioIntro = auto_free(INTRO_SCENE.instantiate()) as StudioIntro
	var handover: float = intro.handover_time()
	var worst: float = 0.0
	var steps: int = ceili(handover * 60.0) + 1
	var previous: Color = intro.background_color_at(0.0)
	for i: int in range(1, steps + 1):
		var color: Color = intro.background_color_at(minf(i * FRAME, handover))
		worst = maxf(worst, ColorMetrics.difference(previous, color))
		previous = color
	var timeline_worst: float = worst
	var fade: float = (load(TUNING_PATH) as TuningConfig).studio_intro_skip_fade
	var skip_worst: float = 0.0
	for from: float in DELTA_E_SKIP_TIMES:
		previous = intro.background_color_at(from)
		var elapsed: float = 0.0
		while elapsed < fade + FRAME:
			elapsed += FRAME
			var color: Color = intro.skip_background_at(from, elapsed)
			skip_worst = maxf(skip_worst, ColorMetrics.difference(previous, color))
			previous = color
	print("INTRO max OKLab dE/frame: zaman çizelgesi %.4f, geçme %.4f (sınır %.2f)" % [
		timeline_worst, skip_worst, MAX_FRAME_DELTA_E])
	assert_float(timeline_worst).is_less_equal(MAX_FRAME_DELTA_E)
	assert_float(skip_worst).is_less_equal(MAX_FRAME_DELTA_E)


## 11 oranda, pay yokken ve iki kötü telefon profilinde: oturmuş logo ve yazı güvenli alanda,
## tam görünür (opaklık 1), logo kısa kenarın ≥ %25'i.
func test_layout_fits_the_safe_area_on_every_aspect() -> void:
	var worst_margin: float = INF
	var worst_label: String = ""
	var smallest_share: float = INF
	for profile: int in range(-1, UI.SAFE_PROFILES.size()):
		for aspect: float in UI.ASPECTS:
			var insets: Vector4 = Vector4.ZERO if profile < 0 else UI.SAFE_PROFILES[profile]
			var intro: StudioIntro = await _make_intro(aspect, SafeArea.content_insets(insets))
			var view: Vector2 = intro.size
			var safe: Rect2 = Rect2(insets.x, insets.y, view.x - insets.x - insets.z,
					view.y - insets.y - insets.w)
			# Tasarım tahtası, ekranların aldığı içerik payının dışına taşmaz (aynı paylar).
			var shift: Vector4 = SafeArea.content_insets(insets)
			var content: Rect2 = Rect2(shift.x, shift.y, view.x - shift.x - shift.z,
					view.y - shift.y - shift.w)
			assert_bool(content.grow(0.01).encloses(intro.artboard_rect())).override_failure_message(
					"profil %d oran %.3f tahta %s içerik alanı %s dışında" % [
						profile, aspect, intro.artboard_rect(), content]).is_true()
			for fraction: float in SETTLED_FRACTIONS:
				var t: float = fraction * intro.handover_time() / StudioIntro.HANDOVER_FRACTION
				var label: String = "profil %d oran %.3f t=%.2f" % [profile, aspect, fraction]
				var logo: Rect2 = intro.logo_rect_at(t)
				var words: Rect2 = intro.wordmark_rect_at(t)
				assert_bool(safe.encloses(logo)).override_failure_message(
						"%s logo %s güvenli alan %s dışında" % [label, logo, safe]).is_true()
				assert_bool(safe.encloses(words)).override_failure_message(
						"%s yazı %s güvenli alan %s dışında" % [label, words, safe]).is_true()
				assert_float(intro.logo_alpha_at(t)).is_equal(1.0)
				var share: float = logo.size.x / minf(safe.size.x, safe.size.y)
				smallest_share = minf(smallest_share, share)
				assert_float(share).override_failure_message("%s logo payı %.2f" % [
					label, share]).is_greater_equal(MIN_LOGO_SHARE)
				for rect: Rect2 in [logo, words]:
					var margin: float = minf(minf(rect.position.x - safe.position.x,
							rect.position.y - safe.position.y), minf(safe.end.x - rect.end.x,
							safe.end.y - rect.end.y))
					if margin < worst_margin:
						worst_margin = margin
						worst_label = label
			intro.get_parent().queue_free()
	print("INTRO layout: en dar pay %.1f px (%s), en küçük logo payı %.2f" % [
		worst_margin, worst_label, smallest_share])
	assert_float(worst_margin).is_greater(0.0)


## Tahta güvenli alana orantılı sığar, ortalanır; ekran boyu değişince yeniden hesaplanır.
func test_artboard_is_fitted_and_refitted_on_resize() -> void:
	var intro: StudioIntro = await _make_intro(UI.ASPECTS[0], Vector4(20.0, 90.0, 20.0, 20.0))
	var safe: Rect2 = intro.safe_rect()
	var view: Vector2 = intro.size
	assert_object(safe).is_equal(Rect2(20.0, 90.0, view.x - 40.0, view.y - 110.0))
	var board: Rect2 = intro.artboard_rect()
	assert_float(intro.content_scale()).is_equal_approx(
			minf(safe.size.x / StudioIntro.ARTBOARD.x, safe.size.y / StudioIntro.ARTBOARD.y), 0.0001)
	assert_bool(safe.encloses(board.grow(-0.01))).is_true()
	assert_vector(board.get_center()).is_equal_approx(safe.get_center(), Vector2.ONE * 0.5)
	var viewport: SubViewport = intro.get_viewport() as SubViewport
	viewport.size = UI.canvas_size(UI.ASPECTS[5])
	await get_tree().process_frame
	await get_tree().process_frame
	var refit: Rect2 = intro.artboard_rect()
	assert_bool(refit.size.is_equal_approx(board.size)).is_false()
	assert_vector(refit.get_center()).is_equal_approx(intro.safe_rect().get_center(),
			Vector2.ONE * 0.5)


## "Studio" ve BES harfleri gerçek kırpma kutularındadır (clip_contents); Studio kutusu açılırken
## yazının tam genişliğinden dar kalır.
func test_wordmark_uses_real_clip_boxes() -> void:
	var intro: StudioIntro = await _make_intro()
	var clips: Array[Control] = []
	for child: Node in intro.get_children():
		clips.append(child as Control)
	assert_int(clips.size()).is_equal(4)
	for clip: Control in clips:
		assert_bool(clip.clip_contents).is_true()
		assert_int(clip.mouse_filter).is_equal(Control.MOUSE_FILTER_IGNORE)
	var cycle: float = (load(TUNING_PATH) as TuningConfig).studio_intro_cycle
	intro.set_time(0.75 * cycle)
	var full: float = clips[3].size.x
	intro.set_time(0.63 * cycle)
	var partial: float = clips[3].size.x
	intro.set_time(0.2 * cycle)
	assert_bool(clips[3].visible).is_false()
	assert_float(partial).is_greater(0.0)
	assert_float(partial).is_less(full * 0.9)


## Çizilen renkler StudioLogo'dan gelir: giriş betiklerinde onaltılık ya da sayıyla yazılmış
## renk sabiti yoktur.
func test_colors_come_from_the_logo_resource() -> void:
	var literal: RegEx = RegEx.create_from_string(
			"Color\\(\\s*\"|Color\\(\\s*-?[0-9]|Color8\\(|from_hsv|#[0-9A-Fa-f]{6}")
	for path: String in INTRO_SCRIPTS:
		var source: String = FileAccess.get_file_as_string(path)
		var hit: RegExMatch = literal.search(source)
		assert_bool(hit == null).override_failure_message("%s: sabit renk '%s'" % [
			path, hit.get_string() if hit != null else ""]).is_true()
	var logo: StudioLogo = StudioIntro.LOGO
	assert_bool(logo.coral.is_equal_approx(Color("F87B5F"))).is_true()
	assert_bool(logo.yellow.is_equal_approx(Color("F7E495"))).is_true()


func _on_finished() -> void:
	_finished_count += 1


## Oranı ve içerik payları verilen ekranda giriş kurar ve başlatır; kareleri testler elle sürer
## (`_process` kapalı, `StudioIntro._process(delta)` doğrudan çağrılır).
func _make_intro(aspect: float = UI.ASPECTS[0], insets: Vector4 = Vector4.ZERO) -> StudioIntro:
	var viewport: SubViewport = SubViewport.new()
	viewport.size = UI.canvas_size(aspect)
	add_child(viewport)
	var intro: StudioIntro = INTRO_SCENE.instantiate() as StudioIntro
	viewport.add_child(intro)
	await get_tree().process_frame
	intro.set_insets(insets)
	intro.finished.connect(_on_finished)
	intro.start(load(TUNING_PATH) as TuningConfig)
	intro.set_process(false)
	auto_free(viewport)
	return intro
