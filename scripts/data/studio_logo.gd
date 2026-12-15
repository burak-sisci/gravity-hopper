class_name StudioLogo
extends Resource
## BEŞ Studio logosunun vektör verisi ve renkleri (M6-13, data/branding/studio_logo.tres).
## Üç parça (iki mercan parça + sarı çekirdek) SVG yolu olarak durur; her yol tek kapalı alt yol,
## yalnızca mutlak M, C ve Z içerir. Koordinatlar `view_box` uzayındadır (SVG birimi). Tasarım
## kaynağı: BES-Studio.dc.html (kullanıcı kararı 2026-12-15, tasarım olduğu gibi korunur).

## Yol ayrıştırıcının dokunduğu komutlar; ötesi desteklenmez.
const CMD_MOVE: String = "M"
const CMD_CURVE: String = "C"
const CMD_CLOSE: String = "Z"
## Bir C komutunun sayı sayısı (c1.x c1.y c2.x c2.y p.x p.y).
const CURVE_NUMBER_COUNT: int = 6
## Bir M komutunun sayı sayısı.
const MOVE_NUMBER_COUNT: int = 2
## Eğriyi çokgene çevirirken en çok bölüm ve açı toleransı (derece); Curve2D.tessellate'e gider.
const TESSELLATE_MAX_STAGES: int = 5
const TESSELLATE_TOLERANCE_DEGREES: float = 4.0
## Başlangıç ve bitiş noktasının "aynı" sayılması için en büyük uzaklık (SVG birimi).
const CLOSURE_EPSILON: float = 0.001

## Mercan parça A: sağ üstten sol alta uzanan büyük parça (SVG 'd').
@export var piece_a_path: String = ""
## Mercan parça B: sol alttaki küçük parça (SVG 'd').
@export var piece_b_path: String = ""
## Sarı çekirdek (SVG 'd').
@export var core_path: String = ""
## Yolların koordinat uzayı: (x, y, genişlik, yükseklik). Parçalar bu kutu kare bir alana gerilir.
@export var view_box: Rect2 = Rect2(133.0, 75.0, 1100.0, 1100.0)
## Giriş ekranı zemini.
@export var bg: Color = Color("0F2F2A")
## Mercan: parçalar, ayraç, halkalar, kıvılcımlar.
@export var coral: Color = Color("F87B5F")
## Sarı: çekirdek, "Studio" yazısı, halkalar, kıvılcımlar.
@export var yellow: Color = Color("F7E495")
## Krem: "BES" yazısı.
@export var cream: Color = Color("F4EEDF")
## Beyaz parlamanın merkez rengi (çekirdek doğarken).
@export var flash_core: Color = Color("FFF8DC")


