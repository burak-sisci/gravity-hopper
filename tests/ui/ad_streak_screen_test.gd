extends GdUnitTestSuite
## Reklam serisi ekranı (M7-05, roadmap "UI kabulü", GDD §21): beş ... on bir en-boy oranında, iki
## kötü telefon profilinde ve iki dilde öğeler çakışmaz, düğmeler dokunulabilir, en kötü değerlerle
## metinler sığar ve okunur. Davranış: sıradaki ödül, adım (n/5), bugün kalan hak, izle düğmesinin
## açık/kapalı durumu, durum yazıları ve seri kuralları (ekran kapanınca biter, dolum yok bozmaz).
## Ölçüler ve eşikler ortak: ui_acceptance.gd. Sahte arka uç ve geçici kayıt kullanılır.

const UI: GDScript = preload("res://tests/ui/ui_acceptance.gd")
const SCREEN_SCENE: PackedScene = preload("res://scenes/ui/ad_streak_screen.tscn")
## Görünür yaprak öğeler: geri, başlık, adım, sıradaki ödül, kalan hak, durum, izle (+ kazanılan).
const ITEMS: int = 7
const ITEMS_WITH_GAIN: int = 8
## Sığması gereken en kötü değer: son turlar 99999 Glimmer → T = 5000, 5. adım 80.000.
const WORST_RUN: int = 99999
## Orta aşama turu (T = 7, GDD §21 örneği).
const MID_RUN: int = 140
const BASE_DAY: int = 20800
const SECONDS_PER_DAY: int = 86400
## Ekran kipleri (_prepare).
const MODE_READY: int = 0
const MODE_GAINED: int = 1
const MODE_LOADING: int = 2
const MODE_DONE: int = 3
const MODE_PLAYING: int = 4
const MODE_NO_FILL: int = 5
const MODE_EARLY: int = 6
const MODES: Array[int] = [MODE_READY, MODE_GAINED, MODE_LOADING, MODE_DONE, MODE_PLAYING,
		MODE_NO_FILL, MODE_EARLY]

var _now: int = 0
var _fake: FakeAdBackend
var _closed: int = 0
var _watches: int = 0


func before_test() -> void:
	Progression.reset()
	GameManager.reset()
	_now = BASE_DAY * SECONDS_PER_DAY + 12 * 3600
	DailyChallenge.clock = func() -> int: return _now
	_closed = 0
	_watches = 0
	_fake = FakeAdBackend.new()
	Events.ad_streak_screen_closed.connect(_on_closed)
	Events.ad_streak_watch_requested.connect(_on_watch_requested)


func after_test() -> void:
	Events.ad_streak_screen_closed.disconnect(_on_closed)
	Events.ad_streak_watch_requested.disconnect(_on_watch_requested)
	AdService.use_backend(null)
	Events.ad_streak_screen_closed.emit()
	DailyChallenge.clock = Callable()
	GameManager.reset()
	Progression.reset()
	Settings.apply_language()


func test_layout_holds_on_every_aspect_profile_language_and_mode() -> void:
	for profile: int in UI.SAFE_PROFILES.size():
		for aspect: float in UI.ASPECTS:
			for locale: String in UI.LOCALES:
				TranslationServer.set_locale(locale)
				for mode: int in MODES:
					var screen: AdStreakScreen = await _open(aspect, profile, mode)
					var items: Array[Control] = UI.leaves(screen)
					var expected: int = ITEMS_WITH_GAIN if mode == MODE_GAINED else ITEMS
					assert_int(items.size()).override_failure_message(
							"kip %d: %d öğe %s" % [mode, items.size(), items.map(
									func(item: Control) -> String: return item.name)]).is_equal(expected)
					var problems: Array[String] = UI.profile_problems(items, screen, profile)
					assert_array(problems).override_failure_message(
							"profil %d %s %.3f kip %d: %s" % [profile, locale, aspect, mode,
							problems]).is_empty()
					screen.get_parent().queue_free()


