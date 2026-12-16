extends GdUnitTestSuite
## Android dışa aktarım ayarı ölçüm için geçici değişir (M6-04: emülatöre x86_64; M6-03/M6-10:
## command_line/extra_args) ve elle geri alınır. Geri alınmazsa yayına girmesin: depodaki her
## Android ön ayarı (yayın ön ayarı da, M8-01) yalnızca 64 bit ARM içerir ve başlatma
## argümanı taşımaz. Ön ayarların sırası önemsizdir.

const PRESETS_PATH: String = "res://export_presets.cfg"

var _presets: ConfigFile


func before() -> void:
	_presets = ConfigFile.new()
	assert_int(_presets.load(PRESETS_PATH)).is_equal(OK)


func test_there_is_an_android_preset() -> void:
	assert_array(_android_options()).is_not_empty()


func test_only_64_bit_arm_ships() -> void:
	# Gerçek Android telefonlar ARM; x86 yalnızca emülatör içindir (M6-04) ve ≈ 30 MB ekler.
	# 32 bit (armeabi-v7a) kullanıcı kararıyla bırakıldı (2026-12-16, ADR-125): eklentilerle o
	# cihazlarda indirme 40,42 MB'tı (hedef < 40).
	for options: String in _android_options():
		assert_bool(bool(_presets.get_value(options, "architectures/arm64-v8a", false))) \
				.override_failure_message(options + ": arm64-v8a kapalı").is_true()
		assert_bool(bool(_presets.get_value(options, "architectures/armeabi-v7a", false))) \
				.override_failure_message(options + ": armeabi-v7a açık").is_false()
		assert_bool(bool(_presets.get_value(options, "architectures/x86", false))) \
				.override_failure_message(options + ": x86 açık").is_false()
		assert_bool(bool(_presets.get_value(options, "architectures/x86_64", false))) \
				.override_failure_message(options + ": x86_64 açık").is_false()


func test_no_measurement_launch_arguments() -> void:
	# --invincible, --perf gibi debug argümanları yalnızca ölçüm yapısına girer.
	for options: String in _android_options():
		assert_str(str(_presets.get_value(options, "command_line/extra_args", ""))) \
				.override_failure_message(options + ": başlatma argümanı var").is_empty()


func test_system_splash_shows_no_icon() -> void:
	# Kullanıcı kararı (2026-12-16): Android 12+ sistem açılış ekranında ikon görünmez, yalnızca
	# oyunun zemini; ardından stüdyo girişi (ADR-117). Boş bırakılırsa Godot uygulama ikonunu koyar.
	for options: String in _android_options():
		var path: String = str(_presets.get_value(options, "splash_screen/icon", ""))
		assert_str(path).override_failure_message(options + ": açılış ikonu boş (uygulama ikonu " \
				+ "görünür)").is_not_empty()
		var image: Image = Image.load_from_file(ProjectSettings.globalize_path(path))
		assert_object(image).override_failure_message(path + " açılmadı").is_not_null()
		if image == null:
			continue
		var opaque: int = 0
		for y: int in image.get_height():
			for x: int in image.get_width():
				if image.get_pixel(x, y).a > 0.0:
					opaque += 1
		assert_int(opaque).override_failure_message("%s: %d piksel saydam değil" % [path, opaque]) \
				.is_equal(0)


## Android ön ayarlarının seçenek bölümleri ("preset.N.options").
func _android_options() -> Array[String]:
	var found: Array[String] = []
	for section: String in _presets.get_sections():
		if section.count(".") == 1 and str(_presets.get_value(section, "platform", "")) == "Android":
			found.append(section + ".options")
	return found
