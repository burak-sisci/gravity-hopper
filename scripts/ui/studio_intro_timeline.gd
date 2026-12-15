class_name StudioIntroTimeline
extends RefCounted
## Stüdyo giriş animasyonunun CSS @keyframes tabloları (M6-13; tasarım: BES-Studio.dc.html,
## kullanıcı kararı 2026-12-15: tasarım olduğu gibi korunur). Her tablo tek bir sayısal özelliğin
## (opaklık, x, y, açı, ölçek...) anahtar karelerini CSS'teki yüzdeleriyle yazar; `CssKeyframes`
## ile değerlendirilir. Anahtar kare: [yüzde, değer] ya da [yüzde, değer, easing]; easing, o
## kareden BAŞLAYAN aralığa uygulanır, yazılmayan aralıklar CSS'in `ease` varsayılanını kullanır.
## "0%,12%{...}" iki ayrı kare olarak yazılır. Bir özelliği belirtmeyen karelere o özelliğin
## tablosunda yer verilmez (CSS boşlukları böyle doldurur). Birimler CSS'tir: piksel, derece,
## ölçek (harf yükselmesi için yüksekliğin yüzdesi; 115 = %115).

## Bir tam döngüde toplam yüzde.
const PERCENT: float = 100.0

## Kullanılan zamanlama fonksiyonları (cubic-bezier).
const E_DOT_POP: Vector4 = Vector4(0.3, 1.8, 0.5, 1.0)
const E_DOT_OUT: Vector4 = Vector4(0.6, 0.0, 0.9, 0.4)
const E_RING: Vector4 = Vector4(0.1, 0.6, 0.3, 1.0)
const E_PIECE_IN: Vector4 = Vector4(0.7, 0.0, 0.25, 1.0)
const E_PIECE_SETTLE: Vector4 = Vector4(0.3, 1.5, 0.5, 1.0)
const E_CORE: Vector4 = Vector4(0.2, 1.5, 0.4, 1.0)
const E_LOGO_TURN: Vector4 = Vector4(0.65, 0.0, 0.35, 1.0)
const E_FADE_OUT: Vector4 = Vector4(0.6, 0.0, 0.9, 0.45)
const E_SPARK: Vector4 = Vector4(0.1, 0.7, 0.3, 1.0)
const E_BAR: Vector4 = Vector4(0.45, 0.0, 0.2, 1.0)
const E_STUDIO: Vector4 = Vector4(0.7, 0.0, 0.2, 1.0)

# --- @keyframes shake (.stage): sahnenin kayması (px) ---
const SHAKE_X: Array[Array] = [[0.0, 0.0], [24.0, 0.0], [25.0, 5.0], [26.0, -5.0], [27.0, 4.0],
		[28.0, -3.0], [29.5, 0.0], [100.0, 0.0]]
const SHAKE_Y: Array[Array] = [[0.0, 0.0], [24.0, 0.0], [25.0, -4.0], [26.0, 4.0], [27.0, 3.0],
		[28.0, -2.0], [29.5, 0.0], [100.0, 0.0]]

# --- @keyframes glow (.glow) ---
const GLOW_OPACITY: Array[Array] = [[0.0, 0.0], [21.0, 0.0], [30.0, 1.0], [42.0, 0.5],
		[62.0, 0.8], [82.0, 0.5], [92.0, 0.0], [100.0, 0.0]]
const GLOW_SCALE: Array[Array] = [[0.0, 0.4], [21.0, 0.4], [30.0, 1.3], [42.0, 1.0],
		[62.0, 1.08], [82.0, 1.0], [92.0, 2.2], [100.0, 2.2]]

# --- @keyframes dot (.dot) ---
const DOT_OPACITY: Array[Array] = [[0.0, 0.0], [3.0, 1.0, E_DOT_POP], [14.0, 1.0, E_DOT_OUT],
		[17.0, 0.0], [100.0, 0.0]]
const DOT_SCALE: Array[Array] = [[0.0, 0.0], [3.0, 0.0, E_DOT_POP], [7.0, 1.6], [10.0, 1.0],
		[14.0, 1.3, E_DOT_OUT], [17.0, 0.0], [100.0, 0.0]]