## İki dilde ve her kipte en kötü değerlerle: düğme yazıları kutularında, yazılar sütuna sığar,
## en az iki satır (kutular iki satırlık), font her harfi içerir (× ve … dahil).
func test_texts_fit_in_both_languages() -> void:
	for locale: String in UI.LOCALES:
		TranslationServer.set_locale(locale)
		for mode: int in MODES:
			var screen: AdStreakScreen = await _open(UI.ASPECTS[0], 0, mode)
			assert_array(UI.font_size_problems(UI.leaves(screen))).is_empty()
			var column: Control = screen.get_node("Column") as Control
			var room: float = column.size.x
			for item: Control in UI.leaves(screen):
				if item is Button:
					var button_problems: Array[String] = UI.button_fit_problems(item as Button)
					assert_array(button_problems).override_failure_message("%s kip %d: %s" % [
						locale, mode, button_problems]).is_empty()
				else:
					var label: Label = item as Label
					assert_array(UI.glyph_problems(UI.label_font(label), label.text)).is_empty()
					var lines: int = label.get_line_count()
					assert_int(lines).override_failure_message("%s kip %d: '%s' %d satır" % [
						locale, mode, label.text, lines]).is_less_equal(2)
					assert_int(label.get_visible_line_count()).override_failure_message(
							"%s kip %d: '%s' kutuya sığmıyor" % [locale, mode, label.text]) \
							.is_equal(lines)
					assert_float(label.get_minimum_size().x).override_failure_message(
							"%s '%s' sütundan geniş" % [locale, label.text]).is_less_equal(room)
			screen.get_parent().queue_free()


## Kontrast (WCAG) en kötü zeminde (ekranın kendi zemini): düğme yazısı ≥ 4,5, kapalı düğme ≥ 3,
## her kipte yazıların çekirdeği ≥ 4,5.
func test_text_contrast() -> void:
	var ground: Color = Color(0.012, 0.02, 0.05)
	assert_array(UI.button_contrast_problems(ground)).is_empty()
	for mode: int in MODES:
		var screen: AdStreakScreen = await _open(UI.ASPECTS[0], 0, mode)
		ground = (screen.get_node("Background") as ColorRect).color
		for item: Control in UI.leaves(screen):
			if item is Label:
				var problems: Array[String] = UI.label_contrast_problems(item as Label, ground)
				assert_array(problems).override_failure_message("kip %d: %s" % [
					mode, problems]).is_empty()
		screen.get_parent().queue_free()


## Açılış: adım 1/5, sıradaki ödül T, bugün 10 hak, izle düğmesi açık; ödül sonrası kazanılan yazı,
## "bir tane daha?" ve ikiye katlanmış sıradaki ödül; adım beşte durur.
func test_the_screen_shows_next_reward_step_and_ads_left() -> void:
	var screen: AdStreakScreen = await _open(UI.ASPECTS[0], 0, MODE_READY)
	assert_str((screen.get_node("%StepLabel") as Label).text).is_equal(tr("AD_STREAK_STEP") % [1, 5])
	assert_array(_numbers((screen.get_node("%NextLabel") as Label).text)).is_equal([7])
	assert_array(_numbers((screen.get_node("%LeftLabel") as Label).text)).is_equal([10])
	assert_bool((screen.get_node("%GainedLabel") as Control).visible).is_false()
	var watch: Button = screen.get_node("%WatchButton") as Button
	assert_bool(watch.disabled).is_false()
	assert_str(watch.text).is_equal("AD_STREAK_WATCH")
	var expected: Array[int] = [7, 14, 28, 56, 112, 112]
	for index: int in expected.size():
		watch.pressed.emit()
		await get_tree().process_frame
		assert_int(Progression.ads.streak_ads_today()).is_equal(index + 1)
		assert_array(_numbers((screen.get_node("%GainedLabel") as Label).text)).is_equal(
				[expected[index]])
		assert_str(watch.text).is_equal("AD_STREAK_MORE")
		var next: int = expected[mini(index + 1, expected.size() - 1)]
		assert_array(_numbers((screen.get_node("%NextLabel") as Label).text)).is_equal([next])
		assert_array(_numbers((screen.get_node("%LeftLabel") as Label).text)).is_equal(
				[10 - index - 1])
		assert_array(_numbers((screen.get_node("%StepLabel") as Label).text)).is_equal(
				[mini(index + 2, 5), 5])
	assert_int(Progression.glimmers).is_equal(7 + 14 + 28 + 56 + 112 + 112)
	assert_int(_watches).is_equal(6)
	screen.get_parent().queue_free()


