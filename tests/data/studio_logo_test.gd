extends GdUnitTestSuite
## BEŞ Studio logo verisi (M6-13): üç yol .tres'ten yüklenir, Curve2D'ye doğru ayrışır, çokgen
## olarak üçgenlenebilir (kendini kesmez) ve renkler zeminde okunur (ADR-076, ölçülebilir).

const LOGO: StudioLogo = preload("res://data/branding/studio_logo.tres")
## SVG kontrol noktası sınırları (HTML'deki yollardan Python ile çıkarıldı): [x_min, x_max,
## y_min, y_max]. Eğri bu kutunun içinde kalır (Bezier dışbükey zarf özelliği).
const BOUNDS_A: Rect2 = Rect2(378.5, 102.8, 770.5, 810.0)
const BOUNDS_B: Rect2 = Rect2(223.3, 566.0, 489.9, 577.3)
const BOUNDS_CORE: Rect2 = Rect2(576.2, 541.2, 199.8, 230.8)
## Eğri sınırı, kontrol sınırından en çok bu kadar (kutunun kenar uzunluğunun oranı) içeride olur.
const MAX_INSET_RATIO: float = 0.1
## Sınır karşılaştırmasında kayan nokta ve tessellate payı (SVG birimi).
const EDGE_EPSILON: float = 0.5
## Yol başına eğri sayısı (M + n × C): HTML'deki sayılarla birebir.
const CURVES_A: int = 68
const CURVES_B: int = 59
const CURVES_CORE: int = 27
## Üçgenlerin alanı toplamı çokgenin alanından en çok bu oranda sapar (kendini kesen çokgende
## sapma büyür).
const MAX_AREA_ERROR: float = 0.005
const MIN_BODY_CONTRAST: float = 3.0
const MIN_TEXT_CONTRAST: float = 4.5
## Mercan ile sarı yan yana ayrışmalı. Tasarım renkleri ölçüldü: OKLab farkı 0,242 (kullanıcının
## onayladığı renkler; en yakın onaylı sektör çiftleri 0,15–0,2). Eşik ölçümün hemen altında.
const MIN_PIECE_DIFFERENCE: float = 0.24
## Bir renk kanalının 1/255'lik yuvarlama payı.
const CHANNEL: float = 1.0 / 255.0
const BOX: Vector2 = Vector2(300.0, 300.0)
## Dolgu en çok bu kadar çokgene bölünür (ana gövde + uç kıvrımı).
const MAX_FILL_POLYGONS: int = 2
## Ana gövde toplam alanın en az bu kadarıdır.
const MIN_MAIN_SHARE: float = 0.999


func test_resource_loads_with_paths() -> void:
	assert_object(LOGO).is_not_null()
	assert_str(LOGO.piece_a_path).is_not_empty()
	assert_str(LOGO.piece_b_path).is_not_empty()
	assert_str(LOGO.core_path).is_not_empty()
	assert_vector(LOGO.view_box.position).is_equal(Vector2(133.0, 75.0))
	assert_vector(LOGO.view_box.size).is_equal(Vector2(1100.0, 1100.0))
	# Üç yol birbirinden farklı.
	assert_bool(LOGO.piece_a_path == LOGO.piece_b_path).is_false()
	assert_bool(LOGO.piece_a_path == LOGO.core_path).is_false()
	assert_bool(LOGO.piece_b_path == LOGO.core_path).is_false()


func test_colors_match_design_hex() -> void:
	var expected: Dictionary[String, Color] = {
		"bg": Color("0F2F2A"), "coral": Color("F87B5F"), "yellow": Color("F7E495"),
		"cream": Color("F4EEDF"), "flash_core": Color("FFF8DC"),
	}
	var actual: Dictionary[String, Color] = {
		"bg": LOGO.bg, "coral": LOGO.coral, "yellow": LOGO.yellow, "cream": LOGO.cream,
		"flash_core": LOGO.flash_core,
	}
	for key: String in expected:
		var diff: float = absf(actual[key].r - expected[key].r) + absf(
				actual[key].g - expected[key].g) + absf(actual[key].b - expected[key].b)
		assert_float(diff).override_failure_message("%s tasarım rengi değil" % key).is_less(
				CHANNEL)