# --- @keyframes r0, r1, r2 (.r0 .r1 .r2): şok halkaları ---
const RING0_OPACITY: Array[Array] = [[0.0, 0.0], [8.0, 0.0], [9.0, 0.9, E_RING], [22.0, 0.0],
		[100.0, 0.0]]
const RING0_SCALE: Array[Array] = [[0.0, 0.1], [8.0, 0.1], [9.0, 0.15, E_RING], [22.0, 2.4],
		[100.0, 2.4]]
const RING1_OPACITY: Array[Array] = [[0.0, 0.0], [24.0, 0.0], [25.0, 1.0, E_RING], [41.0, 0.0],
		[100.0, 0.0]]
const RING1_SCALE: Array[Array] = [[0.0, 0.3], [24.0, 0.3], [25.0, 0.35, E_RING], [41.0, 3.2],
		[100.0, 3.2]]
const RING2_OPACITY: Array[Array] = [[0.0, 0.0], [29.0, 0.0], [30.0, 0.9, E_RING], [49.0, 0.0],
		[100.0, 0.0]]
const RING2_SCALE: Array[Array] = [[0.0, 0.25], [29.0, 0.25], [30.0, 0.3, E_RING], [49.0, 3.8],
		[100.0, 3.8]]

# --- @keyframes flash (.flash) ---
const FLASH_OPACITY: Array[Array] = [[0.0, 0.0], [27.0, 0.0], [29.0, 0.95], [37.0, 0.0],
		[100.0, 0.0]]
const FLASH_SCALE: Array[Array] = [[0.0, 0.2], [27.0, 0.2], [29.0, 1.0], [37.0, 3.6],
		[100.0, 3.6]]

# --- @keyframes pA (.pA): parça A, sağ üstten gelir ---
const PIECE_A_OPACITY: Array[Array] = [[0.0, 0.0, E_PIECE_IN], [12.0, 0.0, E_PIECE_IN],
		[16.0, 1.0], [31.0, 1.0], [100.0, 1.0]]
const PIECE_A_X: Array[Array] = [[0.0, 110.0, E_PIECE_IN], [12.0, 110.0, E_PIECE_IN],
		[24.0, 0.0, E_PIECE_SETTLE], [31.0, 0.0], [100.0, 0.0]]
const PIECE_A_Y: Array[Array] = [[0.0, -150.0, E_PIECE_IN], [12.0, -150.0, E_PIECE_IN],
		[24.0, 0.0, E_PIECE_SETTLE], [31.0, 0.0], [100.0, 0.0]]
# --- @keyframes pB (.pB): parça B, sol alttan gelir (pA'nın aynası) ---
const PIECE_B_X: Array[Array] = [[0.0, -110.0, E_PIECE_IN], [12.0, -110.0, E_PIECE_IN],
		[24.0, 0.0, E_PIECE_SETTLE], [31.0, 0.0], [100.0, 0.0]]
const PIECE_B_Y: Array[Array] = [[0.0, 150.0, E_PIECE_IN], [12.0, 150.0, E_PIECE_IN],
		[24.0, 0.0, E_PIECE_SETTLE], [31.0, 0.0], [100.0, 0.0]]
# pA ve pB'nin ortak izleri: dönüş (derece) ve ölçek.
const PIECE_ROTATION: Array[Array] = [[0.0, 130.0, E_PIECE_IN], [12.0, 130.0, E_PIECE_IN],
		[24.0, -9.0, E_PIECE_SETTLE], [31.0, 0.0], [100.0, 0.0]]
const PIECE_SCALE: Array[Array] = [[0.0, 0.4, E_PIECE_IN], [12.0, 0.4, E_PIECE_IN],
		[24.0, 1.07, E_PIECE_SETTLE], [31.0, 1.0], [100.0, 1.0]]

# --- @keyframes ol (.ol): kontur görünürlüğü; @keyframes dash: konturun çizilmesi ---
const OUTLINE_OPACITY: Array[Array] = [[0.0, 0.0], [11.0, 0.0], [13.0, 1.0], [24.0, 1.0],
		[30.0, 0.0], [100.0, 0.0]]