## Geri düğmesi ekranı kapatır ve seriyi bitirir (ad_streak_screen_closed); yeniden
## açılınca 1. adım.
## Durum değişimi (tur başlaması gibi) de kapatır; kapalı ekran kapatma olayı yaymaz.
func test_closing_ends_the_streak() -> void:
	var screen: AdStreakScreen = await _open(UI.ASPECTS[0], 0, MODE_READY)
	(screen.get_node("%WatchButton") as Button).pressed.emit()
	assert_int(AdService.streak_position()).is_equal(2)
	(screen.get_node("%BackButton") as Button).pressed.emit()
	assert_bool(screen.visible).is_false()
	assert_int(_closed).is_equal(1)
	assert_int(AdService.streak_position()).is_equal(1)
	screen.close()
	assert_int(_closed).is_equal(1)
	Events.ad_streak_screen_requested.emit()
	assert_bool(screen.visible).is_true()
	assert_array(_numbers((screen.get_node("%NextLabel") as Label).text)).is_equal([7])
	assert_bool((screen.get_node("%GainedLabel") as Control).visible).is_false()
	Events.app_state_changed.emit(GameTypes.AppState.RUNNING)
	assert_bool(screen.visible).is_false()
	assert_int(_closed).is_equal(2)
	screen.get_parent().queue_free()


## İzle düğmesi hazır reklam yokken, reklam sürerken ve hak bitince kapalı; durum yazısı nedenini
## söyler; dolum yokluğu ve erken kapanış seriyi bozmaz.
func test_watch_button_states_and_status_texts() -> void:
	var screen: AdStreakScreen = await _open(UI.ASPECTS[0], 0, MODE_LOADING)
	var watch: Button = screen.get_node("%WatchButton") as Button
	assert_bool(watch.disabled).is_true()
	assert_int(screen.status()).is_equal(AdStreakScreen.Status.LOADING)
	_fake.load_ok = true
	AdService._on_retry_due(AdService._load_token)
	assert_bool(watch.disabled).is_false()
	assert_int(screen.status()).is_equal(AdStreakScreen.Status.READY)
	# Reklam sürerken. İlk ödül tabandır (en kötü tur yerleşim içindir: sayıyı sabitlemeyiz).
	var first_reward: int = AdService.streak_next_reward()
	_fake.manual = true
	watch.pressed.emit()
	assert_int(screen.status()).is_equal(AdStreakScreen.Status.PLAYING)
	assert_bool(watch.disabled).is_true()
	_fake.finish()
	assert_int(screen.status()).is_equal(AdStreakScreen.Status.READY)
	assert_int(AdService.streak_position()).is_equal(2)
	# Erken kapanış: ödül yok, seri aynı, yazı ödül için sonuna kadar izlemeyi söyler.
	_fake.manual = false
	_fake.show_script = FakeAdBackend.ShowScript.CLOSE_EARLY
	watch.pressed.emit()
	assert_int(screen.status()).is_equal(AdStreakScreen.Status.EARLY)
	assert_int(AdService.streak_position()).is_equal(2)
	assert_int(Progression.glimmers).is_equal(first_reward)
	# Dolum yok: yeni reklam yüklenemez; yazı bunu söyler, seri aynı kalır. Erken kapanıştan sonra
	# yeni reklam yüklenmişti: dolum yokluğu için arka uç yeniden bağlanır.
	_fake.show_script = FakeAdBackend.ShowScript.REWARD
	_fake.load_ok = false
	AdService.use_backend(null)
	AdService.use_backend(_fake)
	watch.pressed.emit()
	assert_int(AdService.streak_position()).is_equal(2)
	# Hak bitince: Yarın gel, düğme kapalı.
	_fake.load_ok = true
	AdService._on_retry_due(AdService._load_token)
	for index: int in 9:
		Progression.ads.record_streak_ad()
	screen.refresh()
	assert_int(screen.status()).is_equal(AdStreakScreen.Status.DONE)
	assert_bool(watch.disabled).is_true()
	assert_array(_numbers((screen.get_node("%LeftLabel") as Label).text)).is_equal([0])
	screen.get_parent().queue_free()


