class_name CssKeyframes
extends RefCounted
## CSS @keyframes değerlendirmesi (M6-13, stüdyo giriş ekranı): cubic-bezier zamanlama fonksiyonu
## ve tek bir sayısal özelliğin (opaklık, x, y, açı, ölçek...) zaman çizgisi olan `Track`.
## Anlam CSS ile aynıdır:
## - Anahtar kare zamanı 0–1 kesirdir (yüzde / 100). Bir karenin easing'i, o kareden BAŞLAYAN
##   aralığa uygulanır; belirtilmeyen (null) aralıklar CSS'in varsayılanı `ease` kullanır.
## - "0%,12%{...}" iki ayrı kare gibi yazılır (aynı değer, iki kesir): aralık sabit kalır.
## - fill-mode both: ilk kareden önce ilk değer, son kareden sonra son değer.
## - Bir özelliği belirtmeyen karelere o özelliğin izinde yer verilmez; iz yalnızca onu belirten
##   komşu kareler arasında aralık kurar (CSS'in boşlukları doldurması budur).
## Tek bir kare dizisi, bir Track kurulduğunda değişmez dizilere kopyalanır; `Track.sample()`
## bellek ayırmaz (kare başına çağrılabilir).

## CSS varsayılanı `ease`: cubic-bezier(0.25, 0.1, 0.25, 1).
const EASE: Vector4 = Vector4(0.25, 0.1, 0.25, 1.0)
## CSS `linear`: cubic-bezier(0, 0, 1, 1) (kimlik, hızlı yol).
const LINEAR: Vector4 = Vector4(0.0, 0.0, 1.0, 1.0)
## x(s) = t çözümünde kabul edilen hata (Newton ve ikiye bölme için).
const SOLVE_EPSILON: float = 1.0e-7
const NEWTON_ITERATIONS: int = 8
const BISECTION_ITERATIONS: int = 64
## Türev bundan küçükse Newton adımı güvenilmez; ikiye bölmeye geçilir.
const MIN_SLOPE: float = 1.0e-6


## CSS cubic-bezier(x1, y1, x2, y2) zamanlama fonksiyonu: ilerleme `t` (0–1, zaman) için çıktı
## (0–1; taşan eğrilerde dışına çıkar). x(s) = t denklemi Newton ile, yakınsamazsa ikiye bölmeyle
## çözülür (hata ≤ 1e-6); sonra y(s) döner. t ≤ 0 → 0, t ≥ 1 → 1.
static func cubic_bezier(x1: float, y1: float, x2: float, y2: float, t: float) -> float:
	if t <= 0.0:
		return 0.0
	if t >= 1.0:
		return 1.0
	if x1 == y1 and x2 == y2:
		return t
	var s: float = t
	var solved: bool = false
	for i: int in NEWTON_ITERATIONS:
		var error: float = _bezier(x1, x2, s) - t
		if absf(error) < SOLVE_EPSILON:
			solved = true
			break
		var slope: float = _bezier_slope(x1, x2, s)
		if absf(slope) < MIN_SLOPE:
			break
		s -= error / slope
	if not solved or s < 0.0 or s > 1.0:
		var low: float = 0.0
		var high: float = 1.0
		s = t
		for i: int in BISECTION_ITERATIONS:
			var error: float = _bezier(x1, x2, s) - t
			if absf(error) < SOLVE_EPSILON:
				break
			if error > 0.0:
				high = s
			else:
				low = s
			s = (low + high) * 0.5
	return _bezier(y1, y2, s)


## `cubic_bezier` Vector4 (x1, y1, x2, y2) ile.
static func ease_value(curve: Vector4, t: float) -> float:
	return cubic_bezier(curve.x, curve.y, curve.z, curve.w, t)


## Bezier'in bir koordinatı: P0 = 0, P1 = a, P2 = b, P3 = 1.
static func _bezier(a: float, b: float, s: float) -> float:
	var inverse: float = 1.0 - s
	return 3.0 * inverse * inverse * s * a + 3.0 * inverse * s * s * b + s * s * s


## Bezier koordinatının s'e göre türevi.
static func _bezier_slope(a: float, b: float, s: float) -> float:
	var inverse: float = 1.0 - s
	return 3.0 * inverse * inverse * a + 6.0 * inverse * s * (b - a) + 3.0 * s * s * (1.0 - b)


## Tek bir sayısal özelliğin anahtar kare dizisi. Kare: `[kesir: float, değer: float]` ya da
## `[kesir, değer, easing]` (easing: Vector4 ya da null = `EASE`). Kesirler artan (eşit olabilir)
## sırada verilir. Örnek (CSS `0%,12%{o:0} 16%{o:1;timing:cubic-bezier(.7,0,.25,1)} 31%{o:1}`):
## `CssKeyframes.Track.new([[0.0, 0.0], [0.12, 0.0, Vector4(.7, 0, .25, 1)], [0.31, 1.0]])`.
class Track:
	extends RefCounted

	var _fractions: PackedFloat64Array = PackedFloat64Array()
	var _values: PackedFloat64Array = PackedFloat64Array()
	var _easings: PackedVector4Array = PackedVector4Array()

	func _init(keys: Array = []) -> void:
		var previous: float = -INF
		for key: Array in keys:
			assert(key.size() >= 2, "Anahtar kare en az [kesir, değer] olmalı")
			var fraction: float = float(key[0])
			assert(fraction >= previous, "Anahtar kareler artan sırada olmalı")
			previous = fraction
			_fractions.append(fraction)
			_values.append(float(key[1]))
			var easing: Variant = key[2] if key.size() > 2 else null
			_easings.append(easing as Vector4 if easing is Vector4 else CssKeyframes.EASE)

	## Kesirdeki değer (fill-mode both). Bellek ayırmaz; boş iz 0 döner.
	func sample(fraction: float) -> float:
		var count: int = _fractions.size()
		if count == 0:
			return 0.0
		if fraction < _fractions[0] or count == 1:
			return _values[0]
		if fraction >= _fractions[count - 1]:
			return _values[count - 1]
		var i: int = 0
		while fraction >= _fractions[i + 1]:
			i += 1
		var span: float = _fractions[i + 1] - _fractions[i]
		var progress: float = (fraction - _fractions[i]) / span
		var eased: float = CssKeyframes.ease_value(_easings[i], progress)
		return _values[i] + (_values[i + 1] - _values[i]) * eased

	## İzin son kare kesri (animasyon süresinin kesri).
	func last_fraction() -> float:
		return _fractions[_fractions.size() - 1] if not _fractions.is_empty() else 0.0