## stroke-dashoffset 1 → 0: çizilen kesir = 1 - ofset.
const OUTLINE_DASH_OFFSET: Array[Array] = [[0.0, 1.0], [12.0, 1.0], [23.0, 0.0], [100.0, 0.0]]
# --- @keyframes fl (.fl): parça dolgusu ---
const FILL_OPACITY: Array[Array] = [[0.0, 0.0], [19.0, 0.0], [25.0, 1.0], [100.0, 1.0]]

# --- @keyframes core (.core): sarı çekirdek ---
const CORE_OPACITY: Array[Array] = [[0.0, 0.0, E_CORE], [26.0, 0.0, E_CORE], [33.0, 1.0],
		[40.0, 1.0], [100.0, 1.0]]
const CORE_SCALE: Array[Array] = [[0.0, 0.0, E_CORE], [26.0, 0.0, E_CORE], [33.0, 1.32],
		[37.0, 0.92], [40.0, 1.0], [100.0, 1.0]]
const CORE_ROTATION: Array[Array] = [[0.0, -200.0, E_CORE], [26.0, -200.0, E_CORE],
		[33.0, 8.0], [37.0, -2.0], [40.0, 0.0], [100.0, 0.0]]

# --- @keyframes logo (.logo): tam tur, nefes alma, büyüyüp kaybolma ---
const LOGO_OPACITY: Array[Array] = [[0.0, 1.0, E_LOGO_TURN], [40.0, 1.0, E_LOGO_TURN],
		[84.0, 1.0, E_FADE_OUT], [93.0, 0.0], [100.0, 0.0]]
const LOGO_ROTATION: Array[Array] = [[0.0, 0.0, E_LOGO_TURN], [40.0, 0.0, E_LOGO_TURN],
		[50.0, 360.0], [62.0, 360.0], [74.0, 360.0], [84.0, 360.0, E_FADE_OUT], [93.0, 380.0],
		[100.0, 380.0]]
const LOGO_SCALE: Array[Array] = [[0.0, 1.0, E_LOGO_TURN], [40.0, 1.0, E_LOGO_TURN],
		[50.0, 1.0], [62.0, 1.04], [74.0, 1.0], [84.0, 1.0, E_FADE_OUT], [93.0, 7.0],
		[100.0, 7.0]]

# --- @keyframes spA, spB (.spA .spB): kıvılcımlar (opaklık, öteleme px, x ölçeği) ---
const SPARK_A_OPACITY: Array[Array] = [[0.0, 0.0], [25.0, 0.0], [26.0, 1.0, E_SPARK],
		[39.0, 0.0], [100.0, 0.0]]
const SPARK_A_X: Array[Array] = [[0.0, 40.0], [25.0, 40.0], [26.0, 48.0, E_SPARK],
		[39.0, 185.0], [100.0, 185.0]]
const SPARK_A_SCALE: Array[Array] = [[0.0, 0.2], [25.0, 0.2], [26.0, 1.0, E_SPARK],
		[39.0, 0.2], [100.0, 0.2]]
const SPARK_B_OPACITY: Array[Array] = [[0.0, 0.0], [29.0, 0.0], [30.0, 1.0, E_SPARK],
		[44.0, 0.0], [100.0, 0.0]]
const SPARK_B_X: Array[Array] = [[0.0, 36.0], [29.0, 36.0], [30.0, 44.0, E_SPARK],
		[44.0, 155.0], [100.0, 155.0]]
const SPARK_B_SCALE: Array[Array] = [[0.0, 0.2], [29.0, 0.2], [30.0, 1.0, E_SPARK],
		[44.0, 0.2], [100.0, 0.2]]

# --- @keyframes orbit (.orbit): yörünge noktaları ---
const ORBIT_OPACITY: Array[Array] = [[0.0, 0.0, CssKeyframes.LINEAR],
		[44.0, 0.0, CssKeyframes.LINEAR], [50.0, 1.0], [80.0, 1.0], [86.0, 0.0], [100.0, 0.0]]
const ORBIT_ROTATION: Array[Array] = [[0.0, 0.0, CssKeyframes.LINEAR],
		[44.0, 0.0, CssKeyframes.LINEAR], [50.0, 70.0], [80.0, 250.0], [86.0, 300.0],
		[100.0, 300.0]]
const ORBIT_SCALE: Array[Array] = [[0.0, 0.6, CssKeyframes.LINEAR],
		[44.0, 0.6, CssKeyframes.LINEAR], [50.0, 1.0], [80.0, 1.0], [86.0, 1.6], [100.0, 1.6]]