func test_texts_in_both_languages() -> void:
	TranslationServer.set_locale("tr")
	assert_str(tr("AD_STREAK_WATCH")).is_equal("REKLAM İZLE")
	assert_str(tr("AD_STREAK_MORE")).is_equal("BİR TANE DAHA?")
	assert_str(tr("AD_STREAK_STEP") % [2, 5]).is_equal("ADIM 2/5")
	assert_str(tr("AD_STREAK_LEFT") % 8).is_equal("BUGÜN KALAN: 8")
	assert_str(tr("AD_STREAK_STATUS_DONE")).is_equal("YARIN YENİDEN GEL")
	TranslationServer.set_locale("en")
	assert_str(tr("AD_STREAK_WATCH")).is_equal("WATCH AD")
	assert_str(tr("AD_STREAK_MORE")).is_equal("ONE MORE?")
	assert_str(tr("AD_STREAK_STEP") % [2, 5]).is_equal("STEP 2/5")
	assert_str(tr("AD_STREAK_LEFT") % 8).is_equal("TODAY: 8 LEFT")
	assert_str(tr("AD_STREAK_STATUS_DONE")).is_equal("COME BACK TOMORROW")


## Oranı ve güvenli alan profilini verilen ekranda kurar, kipe göre hazırlar ve açar.
func _open(aspect: float, profile: int, mode: int) -> AdStreakScreen:
	AdService.use_backend(null)
	Progression.reset()
	for index: int in 5:
		Progression.ads.record_run(MID_RUN if mode == MODE_READY else WORST_RUN, 5)
	_fake = FakeAdBackend.new()
	_fake.load_ok = mode != MODE_LOADING and mode != MODE_NO_FILL
	_fake.manual = mode == MODE_PLAYING
	if mode == MODE_EARLY:
		_fake.show_script = FakeAdBackend.ShowScript.CLOSE_EARLY
	AdService.use_backend(_fake)
	var viewport: SubViewport = SubViewport.new()
	viewport.size = UI.canvas_size(aspect)
	add_child(viewport)
	var screen: AdStreakScreen = SCREEN_SCENE.instantiate() as AdStreakScreen
	viewport.add_child(screen)
	UI.apply_safe_profile(screen, profile)
	screen.open()
	match mode:
		MODE_GAINED:
			Events.ad_streak_watch_requested.emit()
		MODE_DONE:
			for index: int in 10:
				Progression.ads.record_streak_ad()
		MODE_PLAYING:
			AdService.show_rewarded(GameTypes.AdPurpose.STREAK)
		MODE_NO_FILL, MODE_EARLY:
			if mode == MODE_EARLY:
				_fake.show_script = FakeAdBackend.ShowScript.CLOSE_EARLY
				Events.ad_streak_watch_requested.emit()
			else:
				AdService.show_rewarded(GameTypes.AdPurpose.STREAK)
	screen.refresh()
	await get_tree().process_frame
	await get_tree().process_frame
	return screen


## Yazıdaki sayılar (ekranda gösterilen değerler).
func _numbers(text: String) -> Array[int]:
	var found: Array[int] = []
	var pattern: RegEx = RegEx.create_from_string("\\d+")
	for hit: RegExMatch in pattern.search_all(text):
		found.append(int(hit.get_string()))
	return found


func _on_closed() -> void:
	_closed += 1


func _on_watch_requested() -> void:
	_watches += 1
