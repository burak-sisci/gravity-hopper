extends GdUnitTestSuite
## Uygulama ikonu ve açılış renkleri (M6-06, ADR-115, ADR-118; ölçüler tools/icon_metrics.gd).
## Kaynak branding/icon/*.svg (kullanıcının tasarımı, 2026-12-15); PNG'ler ve icon.svg
## tools/icon_build.gd ile üretilir. Ön katman iki gruptan oluşur: "plate" (gece dairesi) ve
## "marks" (altıgenler, çekirdekler; dairenin üstünde).
## - Uyarlanabilir ikonda şekil ortadaki 66 dp çaplı güvenli dairede (Android belgesi): başlatıcı
##   maskesi ne olursa olsun kesilmez. Daire tam sınırda (r 33): kenar yumuşatmasına bir piksel pay.
## - 48 dp'de (mdpi, 1 dp = 1 px) kontrast ≥ 3 (WCAG, arayüz öğesi), her katman altındakine karşı:
##   daire ↔ zemin her pikselde (ölçülen en düşük 3,13); çizgiler ↔ daire piksellerin %95'inde
##   (çizgi 48 dp'de 1,6 px; en düşük 2,87 olan 4 / 380 piksel yarı örtülü kenar; %5'lik 3,95).
##   Katmanlar önce bindirilip sonra küçültülür; ters sırada kenarlar siyaha karışıp yanlış düşük
##   çıkar.
## - İkon zemini tek renk (mercan). Açılışta görünen öbür renkler (Godot boot ekranı, ilk kare)
##   oyun zemini #050A1A.
## - Tek renkli (temalı) ikon ön katmanın çizgileriyle aynı şekil; daireyi temalı ikonda sistem
##   boyar.
## - Üretilen dosyalar kaynakla güncel: SVG değişip derleme unutulursa test düşer.

const IconBuild: GDScript = preload("res://tools/icon_build.gd")
const SOURCE_DIR: String = "res://branding/icon"
const PRESETS_PATH: String = "res://export_presets.cfg"
const MIN_CONTRAST: float = 3.0
## Kontrastı ölçülen şekil pikseli en az bu kadar olmalı (ölçünün boş geçmemesi için).
const MIN_SHAPE_PIXELS: int = 100
## İnce çizgilerde kontrastı ölçülen yüzdelik dilim (bkz. başlık).
const LINE_PERCENTILE_KEY: String = "p05"
## Tek renkli (temalı) ikonun ön katmanın çizgileriyle aynı şekil olması: maske örtüşmesi.
const MIN_MONO_OVERLAP: float = 0.95
## Bir renk kanalının 1/255'lik yuvarlama payı.
const CHANNEL: float = 1.0 / 255.0

var _foreground: Image
var _marks: Image
var _plate_svg: String
var _monochrome: Image
var _background_svg: String


func before() -> void:
	_foreground = IconMetrics.render_svg(_source("icon_foreground.svg"), IconBuild.LAYER_PX)
	_marks = IconMetrics.render_svg(IconBuild.svg_group(_source("icon_foreground.svg"), "marks"),
			IconBuild.LAYER_PX)
	_plate_svg = IconBuild.svg_group(_source("icon_foreground.svg"), "plate")
	_monochrome = IconMetrics.render_svg(_source("icon_monochrome.svg"), IconBuild.LAYER_PX)
	_background_svg = _source("icon_background.svg")


func test_shape_inside_safe_zone() -> void:
	var limit: float = IconMetrics.safe_limit_dp(IconBuild.LAYER_PX)
	for layer: String in ["icon_foreground.svg", "icon_monochrome.svg"]:
		var img: Image = IconMetrics.render_svg(_source(layer), IconBuild.LAYER_PX)
		var radius: float = IconMetrics.max_ink_radius_dp(img)
		assert_float(radius).override_failure_message(
				"%s: şekil merkezden %.1f dp uzakta, güvenli alan %.1f dp" % [layer, radius, limit]) \
				.is_less_equal(limit)


func test_plate_contrast_at_48_dp() -> void:
	var plate: Image = IconMetrics.render_svg(_plate_svg, IconBuild.LAYER_PX)
	var result: Dictionary = IconMetrics.contrast_at_launcher_size(plate, _background())
	assert_int(int(result["pixels"])).is_greater_equal(MIN_SHAPE_PIXELS)
	assert_float(float(result["min"])).override_failure_message(
			"48 dp'de daire–zemin en düşük kontrast %.2f (sınır %.1f)" % [result["min"], MIN_CONTRAST]) \
			.is_greater_equal(MIN_CONTRAST)


