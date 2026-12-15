extends GdUnitTestSuite
## CSS anahtar kare değerlendirmesi (M6-13): cubic-bezier doğruluğu ve Track'in CSS ile aynı
## davranışı (fill-mode both, aralık easing'i başlayan kareden gelir, eşit kareler sabit tutar).

## CSS `ease` (0,25 0,1 0,25 1) eğrisinin t = 0,5'teki bilinen değeri (tarayıcılarda 0,8024).
const EASE_AT_HALF: float = 0.8024
const EASE_TOLERANCE: float = 1.0e-3
## Çözücü doğruluğu: x(s) = t için bulunan s'in x'i en çok bu kadar sapar (kabul: 1e-6).
const SOLVER_TOLERANCE: float = 1.0e-6
## Taşan eğri (0,3 1,5 0,5 1): y 1'i aşmalı; en az bu kadar aşan bir örnek aranır.
const MIN_OVERSHOOT: float = 0.05
const SAMPLE_COUNT: int = 200
## Üç kareli deneme izi: 0 ve 0,2'de 0 (aralık sabit), 0,2'den 0,6'ya 0 -> 1 (özel easing), sonra 1.
const SLOW_START: Vector4 = Vector4(0.7, 0.0, 0.25, 1.0)


func test_ease_matches_known_css_value() -> void:
	var value: float = CssKeyframes.cubic_bezier(0.25, 0.1, 0.25, 1.0, 0.5)
	assert_float(value).is_equal_approx(EASE_AT_HALF, EASE_TOLERANCE)
	assert_float(CssKeyframes.ease_value(CssKeyframes.EASE, 0.5)).is_equal_approx(
			EASE_AT_HALF, EASE_TOLERANCE)


func test_endpoints_are_exact() -> void:
	for curve: Vector4 in [CssKeyframes.EASE, SLOW_START, Vector4(0.3, 1.5, 0.5, 1.0)]:
		assert_float(CssKeyframes.ease_value(curve, 0.0)).is_equal(0.0)
		assert_float(CssKeyframes.ease_value(curve, 1.0)).is_equal(1.0)
		# Aralık dışı ilerleme sınıra tutunur.
		assert_float(CssKeyframes.ease_value(curve, -0.5)).is_equal(0.0)
		assert_float(CssKeyframes.ease_value(curve, 1.5)).is_equal(1.0)


func test_linear_curve_is_identity() -> void:
	for i: int in SAMPLE_COUNT + 1:
		var t: float = float(i) / SAMPLE_COUNT
		assert_float(CssKeyframes.cubic_bezier(0.0, 0.0, 1.0, 1.0, t)).is_equal_approx(
				t, SOLVER_TOLERANCE)
		# x1 = y1 ve x2 = y2 olan her eğri kimliktir (ör. 0,3 0,3 0,8 0,8).
		assert_float(CssKeyframes.cubic_bezier(0.3, 0.3, 0.8, 0.8, t)).is_equal_approx(
				t, SOLVER_TOLERANCE)


func test_overshoot_curve_exceeds_one_and_returns() -> void:
	var peak: float = 0.0
	for i: int in SAMPLE_COUNT + 1:
		var t: float = float(i) / SAMPLE_COUNT
		peak = maxf(peak, CssKeyframes.cubic_bezier(0.3, 1.5, 0.5, 1.0, t))
	assert_float(peak).is_greater(1.0 + MIN_OVERSHOOT)
	assert_float(CssKeyframes.cubic_bezier(0.3, 1.5, 0.5, 1.0, 1.0)).is_equal(1.0)


## Çözücü doğruluğu: eğrinin tersi, x ile y'nin yer değiştirdiği eğridir; ease(ters(t)) = t olmalı.
## Newton'un zorlandığı dik eğriler de (0,7 0 0,25 1; 1 0 0 1) taranır.
func test_solver_is_accurate_via_inverse_curve() -> void:
	var curves: Array[Vector4] = [
		CssKeyframes.EASE, SLOW_START, Vector4(0.1, 0.6, 0.3, 1.0), Vector4(1.0, 0.0, 0.0, 1.0),
		Vector4(0.6, 0.0, 0.9, 0.4), Vector4(0.42, 0.0, 0.58, 1.0),
	]
	for curve: Vector4 in curves:
		var inverse: Vector4 = Vector4(curve.y, curve.x, curve.w, curve.z)
		for i: int in SAMPLE_COUNT + 1:
			var t: float = float(i) / SAMPLE_COUNT
			var y: float = CssKeyframes.ease_value(curve, t)
			var back: float = CssKeyframes.ease_value(inverse, y)
			# Dik eğrilerde y'deki 1e-6 hata, tersinde büyür; payı eğimin tersiyle sınırla.
			assert_float(back).override_failure_message("%s t=%f" % [curve, t]).is_equal_approx(
					t, 1.0e-4)