func test_paths_parse_into_closed_curves() -> void:
	var expected: Array[int] = [CURVES_A, CURVES_B, CURVES_CORE]
	var curves: Array[Curve2D] = LOGO.parse_all()
	for i: int in curves.size():
		var curve: Curve2D = curves[i]
		# M + n × C: n + 1 nokta; yol başlangıca döner (son nokta = ilk nokta).
		assert_int(curve.point_count).is_equal(expected[i] + 1)
		var first: Vector2 = curve.get_point_position(0)
		var last: Vector2 = curve.get_point_position(curve.point_count - 1)
		assert_float(first.distance_to(last)).is_less(StudioLogo.CLOSURE_EPSILON)


func test_parse_handles_are_relative_to_points() -> void:
	# C c1 c2 p: önceki noktanın çıkış sapı c1 - önceki, yeni noktanın giriş sapı c2 - yeni.
	var curve: Curve2D = StudioLogo.parse_path("M10 20C15 30 40 35 50 20Z")
	assert_int(curve.point_count).is_equal(3)
	assert_vector(curve.get_point_position(0)).is_equal(Vector2(10, 20))
	assert_vector(curve.get_point_out(0)).is_equal(Vector2(5, 10))
	assert_vector(curve.get_point_position(1)).is_equal(Vector2(50, 20))
	assert_vector(curve.get_point_in(1)).is_equal(Vector2(-10, 15))
	# Z, başlangıç sondan farklıysa düz çizgiyle başlangıca döner (sap yok).
	assert_vector(curve.get_point_position(2)).is_equal(Vector2(10, 20))
	assert_vector(curve.get_point_out(1)).is_equal(Vector2.ZERO)


func test_parse_closes_open_path_and_reads_negatives_and_repeated_curves() -> void:
	# Z başlangıca düz çizgi ekler; eksi sayılar ve yazılmamış tekrar eden C okunur.
	var curve: Curve2D = StudioLogo.parse_path("M0 0C0-10 10-10 10 0 20 10 30 10 30 0Z")
	assert_int(curve.point_count).is_equal(4)
	assert_vector(curve.get_point_out(0)).is_equal(Vector2(0, -10))
	assert_vector(curve.get_point_position(1)).is_equal(Vector2(10, 0))
	assert_vector(curve.get_point_position(2)).is_equal(Vector2(30, 0))
	assert_vector(curve.get_point_position(3)).is_equal(Vector2(0, 0))


## Desteklenmeyen komut, bozuk sayı ve çift alt yol hata yazar, boş eğri döner (sessizce yanlış
## çizmez). Hata iletisi gdUnit'in hata izleyicisiyle de denetlenir.
func test_unsupported_paths_push_error_and_return_empty_curve() -> void:
	var bad_paths: Dictionary[String, String] = {
		"M0 0L10 10Z": "StudioLogo.parse_path: desteklenmeyen komut 'L'",
		"M0 0c1 1 2 2 3 3z": "StudioLogo.parse_path: desteklenmeyen komut 'c'",
		"M0 0C1 1 2 2 3Z": "StudioLogo.parse_path: 'C' komutunda eksik sayı (5)",
		"C1 1 2 2 3 3": "StudioLogo.parse_path: C, M'den önce geldi",
		"M0 0C1 1 2 2 3 3M5 5": "StudioLogo.parse_path: ikinci M (tek alt yol bekleniyor)",
		"M0 0C1 1 2 2 3 3Z C1 1 2 2 3 3": "StudioLogo.parse_path: Z'den sonra komut var (tek alt yol)",
	}
	for bad: String in bad_paths:
		var result: Array[Curve2D] = []
		@warning_ignore("redundant_await")
		await assert_error(func() -> void: result.append(StudioLogo.parse_path(bad))
				).is_push_error(bad_paths[bad])
		assert_int(result.size()).is_equal(1)
		assert_int(result[0].point_count).override_failure_message(bad).is_equal(0)