func test_marks_contrast_at_48_dp() -> void:
	var result: Dictionary = IconMetrics.contrast_at_launcher_size(_marks, _plate_color())
	assert_int(int(result["pixels"])).is_greater_equal(MIN_SHAPE_PIXELS)
	assert_float(float(result[LINE_PERCENTILE_KEY])).override_failure_message(
			"48 dp'de çizgi–daire kontrastı %%5'lik dilimde %.2f (sınır %.1f; en düşük %.2f)" % [
				result[LINE_PERCENTILE_KEY], MIN_CONTRAST, result["min"]]) \
			.is_greater_equal(MIN_CONTRAST)


func test_background_is_one_flat_color() -> void:
	var layer: Image = IconMetrics.render_svg(_background_svg, IconBuild.LAYER_PX)
	var flat: Variant = IconMetrics.uniform_color(layer)
	assert_bool(flat != null).override_failure_message("ikon zemini tek renk değil").is_true()


func test_monochrome_is_the_marks_shape() -> void:
	assert_float(IconMetrics.mask_overlap(_marks, _monochrome)).is_greater_equal(MIN_MONO_OVERLAP)


func test_launch_colors_are_the_game_background() -> void:
	# Godot'un boot ekranı görselsiz ve düz zeminli; ilk kare de aynı renk (beyaz ya da gri kare yok).
	assert_bool(bool(ProjectSettings.get_setting("application/boot_splash/show_image"))).is_false()
	_assert_game_color(ProjectSettings.get_setting("application/boot_splash/bg_color") as Color,
			"boot ekranı zemini")
	var presets: ConfigFile = ConfigFile.new()
	assert_int(presets.load(PRESETS_PATH)).is_equal(OK)
	for options: String in _android_options(presets):
		# Gradle derlemesinde sistem açılış ekranının zemini (ADR-115); onsuz etkisiz.
		_assert_game_color(presets.get_value(options, "splash_screen/background_color", Color.WHITE)
				as Color, options + " splash_screen/background_color")


func test_android_presets_use_built_icons() -> void:
	var expected: Dictionary[String, String] = {
		"launcher_icons/main_192x192": "icon_main.png",
		"launcher_icons/adaptive_foreground_432x432": "icon_foreground.png",
		"launcher_icons/adaptive_background_432x432": "icon_background.png",
		"launcher_icons/adaptive_monochrome_432x432": "icon_monochrome.png",
	}
	var presets: ConfigFile = ConfigFile.new()
	assert_int(presets.load(PRESETS_PATH)).is_equal(OK)
	var sections: Array[String] = _android_options(presets)
	assert_array(sections).is_not_empty()
	for options: String in sections:
		for key: String in expected:
			assert_str(str(presets.get_value(options, key, ""))).override_failure_message(
					"%s: %s" % [options, key]).is_equal(SOURCE_DIR.path_join(expected[key]))


func test_built_files_match_sources() -> void:
	var bg: Color = _background()
	var built: Dictionary[String, Image] = {
		"icon_foreground.png": _foreground,
		"icon_monochrome.png": _monochrome,
		"icon_background.png": IconMetrics.render_svg(_background_svg, IconBuild.LAYER_PX),
		"icon_main.png": IconBuild.main_icon(_foreground, bg),
	}
	for file: String in built:
		var on_disk: Image = Image.load_from_file(SOURCE_DIR.path_join(file))
		assert_bool(on_disk != null).override_failure_message(file + " yok").is_true()
		on_disk.convert(Image.FORMAT_RGBA8)
		assert_bool(on_disk.get_data() == built[file].get_data()).override_failure_message(
				file + " kaynak SVG'lerle güncel değil: tools/icon_build.gd -- build").is_true()
	var project_icon: String = FileAccess.get_file_as_string(IconBuild.PROJECT_ICON_PATH)
	assert_str(project_icon).override_failure_message("icon.svg güncel değil").is_equal(
			IconBuild.project_icon_svg(_source("icon_foreground.svg"), bg))


# --- Ölçülerin kendisi: kötü örneği yakalıyor, iyisini geçiriyor ---