# --- @keyframes bar (.bar): yükleme çubuğu kabı; @keyframes barfill (.barfill): dolgu ---
const BAR_OPACITY: Array[Array] = [[0.0, 0.0], [43.0, 0.0], [49.0, 1.0], [81.0, 1.0],
		[87.0, 0.0], [100.0, 0.0]]
const BAR_FILL_SCALE: Array[Array] = [[0.0, 0.0, E_BAR], [47.0, 0.0, E_BAR], [82.0, 1.0],
		[100.0, 1.0]]

# --- @keyframes wm (.wm): yazı satırının çıkışı (blur yoktur: yalnızca soluklaşma) ---
const WORDMARK_OPACITY: Array[Array] = [[0.0, 1.0, E_FADE_OUT], [84.0, 1.0, E_FADE_OUT],
		[91.0, 0.0], [100.0, 0.0]]
const WORDMARK_Y: Array[Array] = [[0.0, 0.0, E_FADE_OUT], [84.0, 0.0, E_FADE_OUT],
		[91.0, -24.0], [100.0, -24.0]]
const WORDMARK_SCALE: Array[Array] = [[0.0, 1.0, E_FADE_OUT], [84.0, 1.0, E_FADE_OUT],
		[91.0, 1.12], [100.0, 1.12]]

# --- @keyframes c0, c1, c2 (.c0 .c1 .c2): harflerin yükselişi (translateY %, derece) ---
const LETTER_0_Y: Array[Array] = [[0.0, 115.0, E_PIECE_SETTLE], [49.0, 115.0, E_PIECE_SETTLE],
		[55.0, 0.0], [100.0, 0.0]]
const LETTER_0_ROTATION: Array[Array] = [[0.0, 10.0, E_PIECE_SETTLE],
		[49.0, 10.0, E_PIECE_SETTLE], [55.0, 0.0], [100.0, 0.0]]
const LETTER_1_Y: Array[Array] = [[0.0, 115.0, E_PIECE_SETTLE], [51.0, 115.0, E_PIECE_SETTLE],
		[57.0, 0.0], [100.0, 0.0]]
const LETTER_1_ROTATION: Array[Array] = [[0.0, 10.0, E_PIECE_SETTLE],
		[51.0, 10.0, E_PIECE_SETTLE], [57.0, 0.0], [100.0, 0.0]]
const LETTER_2_Y: Array[Array] = [[0.0, 115.0, E_PIECE_SETTLE], [53.0, 115.0, E_PIECE_SETTLE],
		[59.0, 0.0], [100.0, 0.0]]
const LETTER_2_ROTATION: Array[Array] = [[0.0, 10.0, E_PIECE_SETTLE],
		[53.0, 10.0, E_PIECE_SETTLE], [59.0, 0.0], [100.0, 0.0]]

# --- @keyframes sep (.sep): ayracın açılması (scaleY) ---
const SEPARATOR_SCALE_Y: Array[Array] = [[0.0, 0.0], [56.0, 0.0], [60.0, 1.0], [100.0, 1.0]]

# --- @keyframes studio (.studio): clip-path inset(0 R 0 0) sağ payı (1 = tamamen gizli),
# translateX (px) ve letter-spacing (px) ---
const STUDIO_CLIP_RIGHT: Array[Array] = [[0.0, 1.0, E_STUDIO], [58.0, 1.0, E_STUDIO],
		[68.0, 0.0], [100.0, 0.0]]
const STUDIO_X: Array[Array] = [[0.0, -18.0, E_STUDIO], [58.0, -18.0, E_STUDIO], [68.0, 0.0],
		[100.0, 0.0]]
const STUDIO_SPACING: Array[Array] = [[0.0, 10.0, E_STUDIO], [58.0, 10.0, E_STUDIO],
		[68.0, 2.0], [100.0, 2.0]]