## SVG yolu ('d') Curve2D'ye çevirir. Yalnızca mutlak M, C, Z desteklenir; başka komutta ya da
## bozuk sayıda hata yazılır ve boş eğri döner. Önceki noktanın çıkış sapı `c1 - önceki`, yeni
## noktanın giriş sapı `c2 - yeni` olur (Godot'da sap, noktaya göre göreli). Z, başlangıç noktası
## sondan farklıysa düz bir çizgiyle başlangıca döner; aynıysa eğri zaten kapalıdır. Kapalı yolda
## son nokta başlangıçla aynı konumdadır (Curve2D'de kapalılık bayrağı yok): çokgen için
## `box_polygon` ya da `tessellate` sonucundan son noktayı atın.
static func parse_path(d: String) -> Curve2D:
	var curve: Curve2D = Curve2D.new()
	var numbers: PackedFloat64Array = PackedFloat64Array()
	var command: String = ""
	var start: Vector2 = Vector2.ZERO
	var current: Vector2 = Vector2.ZERO
	var closed: bool = false
	var index: int = 0
	var length: int = d.length()
	while index < length:
		var ch: String = d[index]
		if _is_command_letter(ch):
			if not _finish_command(curve, command, numbers):
				return Curve2D.new()
			if ch == CMD_CLOSE:
				if closed or curve.point_count == 0:
					push_error("StudioLogo.parse_path: Z yeri geçersiz")
					return Curve2D.new()
				current = curve.get_point_position(curve.point_count - 1)
				if current.distance_to(start) > CLOSURE_EPSILON:
					curve.add_point(start)
				closed = true
				command = ""
			elif ch == CMD_MOVE or ch == CMD_CURVE:
				if closed:
					push_error("StudioLogo.parse_path: Z'den sonra komut var (tek alt yol)")
					return Curve2D.new()
				command = ch
			else:
				push_error("StudioLogo.parse_path: desteklenmeyen komut '%s'" % ch)
				return Curve2D.new()
			numbers.clear()
			index += 1
		elif ch == " " or ch == "," or ch == "\n" or ch == "\t" or ch == "\r":
			index += 1
		else:
			var end: int = _number_end(d, index)
			if end == index or command == "":
				push_error("StudioLogo.parse_path: beklenmeyen karakter '%s' (%d)" % [ch, index])
				return Curve2D.new()
			numbers.append(d.substr(index, end - index).to_float())
			index = end
			# Tamamlanan her M ya da C grubunu hemen işle (bir komut birden çok grup alabilir).
			if command == CMD_MOVE and numbers.size() == MOVE_NUMBER_COUNT:
				if curve.point_count > 0:
					push_error("StudioLogo.parse_path: ikinci M (tek alt yol bekleniyor)")
					return Curve2D.new()
				start = Vector2(numbers[0], numbers[1])
				curve.add_point(start)
				numbers.clear()
			elif command == CMD_CURVE and numbers.size() == CURVE_NUMBER_COUNT:
				if curve.point_count == 0:
					push_error("StudioLogo.parse_path: C, M'den önce geldi")
					return Curve2D.new()
				var last: int = curve.point_count - 1
				var previous: Vector2 = curve.get_point_position(last)
				var control_out: Vector2 = Vector2(numbers[0], numbers[1])
				var control_in: Vector2 = Vector2(numbers[2], numbers[3])
				var point: Vector2 = Vector2(numbers[4], numbers[5])
				curve.set_point_out(last, control_out - previous)
				curve.add_point(point, control_in - point)
				numbers.clear()
	if not _finish_command(curve, command, numbers):
		return Curve2D.new()
	return curve


## SVG birimindeki noktayı `box` boyutlu kutunun içine taşır (view_box kutuya gerilir). Giriş
## ekranında parçalar 300 × 300'lük sahne kutusuna oturur.
func to_box_point(point: Vector2, box: Vector2) -> Vector2:
	return (point - view_box.position) / view_box.size * box


## Eğriyi `box` boyutlu kutuda YOL SIRASINDA çokgene çevirir (yinelenen kapanış noktası atılır).
## Dikkat: A ve çekirdek yolunun uç noktasında çok küçük bir kıvrım kendini keser (SVG'de
## sorunsuz dolar); bu çokgen doğrudan üçgenlenemez. Dolgu için `box_fill_polygons` kullanın.
func box_polygon(curve: Curve2D, box: Vector2) -> PackedVector2Array:
	var raw: PackedVector2Array = curve.tessellate(
			TESSELLATE_MAX_STAGES, TESSELLATE_TOLERANCE_DEGREES)
	if raw.size() > 1 and raw[0].distance_to(raw[raw.size() - 1]) <= CLOSURE_EPSILON:
		raw.remove_at(raw.size() - 1)
	var result: PackedVector2Array = PackedVector2Array()
	result.resize(raw.size())
	for i: int in raw.size():
		result[i] = to_box_point(raw[i], box)
	return result


