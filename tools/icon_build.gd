extends SceneTree
## Uygulama ikonunu kaynak SVG'lerden üretir ve ölçer (M6-06, ADR-115).
##
## Kaynak klasörde üç 108 × 108 birimlik SVG: icon_foreground.svg (şekil, saydam zemin),
## icon_background.svg (tek renkli zemin: tek <rect>, fill="#rrggbb"), icon_monochrome.svg
## (Android 13 temalı ikon; yalnızca saydamlığı kullanılır).
## build: Android katmanları (432 px), eski tip ana ikon (192 px) ve proje ikonu (icon.svg) yazılır.
## report: ölçüleri yazar (güvenli alan, 48 dp'de kontrast, tek renk ikonun örtüşmesi).
##
## Kullanım:
##   <godot> --headless --path . --script res://tools/icon_build.gd -- build [kaynak] [çıktı]
##   <godot> --headless --path . --script res://tools/icon_build.gd -- report [kaynak]
## Varsayılan kaynak ve çıktı res://branding/icon (Godot içe aktarmaz; dışa aktarma dosyadan okur).

const DEFAULT_DIR: String = "res://branding/icon"
const LAYER_PX: int = 432
const MAIN_PX: int = 192
## Eski tip ikonun köşe yarıçapı (kenarın oranı) ve proje ikonununki (72 birimlik kutuda).
const MAIN_CORNER: float = 0.18
const PROJECT_ICON_PATH: String = "res://icon.svg"
const PROJECT_ICON_CORNER: float = 14.0


func _init() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var mode: String = args[0] if args.size() > 0 else "report"
	var src: String = args[1] if args.size() > 1 else DEFAULT_DIR
	var out: String = args[2] if args.size() > 2 else src
	var code: int = 0
	if mode == "build":
		code = _build(src, out)
	if code == 0:
		code = _report(src)
	quit(code)


static func read_svg(dir: String, name: String) -> String:
	return FileAccess.get_file_as_string(dir.path_join(name))


## Zemin SVG'sinin rengi (tek <rect>, fill="#rrggbb").
static func background_color(svg: String) -> Color:
	var found: RegExMatch = RegEx.create_from_string("fill=\"(#[0-9a-fA-F]{6})\"").search(svg)
	return Color(found.get_string(1)) if found else Color.MAGENTA


## SVG'nin kök öğesinin içi (kök <svg …> ve </svg> hariç).
static func svg_inner(svg: String) -> String:
	var start: int = svg.find(">", svg.find("<svg")) + 1
	return svg.substr(start, svg.rfind("</svg>") - start).strip_edges()


## Proje ikonu: 72 birimlik görünen bölge, köşeleri yuvarlatılmış zemin + ön katman.
static func project_icon_svg(foreground: String, background: Color) -> String:
	var lines: PackedStringArray = [
		"<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"128\" height=\"128\" viewBox=\"18 18 72 72\">",
		"<!-- Üretildi: tools/icon_build.gd, kaynak branding/icon/*.svg; elle düzenlenmez. -->",
		"<rect x=\"18\" y=\"18\" width=\"72\" height=\"72\" rx=\"%s\" fill=\"#%s\"/>" % [
				PROJECT_ICON_CORNER, background.to_html(false)],
		svg_inner(foreground),
		"</svg>",
		"",
	]
	return "\n".join(lines)


## Eski tip ana ikon: zemin + ön katman, görünen 72 dp kırpılır, köşeler yuvarlatılır.
static func main_icon(foreground: Image, background: Color) -> Image:
	var full: int = roundi(MAIN_PX * IconMetrics.LAYER_DP / IconMetrics.VISIBLE_DP)
	var shown_full: Image = IconMetrics.composite(foreground, background)
	shown_full.resize(full, full, Image.INTERPOLATE_LANCZOS)
	var offset: int = (full - MAIN_PX) >> 1
	var img: Image = Image.create_empty(MAIN_PX, MAIN_PX, false, Image.FORMAT_RGBA8)
	var radius: float = MAIN_PX * MAIN_CORNER
	for y: int in MAIN_PX:
		for x: int in MAIN_PX:
			var shown: Color = shown_full.get_pixel(x + offset, y + offset)
			shown.a = _corner_coverage(x, y, radius)
			img.set_pixel(x, y, shown)
	return img


## Yuvarlak köşeli karenin pikseli örtme oranı (köşede yumuşak kenar).
static func _corner_coverage(x: int, y: int, radius: float) -> float:
	var cx: float = clampf(x + 0.5, radius, MAIN_PX - radius)
	var cy: float = clampf(y + 0.5, radius, MAIN_PX - radius)
	var d: float = Vector2(x + 0.5 - cx, y + 0.5 - cy).length()
	return clampf(radius - d + 0.5, 0.0, 1.0)


func _build(src: String, out: String) -> int:
	var fg_svg: String = read_svg(src, "icon_foreground.svg")
	var bg_svg: String = read_svg(src, "icon_background.svg")
	var mono_svg: String = read_svg(src, "icon_monochrome.svg")
	var fg: Image = IconMetrics.render_svg(fg_svg, LAYER_PX)
	var bg: Image = IconMetrics.render_svg(bg_svg, LAYER_PX)
	var mono: Image = IconMetrics.render_svg(mono_svg, LAYER_PX)
	if fg == null or bg == null or mono == null:
		printerr("HATA: kaynak SVG okunamadı: ", src)
		return 1
	var color: Color = background_color(bg_svg)
	var images: Dictionary[String, Image] = {
		"icon_foreground.png": fg,
		"icon_background.png": bg,
		"icon_monochrome.png": mono,
		"icon_main.png": main_icon(fg, color),
	}
	var err: Error = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	for file: String in images:
		if err == OK:
			err = images[file].save_png(out.path_join(file))
	if err == OK and out == DEFAULT_DIR:
		var icon: FileAccess = FileAccess.open(PROJECT_ICON_PATH, FileAccess.WRITE)
		if icon == null:
			err = FileAccess.get_open_error()
		else:
			icon.store_string(project_icon_svg(fg_svg, color))
			icon.close()
	if err != OK:
		printerr("HATA: yazılamadı (%s): %s" % [error_string(err), out])
		return 1
	print("YAZILDI: ", out)
	return 0


func _report(src: String) -> int:
	var fg: Image = IconMetrics.render_svg(read_svg(src, "icon_foreground.svg"), LAYER_PX)
	var mono: Image = IconMetrics.render_svg(read_svg(src, "icon_monochrome.svg"), LAYER_PX)
	var bg_svg: String = read_svg(src, "icon_background.svg")
	var bg: Color = background_color(bg_svg)
	var uniform: Variant = IconMetrics.uniform_color(IconMetrics.render_svg(bg_svg, LAYER_PX))
	var contrast: Dictionary = IconMetrics.contrast_at_launcher_size(fg, bg)
	var limit: float = IconMetrics.SAFE_DP / 2.0
	print("zemin #%s tek renk: %s" % [bg.to_html(false), uniform != null])
	print("güvenli alan: ön katman r = %.1f dp, tek renk r = %.1f dp (sınır %.1f)" % [
			IconMetrics.max_ink_radius_dp(fg), IconMetrics.max_ink_radius_dp(mono), limit])
	print("48 dp kontrast: %d şekil pikseli, en düşük %.2f, ortanca %.2f (sınır 3)" % [
			contrast["pixels"], contrast["min"], contrast["median"]])
	print("tek renk ikon örtüşmesi: %.2f" % IconMetrics.mask_overlap(fg, mono))
	return 0