func test_track_fills_before_and_after() -> void:
	var track: CssKeyframes.Track = CssKeyframes.Track.new([[0.2, 3.0], [0.6, 7.0]])
	assert_float(track.sample(0.0)).is_equal(3.0)
	assert_float(track.sample(0.2)).is_equal(3.0)
	assert_float(track.sample(0.6)).is_equal(7.0)
	assert_float(track.sample(0.9)).is_equal(7.0)
	assert_float(track.sample(1.0)).is_equal(7.0)
	assert_float(track.last_fraction()).is_equal(0.6)


func test_default_easing_is_css_ease() -> void:
	var track: CssKeyframes.Track = CssKeyframes.Track.new([[0.0, 0.0], [1.0, 1.0]])
	assert_float(track.sample(0.5)).is_equal_approx(EASE_AT_HALF, EASE_TOLERANCE)
	var linear: CssKeyframes.Track = CssKeyframes.Track.new(
			[[0.0, 0.0, CssKeyframes.LINEAR], [1.0, 1.0]])
	assert_float(linear.sample(0.25)).is_equal_approx(0.25, SOLVER_TOLERANCE)


## Easing, ARALIĞI BAŞLATAN kareden gelir: ikinci kareninki üçüncü aralığa, birincininki
## ikinciye uygulanır; sondaki kareninki hiçbir şeye.
func test_easing_belongs_to_segment_that_starts_at_keyframe() -> void:
	var track: CssKeyframes.Track = CssKeyframes.Track.new([
		[0.0, 0.0, CssKeyframes.LINEAR],
		[0.5, 10.0, SLOW_START],
		[1.0, 20.0, Vector4(0.0, 1.0, 1.0, 0.0)],
	])
	# 0 → 0,5: lineer (0,25 ilerleme ⇒ 5).
	assert_float(track.sample(0.25)).is_equal_approx(5.0, 1.0e-5)
	# 0,5 → 1: SLOW_START; yarıda (t = 0,5) değer 10 + 10 * y(0,5).
	var expected: float = 10.0 + 10.0 * CssKeyframes.cubic_bezier(0.7, 0.0, 0.25, 1.0, 0.5)
	assert_float(track.sample(0.75)).is_equal_approx(expected, 1.0e-5)
	# Sıradan ease'ten ayırt edilir (ölçüm anlamlı): ikisi arasında belirgin fark var.
	var plain: float = 10.0 + 10.0 * CssKeyframes.ease_value(CssKeyframes.EASE, 0.5)
	assert_float(absf(expected - plain)).is_greater(0.5)


## "0%,12%{opacity:0}" iki kare: değer aralıkta sabit, 12%'den sonra yeni aralık başlar.
func test_equal_keyframes_hold_value() -> void:
	var track: CssKeyframes.Track = CssKeyframes.Track.new([
		[0.0, 0.0], [0.12, 0.0, CssKeyframes.LINEAR], [0.16, 1.0],
	])
	for i: int in 13:
		assert_float(track.sample(float(i) / 100.0)).is_equal(0.0)
	assert_float(track.sample(0.14)).is_equal_approx(0.5, SOLVER_TOLERANCE)
	assert_float(track.sample(0.16)).is_equal(1.0)


## Aynı kesirde iki kare (ör. 31%,100% sonrası ya da kesirli sıçrama): sıçrama anında sonraki
## kare geçerli, bölme hatası yok.
func test_duplicate_fraction_jumps_without_error() -> void:
	var track: CssKeyframes.Track = CssKeyframes.Track.new([
		[0.0, 1.0], [0.5, 1.0], [0.5, 4.0], [1.0, 4.0],
	])
	assert_float(track.sample(0.49)).is_equal(1.0)
	assert_float(track.sample(0.5)).is_equal(4.0)
	assert_float(track.sample(0.99)).is_equal(4.0)


func test_empty_and_single_key_tracks() -> void:
	assert_float(CssKeyframes.Track.new().sample(0.5)).is_equal(0.0)
	var single: CssKeyframes.Track = CssKeyframes.Track.new([[0.3, 2.5]])
	assert_float(single.sample(0.0)).is_equal(2.5)
	assert_float(single.sample(0.9)).is_equal(2.5)