## Kontur çizgisi: yol sırasında, kapanış noktası DAHİL (son nokta = ilk nokta) `box` kutusunda
## nokta dizisi. Başlangıçtan büyüyen çizim (stroke-dashoffset) için `trim_polyline` ile kırpılır.
func box_polyline(curve: Curve2D, box: Vector2) -> PackedVector2Array:
	var result: PackedVector2Array = box_polygon(curve, box)
	if not result.is_empty():
		result.append(result[0])
	return result


## Dolgu: kendini kesen kıvrımlar ayrılmış, her biri basit ve üçgenlenebilir çokgenler (`box`
## kutusunda). Ana gövde ilk sıradadır (alana göre sıralanır); uç kıvrımı (≈ 0,1–5 SVG birim²)
## ayrı küçük çokgen olur.
func box_fill_polygons(curve: Curve2D, box: Vector2) -> Array[PackedVector2Array]:
	var merged: Array[PackedVector2Array] = Geometry2D.merge_polygons(
			box_polygon(curve, box), PackedVector2Array())
	merged.sort_custom(func(a: PackedVector2Array, b: PackedVector2Array) -> bool:
		return _abs_area(a) > _abs_area(b))
	return merged


## Açık çizgiyi başından `fraction` (0–1) uzunluğu kadar keser; SVG'deki `pathLength = 1`,
## `stroke-dasharray: 1 1`, `stroke-dashoffset: 1 → 0` etkisi (çizilen kısım başlangıçtan büyür).
## Yeni dizi üretir; en az 2 nokta ve fraction ≤ 0 için boş döner.
static func trim_polyline(points: PackedVector2Array, fraction: float) -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array()
	if points.size() < 2 or fraction <= 0.0:
		return result
	if fraction >= 1.0:
		return points.duplicate()
	var total: float = 0.0
	for i: int in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	var remaining: float = total * fraction
	result.append(points[0])
	for i: int in range(1, points.size()):
		var segment: float = points[i - 1].distance_to(points[i])
		if segment >= remaining:
			var ratio: float = remaining / segment if segment > 0.0 else 0.0
			result.append(points[i - 1].lerp(points[i], ratio))
			return result
		remaining -= segment
		result.append(points[i])
	return result


## Üç yolun hepsini ayrıştırır: [A, B, çekirdek].
func parse_all() -> Array[Curve2D]:
	return [parse_path(piece_a_path), parse_path(piece_b_path), parse_path(core_path)]


## Çokgenin mutlak alanı (ayakkabı bağı formülü).
static func _abs_area(polygon: PackedVector2Array) -> float:
	var area: float = 0.0
	for i: int in polygon.size():
		var a: Vector2 = polygon[i]
		var b: Vector2 = polygon[(i + 1) % polygon.size()]
		area += a.x * b.y - b.x * a.y
	return absf(area) * 0.5


static func _is_command_letter(ch: String) -> bool:
	var code: int = ch.unicode_at(0)
	return (code >= 65 and code <= 90) or (code >= 97 and code <= 122)


## Sayının bittiği yer: sayı karakterleri 0-9 . - + (üstel yazım bu verilerde yok).
static func _number_end(d: String, from: int) -> int:
	var index: int = from
	var seen_dot: bool = false
	while index < d.length():
		var code: int = d.unicode_at(index)
		var is_digit: bool = code >= 48 and code <= 57
		if code == 45 or code == 43:
			if index != from:
				break
		elif code == 46:
			if seen_dot:
				break
			seen_dot = true
		elif not is_digit:
			break
		index += 1
	return index


## Komut bittiğinde yarım kalan sayı olmadığını doğrular.
static func _finish_command(curve: Curve2D, command: String, numbers: PackedFloat64Array) -> bool:
	if not numbers.is_empty():
		push_error("StudioLogo.parse_path: '%s' komutunda eksik sayı (%d)" % [
			command, numbers.size()])
		return false
	if command == CMD_CURVE and curve.point_count < 2:
		push_error("StudioLogo.parse_path: C komutu en az bir eğri üretmeli")
		return false
	return true