var shake_x: CssKeyframes.Track = build(SHAKE_X)
var shake_y: CssKeyframes.Track = build(SHAKE_Y)
var glow_opacity: CssKeyframes.Track = build(GLOW_OPACITY)
var glow_scale: CssKeyframes.Track = build(GLOW_SCALE)
var dot_opacity: CssKeyframes.Track = build(DOT_OPACITY)
var dot_scale: CssKeyframes.Track = build(DOT_SCALE)
## Üç şok halkası (r0, r1, r2).
var ring_opacity: Array[CssKeyframes.Track] = [
	build(RING0_OPACITY), build(RING1_OPACITY), build(RING2_OPACITY)]
var ring_scale: Array[CssKeyframes.Track] = [
	build(RING0_SCALE), build(RING1_SCALE), build(RING2_SCALE)]
var flash_opacity: CssKeyframes.Track = build(FLASH_OPACITY)
var flash_scale: CssKeyframes.Track = build(FLASH_SCALE)
## İki mercan parça: [A, B].
var piece_opacity: CssKeyframes.Track = build(PIECE_A_OPACITY)
var piece_x: Array[CssKeyframes.Track] = [build(PIECE_A_X), build(PIECE_B_X)]
var piece_y: Array[CssKeyframes.Track] = [build(PIECE_A_Y), build(PIECE_B_Y)]
var piece_rotation: CssKeyframes.Track = build(PIECE_ROTATION)
var piece_scale: CssKeyframes.Track = build(PIECE_SCALE)
var outline_opacity: CssKeyframes.Track = build(OUTLINE_OPACITY)
var outline_dash_offset: CssKeyframes.Track = build(OUTLINE_DASH_OFFSET)
var fill_opacity: CssKeyframes.Track = build(FILL_OPACITY)
var core_opacity: CssKeyframes.Track = build(CORE_OPACITY)
var core_scale: CssKeyframes.Track = build(CORE_SCALE)
var core_rotation: CssKeyframes.Track = build(CORE_ROTATION)
var logo_opacity: CssKeyframes.Track = build(LOGO_OPACITY)
var logo_rotation: CssKeyframes.Track = build(LOGO_ROTATION)
var logo_scale: CssKeyframes.Track = build(LOGO_SCALE)
## Kıvılcımlar: [A tipi, B tipi].
var spark_opacity: Array[CssKeyframes.Track] = [build(SPARK_A_OPACITY), build(SPARK_B_OPACITY)]
var spark_x: Array[CssKeyframes.Track] = [build(SPARK_A_X), build(SPARK_B_X)]
var spark_scale: Array[CssKeyframes.Track] = [build(SPARK_A_SCALE), build(SPARK_B_SCALE)]
var orbit_opacity: CssKeyframes.Track = build(ORBIT_OPACITY)
var orbit_rotation: CssKeyframes.Track = build(ORBIT_ROTATION)
var orbit_scale: CssKeyframes.Track = build(ORBIT_SCALE)
var bar_opacity: CssKeyframes.Track = build(BAR_OPACITY)
var bar_fill_scale: CssKeyframes.Track = build(BAR_FILL_SCALE)
var wordmark_opacity: CssKeyframes.Track = build(WORDMARK_OPACITY)
var wordmark_y: CssKeyframes.Track = build(WORDMARK_Y)
var wordmark_scale: CssKeyframes.Track = build(WORDMARK_SCALE)
## BES harfleri B, E, S.
var letter_y: Array[CssKeyframes.Track] = [
	build(LETTER_0_Y), build(LETTER_1_Y), build(LETTER_2_Y)]
var letter_rotation: Array[CssKeyframes.Track] = [
	build(LETTER_0_ROTATION), build(LETTER_1_ROTATION), build(LETTER_2_ROTATION)]
var separator_scale_y: CssKeyframes.Track = build(SEPARATOR_SCALE_Y)
var studio_clip_right: CssKeyframes.Track = build(STUDIO_CLIP_RIGHT)
var studio_x: CssKeyframes.Track = build(STUDIO_X)
var studio_spacing: CssKeyframes.Track = build(STUDIO_SPACING)


## Yüzdelik anahtar karelerden `CssKeyframes.Track` kurar (yüzde → 0–1 kesir).
static func build(keys: Array[Array]) -> CssKeyframes.Track:
	var fractional: Array = []
	for key: Array in keys:
		var converted: Array = key.duplicate()
		converted[0] = float(key[0]) / PERCENT
		fractional.append(converted)
	return CssKeyframes.Track.new(fractional)