func test_safe_zone_metric_catches_shape_at_the_edge() -> void:
	var inside: Image = IconMetrics.render_svg(_circle_svg(54, 54, 30, "#ffffff"), IconBuild.LAYER_PX)
	var edge: Image = IconMetrics.render_svg(_circle_svg(54, 54, 36, "#ffffff"), IconBuild.LAYER_PX)
	assert_float(IconMetrics.max_ink_radius_dp(inside)).is_between(30.0, 31.0)
	assert_float(IconMetrics.max_ink_radius_dp(edge)).is_greater(IconMetrics.SAFE_DP / 2.0)
	# Bir birim taşan daire (r 34) payla da yakalanır; tam sınırdaki (r 33) geçer.
	var over: Image = IconMetrics.render_svg(_circle_svg(54, 54, 34, "#ffffff"), IconBuild.LAYER_PX)
	var at: Image = IconMetrics.render_svg(_circle_svg(54, 54, 33, "#ffffff"), IconBuild.LAYER_PX)
	var limit: float = IconMetrics.safe_limit_dp(IconBuild.LAYER_PX)
	assert_float(IconMetrics.max_ink_radius_dp(over)).is_greater(limit)
	assert_float(IconMetrics.max_ink_radius_dp(at)).is_less_equal(limit)


func test_contrast_metric_catches_dark_shape() -> void:
	var bg: Color = Color("#050a1a")
	var dim: Image = IconMetrics.render_svg(_circle_svg(54, 54, 20, "#2a3550"), IconBuild.LAYER_PX)
	var bright: Image = IconMetrics.render_svg(_circle_svg(54, 54, 20, "#00d9ff"), IconBuild.LAYER_PX)
	assert_float(float(IconMetrics.contrast_at_launcher_size(dim, bg)["min"])).is_less(MIN_CONTRAST)
	assert_float(float(IconMetrics.contrast_at_launcher_size(bright, bg)["min"])) \
			.is_greater(MIN_CONTRAST)


func test_line_contrast_metric_catches_dim_lines() -> void:
	var fg: String = _source("icon_foreground.svg")
	var dim: String = IconBuild.svg_group(
			fg.replace("#00d9ff", "#2a3550").replace("#b794ff", "#2a3550"), "marks")
	var result: Dictionary = IconMetrics.contrast_at_launcher_size(
			IconMetrics.render_svg(dim, IconBuild.LAYER_PX), _plate_color())
	assert_float(float(result[LINE_PERCENTILE_KEY])).is_less(MIN_CONTRAST)


func test_svg_group_keeps_nested_groups() -> void:
	var marks: String = IconBuild.svg_group(_source("icon_foreground.svg"), "marks")
	assert_int(marks.count("<g")).is_equal(marks.count("</g>"))
	assert_int(marks.count("<line")).is_equal(6)
	assert_bool(marks.contains("<circle")).is_false()
	assert_str(IconBuild.svg_group(_source("icon_foreground.svg"), "yok")).not_contains("<g")


func test_uniform_metric_catches_two_colors() -> void:
	var two: String = _background_svg.replace("</svg>",
			"<rect width=\"10\" height=\"10\" fill=\"#ffffff\"/></svg>")
	assert_bool(IconMetrics.uniform_color(IconMetrics.render_svg(two, 108)) == null).is_true()


func _source(file: String) -> String:
	return IconBuild.read_svg(SOURCE_DIR, file)


func _background() -> Color:
	return IconBuild.background_color(_background_svg)


func _plate_color() -> Color:
	return IconBuild.background_color(_plate_svg)


## Oyunun ilk karesinin rengi (default_clear_color) ile kanal başına en çok 1/255 fark.
func _assert_game_color(color: Color, what: String) -> void:
	var game: Color = ProjectSettings.get_setting("rendering/environment/defaults/default_clear_color")
	var off: float = maxf(absf(color.r - game.r), maxf(absf(color.g - game.g), absf(color.b - game.b)))
	assert_float(off).override_failure_message("%s #%s, oyun zemini #%s" % [
			what, color.to_html(false), game.to_html(false)]).is_less_equal(CHANNEL)


func _circle_svg(cx: int, cy: int, r: int, fill: String) -> String:
	return ("<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"108\" height=\"108\" "
			+ "viewBox=\"0 0 108 108\"><circle cx=\"%d\" cy=\"%d\" r=\"%d\" fill=\"%s\"/></svg>") % [
				cx, cy, r, fill]


func _android_options(presets: ConfigFile) -> Array[String]:
	var found: Array[String] = []
	for section: String in presets.get_sections():
		if section.count(".") == 1 and str(presets.get_value(section, "platform", "")) == "Android":
			found.append(section + ".options")
	return found
