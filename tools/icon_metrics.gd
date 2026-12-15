class_name IconMetrics
extends RefCounted
## Uygulama ikonu ölçüleri (M6-06, ADR-115). Android uyarlanabilir ikonu 108 dp'lik katmanlardan
## oluşur; başlatıcı ortadaki 72 dp'yi bir maskeyle gösterir, maske ne olursa olsun yalnızca
## ortadaki 66 dp çaplı daire kesin görünür (güvenli alan). tools/ yayın sürümüne girmez.

## Katman boyu, güvenli alan çapı ve görünen bölge (dp; Android adaptive icon belgesi).
const LAYER_DP: float = 108.0
const SAFE_DP: float = 66.0
const VISIBLE_DP: float = 72.0
## Başlatıcıdaki ikon boyu (dp) ve en kötü yoğunlukta (mdpi) piksel karşılığı: 1 dp = 1 px.
const LAUNCHER_DP: int = 48
## Bu saydamlığın üstündeki piksel şeklin parçası sayılır (güvenli alan ölçüsü; kenar
## yumuşatmasının en soluk izi bile alanın içinde kalmalı).
const INK_ALPHA: float = 0.02
## Kontrast ölçüsünde şekil pikseli: yarıdan çok örtülü (yumuşak parıltı ve kenar sayılmaz).
const SHAPE_ALPHA: float = 0.5


## SVG metnini kare piksel görüntüye çizer (SVG 108 × 108 birim olmalı).
static func render_svg(svg: String, px: int) -> Image:
	var img: Image = Image.new()
	var err: Error = img.load_svg_from_string(svg, float(px) / LAYER_DP)
	if err != OK:
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


## Güvenli alan sınırı (dp, yarıçap) px'lik çizimde: kenar yumuşatması en çok bir pikselin
## köşegeni kadar taşabilir (şekil tam sınırda: kullanıcının ikonunda daire r 33).
static func safe_limit_dp(px: int) -> float:
	return SAFE_DP / 2.0 + sqrt(2.0) * LAYER_DP / px


## Şeklin merkezden en uzak noktasının uzaklığı (dp): pikselin merkeze en uzak köşesi alınır.
static func max_ink_radius_dp(layer: Image) -> float:
	var size: int = layer.get_width()
	var center: float = size / 2.0
	var radius: float = 0.0
	for y: int in size:
		for x: int in size:
			if layer.get_pixel(x, y).a > INK_ALPHA:
				var dx: float = absf(x + 0.5 - center) + 0.5
				var dy: float = absf(y + 0.5 - center) + 0.5
				radius = maxf(radius, Vector2(dx, dy).length())
	return radius * LAYER_DP / size


## Şekli oluşturan piksel sayısı (saydamlık SHAPE_ALPHA üstü).
static func shape_pixels(layer: Image) -> int:
	var count: int = 0
	for y: int in layer.get_height():
		for x: int in layer.get_width():
			if layer.get_pixel(x, y).a >= SHAPE_ALPHA:
				count += 1
	return count


## Katman tek renk ve opak mı; öyleyse o renk, değilse null.
static func uniform_color(layer: Image) -> Variant:
	var first: Color = layer.get_pixel(0, 0)
	if first.a < 1.0:
		return null
	for y: int in layer.get_height():
		for x: int in layer.get_width():
			var c: Color = layer.get_pixel(x, y)
			if not c.is_equal_approx(first) or c.a < 1.0:
				return null
	return first


## Ön katmanı tam boyda zeminin üstüne bindirir (opak sonuç). Başlatıcı da önce bindirip sonra
## küçültür; saydam pikseller (0, 0, 0, 0) bindirilmeden küçültülürse kenarlar siyaha karışır.
static func composite(foreground: Image, background: Color) -> Image:
	var img: Image = foreground.duplicate() as Image
	for y: int in img.get_height():
		for x: int in img.get_width():
			var c: Color = img.get_pixel(x, y)
			img.set_pixel(x, y, background.lerp(Color(c.r, c.g, c.b, 1.0), c.a))
	return img


## İkon başlatıcıda 48 dp'de (mdpi) göründüğünde şekil–zemin kontrastı. Katmanlar 432 px'te
## bindirilir, sonra 72 px'e küçültülür (108 dp → 72 px, 1 dp = 1 px). Şekil pikseli: aynı
## küçültmeden geçen ön katman saydamlığı ≥ SHAPE_ALPHA ve görünen ortadaki 48 px'lik dairede.
## Her şekil pikselinin zeminle WCAG kontrastı ölçülür.
## Dönüş: {"pixels": şekil pikseli sayısı, "min": en düşük kontrast, "median": ortanca}.
static func contrast_at_launcher_size(foreground: Image, background: Color) -> Dictionary:
	var px: int = roundi(LAUNCHER_DP * LAYER_DP / VISIBLE_DP)
	var shown: Image = composite(foreground, background)
	shown.resize(px, px, Image.INTERPOLATE_LANCZOS)
	var mask: Image = foreground.duplicate() as Image
	mask.resize(px, px, Image.INTERPOLATE_LANCZOS)
	var center: float = px / 2.0
	var limit: float = LAUNCHER_DP / 2.0
	var ratios: Array[float] = []
	for y: int in px:
		for x: int in px:
			if mask.get_pixel(x, y).a < SHAPE_ALPHA:
				continue
			if Vector2(x + 0.5 - center, y + 0.5 - center).length() > limit:
				continue
			ratios.append(ColorMetrics.contrast_ratio(shown.get_pixel(x, y), background))
	if ratios.is_empty():
		return {"pixels": 0, "min": 0.0, "median": 0.0, "p05": 0.0, "below_3": 0}
	ratios.sort()
	var below: int = 0
	for r: float in ratios:
		if r < 3.0:
			below += 1
	return {"pixels": ratios.size(), "min": ratios[0], "median": ratios[ratios.size() >> 1],
			"p05": ratios[floori(ratios.size() * 0.05)], "below_3": below}


## İki katmanın şekil maskelerinin örtüşmesi (kesişim / birleşim; tek renkli ikon için).
static func mask_overlap(a: Image, b: Image) -> float:
	var both: int = 0
	var either: int = 0
	for y: int in a.get_height():
		for x: int in a.get_width():
			var in_a: bool = a.get_pixel(x, y).a >= SHAPE_ALPHA
			var in_b: bool = b.get_pixel(x, y).a >= SHAPE_ALPHA
			if in_a and in_b:
				both += 1
			if in_a or in_b:
				either += 1
	return float(both) / either if either > 0 else 0.0