func test_curve_bounds_match_control_point_bounds() -> void:
	var specs: Array[Array] = [
		[LOGO.piece_a_path, BOUNDS_A], [LOGO.piece_b_path, BOUNDS_B],
		[LOGO.core_path, BOUNDS_CORE],
	]
	for spec: Array in specs:
		var curve: Curve2D = StudioLogo.parse_path(spec[0] as String)
		var control: Rect2 = spec[1] as Rect2
		# Kontrol noktası sınırı yolun metninden bağımsız hesaplanır: noktalar + saplar.
		var from_handles: Rect2 = _control_bounds(curve)
		assert_float(from_handles.position.x).is_equal_approx(control.position.x, EDGE_EPSILON)
		assert_float(from_handles.position.y).is_equal_approx(control.position.y, EDGE_EPSILON)
		assert_float(from_handles.end.x).is_equal_approx(control.end.x, EDGE_EPSILON)
		assert_float(from_handles.end.y).is_equal_approx(control.end.y, EDGE_EPSILON)
		var drawn: Rect2 = _polygon_bounds(curve.tessellate(
				StudioLogo.TESSELLATE_MAX_STAGES, StudioLogo.TESSELLATE_TOLERANCE_DEGREES))
		var slack: float = EDGE_EPSILON
		assert_bool(control.grow(slack).encloses(drawn)).override_failure_message(
				"Eğri kontrol sınırının dışında: %s ⊄ %s" % [drawn, control]).is_true()
		# Sınırlara yakın: her kenar kutunun kenar uzunluğunun %10'undan fazla içeride değil.
		var inset: float = MAX_INSET_RATIO * maxf(control.size.x, control.size.y)
		assert_float(drawn.position.x - control.position.x).is_between(-slack, inset)
		assert_float(drawn.position.y - control.position.y).is_between(-slack, inset)
		assert_float(control.end.x - drawn.end.x).is_between(-slack, inset)
		assert_float(control.end.y - drawn.end.y).is_between(-slack, inset)


## Dolgu çokgenleri: her biri basit (kendini kesmez), üçgenlenebilir ve üçgen alanı çokgen alanına
## eşit; toplam alan ham konturun alanıdır (kıvrım kaybolmaz); ana gövde alanın hemen hepsi.
func test_fill_polygons_are_triangulable_and_simple() -> void:
	for path: String in [LOGO.piece_a_path, LOGO.piece_b_path, LOGO.core_path]:
		var curve: Curve2D = StudioLogo.parse_path(path)
		var raw: PackedVector2Array = LOGO.box_polygon(curve, BOX)
		assert_int(raw.size()).is_greater(30)
		# Yinelenen kapanış noktası atılmış: ilk ve son nokta ayrı; kutuya sığar.
		assert_float(raw[0].distance_to(raw[raw.size() - 1])).is_greater(0.0)
		assert_bool(Rect2(Vector2.ZERO, BOX).grow(1.0).encloses(_polygon_bounds(raw))).is_true()
		var raw_area: float = absf(_signed_area(raw))
		assert_float(raw_area).is_greater(1000.0)
		var fills: Array[PackedVector2Array] = LOGO.box_fill_polygons(curve, BOX)
		assert_int(fills.size()).is_between(1, MAX_FILL_POLYGONS)
		var total: float = 0.0
		for polygon: PackedVector2Array in fills:
			var triangles: PackedInt32Array = Geometry2D.triangulate_polygon(polygon)
			assert_int(triangles.size()).override_failure_message("Üçgenlenemedi").is_greater(0)
			assert_int(triangles.size() % 3).is_equal(0)
			assert_int(_crossings(polygon)).override_failure_message(
					"Dolgu çokgeni kendini kesiyor").is_equal(0)
			var triangle_area: float = 0.0
			for t: int in range(0, triangles.size(), 3):
				triangle_area += _triangle_area(
						polygon[triangles[t]], polygon[triangles[t + 1]], polygon[triangles[t + 2]])
			var area: float = absf(_signed_area(polygon))
			assert_float(absf(triangle_area - area) / area).is_less(MAX_AREA_ERROR)
			total += area
		assert_float(absf(total - raw_area) / raw_area).is_less(MAX_AREA_ERROR)
		assert_float(absf(_signed_area(fills[0])) / total).is_greater(MIN_MAIN_SHARE)


## Ham kontur en çok bir küçük uç kıvrımıyla kendini keser (tasarımdaki yolların kendi özelliği):
## sınır bozulursa (ör. sap yönü ters ayrışırsa) çok sayıda kesişme çıkar ve test düşer.
func test_raw_outline_has_at_most_one_tip_loop() -> void:
	for path: String in [LOGO.piece_a_path, LOGO.piece_b_path, LOGO.core_path]:
		var raw: PackedVector2Array = LOGO.box_polygon(StudioLogo.parse_path(path), BOX)
		assert_int(_crossings(raw)).is_less_equal(1)


func test_polyline_closes_and_trims_from_start() -> void:
	var curve: Curve2D = StudioLogo.parse_path(LOGO.piece_b_path)
	var line: PackedVector2Array = LOGO.box_polyline(curve, BOX)
	assert_vector(line[0]).is_equal(line[line.size() - 1])
	var full: float = _length(line)
	assert_float(full).is_greater(100.0)
	assert_int(StudioLogo.trim_polyline(line, 0.0).size()).is_equal(0)
	assert_int(StudioLogo.trim_polyline(line, 1.0).size()).is_equal(line.size())
	for fraction: float in [0.1, 0.5, 0.9]:
		var part: PackedVector2Array = StudioLogo.trim_polyline(line, fraction)
		assert_float(_length(part) / full).is_equal_approx(fraction, 1.0e-4)
		assert_vector(part[0]).is_equal(line[0])


func test_colors_are_readable_on_background() -> void:
	assert_float(ColorMetrics.contrast_ratio(LOGO.coral, LOGO.bg)).is_greater_equal(
			MIN_BODY_CONTRAST)
	assert_float(ColorMetrics.contrast_ratio(LOGO.yellow, LOGO.bg)).is_greater_equal(
			MIN_BODY_CONTRAST)
	assert_float(ColorMetrics.contrast_ratio(LOGO.cream, LOGO.bg)).is_greater_equal(
			MIN_TEXT_CONTRAST)
	# "Studio" yazısı sarı ve metin: normal metin eşiğini de geçmeli.
	assert_float(ColorMetrics.contrast_ratio(LOGO.yellow, LOGO.bg)).is_greater_equal(
			MIN_TEXT_CONTRAST)


func test_coral_and_yellow_are_distinct() -> void:
	assert_float(ColorMetrics.difference(LOGO.coral, LOGO.yellow)).is_greater_equal(
			MIN_PIECE_DIFFERENCE)


## Eğrinin nokta ve sap konumlarının sınırı (kontrol noktası sınırı).
func _control_bounds(curve: Curve2D) -> Rect2:
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in curve.point_count:
		var position: Vector2 = curve.get_point_position(i)
		points.append(position)
		points.append(position + curve.get_point_in(i))
		points.append(position + curve.get_point_out(i))
	return _polygon_bounds(points)


func _polygon_bounds(points: PackedVector2Array) -> Rect2:
	var bounds: Rect2 = Rect2(points[0], Vector2.ZERO)
	for point: Vector2 in points:
		bounds = bounds.expand(point)
	return bounds


func _signed_area(polygon: PackedVector2Array) -> float:
	var area: float = 0.0
	for i: int in polygon.size():
		var a: Vector2 = polygon[i]
		var b: Vector2 = polygon[(i + 1) % polygon.size()]
		area += a.x * b.y - b.x * a.y
	return area * 0.5


func _triangle_area(a: Vector2, b: Vector2, c: Vector2) -> float:
	return absf((b - a).cross(c - a)) * 0.5


## Çokgenin kenarları arasındaki kesişme sayısı (komşu kenarlar sayılmaz).
func _crossings(polygon: PackedVector2Array) -> int:
	var count: int = 0
	var n: int = polygon.size()
	for a: int in n:
		for b: int in range(a + 2, n):
			if a == 0 and b == n - 1:
				continue
			var hit: Variant = Geometry2D.segment_intersects_segment(
					polygon[a], polygon[(a + 1) % n], polygon[b], polygon[(b + 1) % n])
			if hit != null:
				count += 1
	return count


func _length(points: PackedVector2Array) -> float:
	var total: float = 0.0
	for i: int in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	return total
