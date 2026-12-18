class_name StudioIntro
extends Control
## Stüdyo giriş ekranı (M6-13): BES Stüdyo logosu açılışı. Tasarım (BES-Studio.dc.html, 390 × 844
## CSS pikseli, tek döngü T = 6 sn) olduğu gibi `_draw()` ile çizilir; her özellik CssKeyframes
## ile değerlendirilir (tablolar: StudioIntroTimeline). Zaman `_process(delta)` ile ilerler
## (yalnızca görsel; oyun mantığı yoktur). Döngünün %93'ünde (logo büyüyüp kaybolunca) `finished`
## yayılır. Tek dokunuş geçer: her şey `studio_intro_skip_fade` sürede oyun zeminine solar, sonra
## `finished` yayılır.
##
## Yerleşim: 390 × 844'lük tasarım tahtası, güvenli içerik alanına orantılı sığdırılır (SafeArea;
## `set_insets`); zemin her zaman bütün ekranı kaplar. Zemin rengi motorun açılış ekranından
## (boot splash) başlar, tasarım zeminine geçer ve sonda, girişten sonra açılacak ekranın zeminine
## (`set_handover_color`; Main verir: menü zemini ya da oyunun temizleme rengi) iner; renk sıçraması
## olmaz (kare başına OKLab farkı ve hand-over rengi testle sınırlıdır). Tasarımda zemin tüm döngü
## boyunca düz tasarım zemini rengidir (StudioLogo.bg); baştaki ve sondaki geçişler bilerek
## eklenmiş sapmalardır (boot ekranından ve menüye süreklilik).
## "BES Studio" bir marka logosu yazısıdır, çevrilebilir arayüz metni değildir; doğrudan çizilir
## (tr() dışı). Sapmalar: blur yalnızca soluklaşmayla taklit edilir; logo grubunun opaklığı
## (84–93%) parçalara ayrı uygulanır (çakışan parçalar grup olarak birleşmez); parçalar saydamken
## kenar yumuşatma çizgisi çizilmez (hafif tırtıklı kenar, parlak halka yerine).

## Tamamen bitti (animasyon sonuna ya da dokunuşla geçilerek).
signal finished

## Başlatma argümanı (`-- --no-intro`): debug sürümünde girişi atlar (kare yakalama, ölçüm).
const NO_INTRO_ARG: String = "--no-intro"
const DEFAULT_TUNING: TuningConfig = preload("res://data/tuning/default_tuning.tres")
const LOGO: StudioLogo = preload("res://data/branding/studio_logo.tres")
const BES_FONT: Font = preload("res://assets/fonts/unbounded_bes_800.ttf")
const STUDIO_FONT: Font = preload("res://assets/fonts/unbounded_studio_300.ttf")
const BOOT_COLOR_SETTING: String = "application/boot_splash/bg_color"
const CLEAR_COLOR_SETTING: String = "rendering/environment/defaults/default_clear_color"

## Tasarım tahtası (CSS pikseli) ve uygulamaya geçiş anı (döngünün kesri; logo %93'te biter).
const ARTBOARD: Vector2 = Vector2(390.0, 844.0)
const HANDOVER_FRACTION: float = 0.93
## Bir karede en çok ilerleyen süre (sn): soğuk açılışın uzun ilk kareleri animasyonu atlatmaz.
const MAX_FRAME_STEP: float = 0.05
## Girişin ilk kareleri MAX_FRAME_STEP ile kısılır; sonrasında gerçek süre kullanılır ve yalnızca
## çok uzun bir takılma HITCH_CAP'e kısılır (takılma duvar süresine eklenir, animasyonu atlatmaz).
const COLD_START_FRAMES: int = 3
const HITCH_CAP: float = 0.1
## Zemin geçişleri (döngü kesri): açılış renginden tasarım zeminine %0–8; sondan önce %84–93
## arası oyun rengine (logo ve yazının kaybolduğu aralık).
const BG_IN_END: float = 0.08
const BG_OUT_START: float = 0.84

## Sahne (.stage): 300 × 300, tahtada (45, 250); merkezinde dönme ve ölçek.
const STAGE_POSITION: Vector2 = Vector2(45.0, 250.0)
const STAGE_SIZE: float = 300.0
const STAGE_CENTER: Vector2 = Vector2(150.0, 150.0)
## Parıltı (.glow): 420 × 420, sahnede (-60, -60); radial-gradient durakları (kesir, opaklık).
const GLOW_RECT: Rect2 = Rect2(-60.0, -60.0, 420.0, 420.0)
const GLOW_OFFSETS: Array[float] = [0.0, 0.38, 0.68]
const GLOW_ALPHAS: Array[float] = [0.30, 0.10, 0.0]
## Beyaz parlama (.flash): 60 × 60, sahnede (116, 128); durakları (kesir, opaklık).
const FLASH_RECT: Rect2 = Rect2(116.0, 128.0, 60.0, 60.0)
const FLASH_OFFSETS: Array[float] = [0.0, 0.4, 0.72]
const FLASH_ALPHAS: Array[float] = [1.0, 0.7, 0.0]
## CSS 'circle' varsayılan boyutu farthest-corner: yarıçap = kutu yarı köşegeni (kutuya oranı).
const FARTHEST_CORNER: float = 0.70710678
## Gradyan dokusunun kenarı (piksel) ve durak aralarında üretilen ara durak sayısı (CSS bu aralığı
## önceden çarpılmış alfada karıştırır; yoğun duraklarla aynısı elde edilir).
const GRADIENT_TEXTURE_PX: int = 256
const GRADIENT_SUBSTEPS: int = 12
## Nokta (.dot): 12 × 12, sahnede (141, 145).
const DOT_RECT: Rect2 = Rect2(141.0, 145.0, 12.0, 12.0)
## Şok halkaları (.r0 .r1 .r2): 120 × 120 kutu, sahnede (90, 90); kenarlık kalınlığı (border-box).
const RING_BOX: Rect2 = Rect2(90.0, 90.0, 120.0, 120.0)
const RING_WIDTHS: Array[float] = [2.0, 3.0, 1.5]
const RING_SEGMENTS: int = 96
## Yörünge (.orbit) noktaları: açı (derece), çap (px), iç kenarın merkeze uzaklığı.
const ORBIT_ANGLES: Array[float] = [0.0, 120.0, 240.0]
const ORBIT_SIZES: Array[float] = [7.0, 5.0, 4.0]
const ORBIT_INNER_RADIUS: float = 160.0
## Kıvılcımlar: 8 çift (A: 30 × 3 mercan, k·45°; B: 18 × 3 sarı, k·45° + 28,5°).
const SPARK_PAIRS: int = 8
const SPARK_STEP_DEGREES: float = 45.0
const SPARK_B_OFFSET_DEGREES: float = 28.5
const SPARK_A_LENGTH: float = 30.0
const SPARK_B_LENGTH: float = 18.0
const SPARK_THICKNESS: float = 3.0
## Parça dönme merkezleri (.pA .pB .core; kutuya oranı) ve SVG kontur kalınlığı (SVG birimi).
const PIECE_ORIGINS: Array[Vector2] = [
	Vector2(0.568, 0.396), Vector2(0.307, 0.707), Vector2(0.488, 0.527)]
const STROKE_WIDTH_SVG: float = 9.0
## Dolgunun kenarını yumuşatan ince çizginin kalınlığı (tuval pikseli).
const AA_EDGE_PX: float = 1.0
## Kenarı yumuşatılmış daire tuvalde tam yarıçaptan bu kadar (piksel) büyük görünür (ölçüldü:
## yarıçap 1–10 px için +0,3); yarıçaptan düşülür.
const AA_RADIUS_BIAS_PX: float = 0.3
## Mercan parça sayısı (A, B); çekirdek bunlardan sonra gelir.
const CORAL_PIECES: int = 2
const CORE_INDEX: int = 2
## Bu opaklık ve üstünde parça tam görünür sayılır (kenar çizgisi yalnızca o zaman çizilir).
const OPAQUE_ALPHA: float = 0.999
## Kapsül (yuvarlak uçlu çubuk) uç yarıçapı için parça sayısı.
const CAPSULE_SEGMENTS: int = 8
## Yükleme çubuğu (.bar): 100 × 3, sol 145, alttan 110; iz rengi sarının bu opaklığı.
const BAR_SIZE: Vector2 = Vector2(100.0, 3.0)
const BAR_LEFT: float = 145.0
const BAR_BOTTOM_MARGIN: float = 110.0
const BAR_TRACK_ALPHA: float = 0.16
## Yazı satırı (.wm): üstten 600, yükseklik 50; "BES" 40 px / 800 / aralık 2; ayraç 2 × 30;
## "Studio" 28 px / 300; boşluk 14. Marka logosu yazısı: tr() kapsamı dışındadır.
const BES_TEXT: String = "BES"
const STUDIO_TEXT: String = "Studio"
const WM_TOP: float = 600.0
const WM_HEIGHT: float = 50.0
const WM_GAP: float = 14.0
const BES_PX: float = 40.0
const BES_SPACING: float = 2.0
const STUDIO_PX: float = 28.0
const SEPARATOR_SIZE: Vector2 = Vector2(2.0, 30.0)
## Satırın dönme/ölçek merkezi (.wm kutusunun ortası: 390 × 50).
const WM_CENTER: Vector2 = Vector2(195.0, 625.0)
## Harf kutusuna göre yükseliş yüzdesinin böleni.
const PERCENT: float = 100.0

## Giriş bu işlemde bir kez gösterildi (açılış girişi arka plandan dönüşte yinelenmez).
static var _shown: bool = false

## Giriş ayarı (süre ve geçme soldurması); boşsa varsayılan ayar kullanılır.
@export var tuning: TuningConfig

var _time: float = 0.0
var _running: bool = false
var _finished: bool = false
var _skipped: bool = false
var _skipping: bool = false
var _skip_elapsed: float = 0.0
var _skip_from_time: float = 0.0
var _insets: Vector4 = Vector4.ZERO
var _scale: float = 1.0
var _origin: Vector2 = Vector2.ZERO
var _base: Transform2D = Transform2D.IDENTITY
var _boot_color: Color = ProjectSettings.get_setting(BOOT_COLOR_SETTING, Color.BLACK)
## Girişten sonra açılacak ekranın zemin rengi (varsayılan: oyunun temizleme rengi).
var _handover_color: Color = ProjectSettings.get_setting(CLEAR_COLOR_SETTING, Color.BLACK)
var _frames_since_start: int = 0
var _background: Color = Color.BLACK
var _content_alpha: float = 1.0
var _timeline: StudioIntroTimeline = StudioIntroTimeline.new()
## Üç parça için (A, B, çekirdek): kontur çizgisi (kapanış noktası dahil), dolgu çokgenleri.
var _outlines: Array[PackedVector2Array] = []
var _fills: Array[Array] = []
## Dolgu çokgenlerinin bir kez üçgenlenmiş indeksleri (her kare yeniden üçgenlenmesin).
var _fill_indices: Array[Array] = []
var _glow_texture: GradientTexture2D
var _flash_texture: GradientTexture2D
var _spark_polygons: Array[PackedVector2Array] = []
var _bar_polygon: PackedVector2Array = PackedVector2Array()
var _separator_polygon: PackedVector2Array = PackedVector2Array()
var _clips: Array[WordClip] = []
## Yazı ölçüleri (tuval pikseli; yerleşim değişince yenilenir).
var _bes_px: int = 0
var _studio_px: int = 0
var _bes_advance: PackedFloat32Array = PackedFloat32Array()
var _studio_offsets: PackedFloat32Array = PackedFloat32Array()
var _studio_natural_width: float = 0.0
var _bes_baseline: float = 0.0
var _studio_baseline: float = 0.0
## Karenin yazı yerleşimi (tuval pikseli, "q" uzayı = tahta × ölçek).
var _text_matrix: Transform2D = Transform2D.IDENTITY
var _letter_left: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0])
var _separator_left: float = 0.0
var _studio_left: float = 0.0
var _studio_width: float = 0.0
var _studio_spacing: float = 0.0
var _row_left: float = 0.0
var _row_width: float = 0.0
var _wordmark_alpha: float = 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_geometry()
	_glow_texture = _radial_texture(GLOW_OFFSETS, GLOW_ALPHAS, LOGO.coral, LOGO.coral)
	_flash_texture = _radial_texture(FLASH_OFFSETS, FLASH_ALPHAS, LOGO.flash_core, LOGO.yellow)
	for i: int in BES_TEXT.length() + 1:
		var clip: WordClip = WordClip.new()
		clip.painter = _paint_letter.bind(i) if i < BES_TEXT.length() else _paint_studio
		add_child(clip)
		_clips.append(clip)
	_relayout()
	_refresh()
	set_process(false)


func _process(delta: float) -> void:
	if not _running or _finished:
		return
	_frames_since_start += 1
	var cap: float = MAX_FRAME_STEP if _frames_since_start <= COLD_START_FRAMES else HITCH_CAP
	var step: float = minf(delta, cap)
	if _skipping:
		_skip_elapsed += step
		_after_skip_step()
	else:
		set_time(_time + step)


func _input(event: InputEvent) -> void:
	if _finished or not _is_skip_event(event):
		return
	# Önce işlenmiş say: skip() soldurma süresi 0 ise girişi hemen bitirir ve Main düğümü kaldırır.
	get_viewport().set_input_as_handled()
	skip()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		_relayout()
		_refresh()


## Girişin gösterilip gösterilmeyeceği: yalnızca Main kök sahne olduğunda (testlerde alt düğüm
## olarak kurulan Main'de değil), bu işlemde ilk kez ve debug sürümünde `--no-intro` yoksa.
## Gösterilecekse sayaç işaretlenir: arka plandan dönüş yeni Main kursa da giriş yinelenmez.
static func should_show(is_main_scene: bool, user_args: PackedStringArray) -> bool:
	if not is_main_scene or _shown:
		return false
	if OS.is_debug_build() and user_args.has(NO_INTRO_ARG):
		return false
	_shown = true
	return true


## Yalnızca testler: "bu işlemde gösterildi" işaretini sıfırlar.
static func reset_shown_for_tests() -> void:
	_shown = false


## Girişi başlatır (süre 0'dan). Ayar verilmezse `tuning` ya da varsayılan kullanılır.
func start(p_tuning: TuningConfig = null) -> void:
	if p_tuning != null:
		tuning = p_tuning
	_time = 0.0
	_running = true
	_finished = false
	_skipped = false
	_skipping = false
	_skip_elapsed = 0.0
	_frames_since_start = 0
	set_process(true)
	set_time(0.0)


## Girişin bitince bırakacağı zemin rengini kurar (sonra açılacak ekranın zemini); `start`tan önce.
func set_handover_color(color: Color) -> void:
	_handover_color = color
	_refresh()


## Giriş zamanını (sn) doğrudan kurar; deterministik testler için. Uygulamaya geçiş anına
## gelinmişse `finished` yayılır.
func set_time(t: float) -> void:
	_time = maxf(t, 0.0)
	if _running and not _skipping and not _finished and _time >= handover_time():
		_finish(false)
		return
	_refresh()


## Dokunuşla geçer: içerik ve zemin soldurulur, sonra `finished` yayılır. Tekrarı zararsızdır.
func skip() -> void:
	if _finished or _skipping:
		return
	_skipping = true
	_skip_elapsed = 0.0
	_skip_from_time = _time
	_after_skip_step()


func is_finished() -> bool:
	return _finished


## Dokunuşla mı bitti (günlük için).
func was_skipped() -> bool:
	return _skipped


## Girişin şu anki zamanı (sn).
func get_time() -> float:
	return _time


## Uygulamaya geçiş anı (sn): döngünün %93'ü.
func handover_time() -> float:
	return HANDOVER_FRACTION * _cycle()


## Cihazın güvenli alanından içeriğin kayacağı paylar (sol, üst, sağ, alt; SafeArea.content_insets
## ile aynı) verilir; tasarım tahtası bu alana sığdırılır, zemin yine tam ekran kalır.
func set_insets(content_insets: Vector4) -> void:
	_insets = content_insets
	_relayout()
	_refresh()


## Güvenli içerik dikdörtgeni (tuval pikseli).
func safe_rect() -> Rect2:
	return Rect2(_insets.x, _insets.y, maxf(size.x - _insets.x - _insets.z, 1.0),
			maxf(size.y - _insets.y - _insets.w, 1.0))


## Tasarım pikselinin tuval pikseli karşılığı (tahta ölçeği).
func content_scale() -> float:
	return _scale


## Tuvalde ortalanmış, ölçeklenmiş tasarım tahtası.
func artboard_rect() -> Rect2:
	return Rect2(_origin, ARTBOARD * _scale)


## `t` anındaki zemin rengi: açılış rengi → tasarım zemini → hand-over rengi (yumuşak geçişler).
func background_color_at(t: float) -> Color:
	var fraction: float = t / _cycle()
	var color: Color = _boot_color.lerp(LOGO.bg, smoothstep(0.0, BG_IN_END, fraction))
	return color.lerp(_handover_color, smoothstep(BG_OUT_START, HANDOVER_FRACTION, fraction))


## `from_time` anında başlayan geçmenin `elapsed` sn sonraki zemin rengi (doğrusal soldurma).
func skip_background_at(from_time: float, elapsed: float) -> Color:
	return background_color_at(from_time).lerp(_handover_color, _skip_progress(elapsed))


## `t` anında logonun üç parçasının dönüşmüş çokgenlerinin birleşik sınırı (tuval pikseli).
func logo_rect_at(t: float) -> Rect2:
	var fraction: float = _fraction(t)
	var bounds: Rect2 = Rect2()
	var first: bool = true
	var logo_matrix: Transform2D = _stage_matrix(fraction) * _logo_local(fraction)
	for i: int in _outlines.size():
		var matrix: Transform2D = logo_matrix * _piece_local(i, fraction)
		for point: Vector2 in _outlines[i]:
			var mapped: Vector2 = matrix * point
			if first:
				bounds = Rect2(mapped, Vector2.ZERO)
				first = false
			else:
				bounds = bounds.expand(mapped)
	return bounds


## `t` anında yazı satırının (BES + ayraç + Studio) kapladığı dikdörtgen (tuval pikseli).
func wordmark_rect_at(t: float) -> Rect2:
	var fraction: float = _fraction(t)
	_layout_wordmark(fraction)
	var row: Rect2 = Rect2(_row_left, WM_TOP * _scale, _row_width, WM_HEIGHT * _scale)
	var bounds: Rect2 = _text_matrix_at(fraction) * row
	# Bu bir sorgu: yerleşim alanlarını şu anki karenin değerlerine geri koyar.
	_layout_wordmark(_current_fraction())
	return bounds


## Tuvale sığan ve görünür (opaklık 1) mü bakmak için: `t` anında logonun opaklığı.
func logo_alpha_at(t: float) -> float:
	var fraction: float = _fraction(t)
	return _timeline.logo_opacity.sample(fraction)


func _cycle() -> float:
	var config: TuningConfig = tuning if tuning != null else DEFAULT_TUNING
	return maxf(config.studio_intro_cycle, 0.1)


func _skip_fade() -> float:
	var config: TuningConfig = tuning if tuning != null else DEFAULT_TUNING
	return config.studio_intro_skip_fade


func _fraction(t: float) -> float:
	return clampf(t / _cycle(), 0.0, 1.0)


## Çizilen karenin döngü kesri (dokunuşla geçerken donmuş kare).
func _current_fraction() -> float:
	return _fraction(_skip_from_time if _skipping else _time)


func _skip_progress(elapsed: float) -> float:
	var fade: float = _skip_fade()
	return 1.0 if fade <= 0.0 else clampf(elapsed / fade, 0.0, 1.0)


func _is_skip_event(event: InputEvent) -> bool:
	if event is InputEventScreenTouch:
		return (event as InputEventScreenTouch).pressed
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event as InputEventMouseButton
		# Yalnızca sol tuş (tekerlek ve sağ/orta tuş geçmez; Player.is_tap ile aynı).
		return button.pressed and button.button_index == MOUSE_BUTTON_LEFT
	return event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel")


func _after_skip_step() -> void:
	if _skip_progress(_skip_elapsed) >= 1.0:
		_finish(true)
	else:
		_refresh()


func _finish(was_skip: bool) -> void:
	_finished = true
	_skipped = was_skip
	_running = false
	set_process(false)
	_refresh()
	finished.emit()


## Zamana bağlı değerleri (zemin, içerik opaklığı, yazı yerleşimi) yeniler ve yeniden çizdirir.
func _refresh() -> void:
	if _finished:
		_background = _handover_color
		_content_alpha = 0.0
	elif _skipping:
		var progress: float = _skip_progress(_skip_elapsed)
		_background = skip_background_at(_skip_from_time, _skip_elapsed)
		_content_alpha = 1.0 - progress
	else:
		_background = background_color_at(_time)
		_content_alpha = 1.0
	var fraction: float = _current_fraction()
	_layout_wordmark(fraction)
	_text_matrix = _text_matrix_at(fraction)
	_wordmark_alpha = _timeline.wordmark_opacity.sample(fraction) * _content_alpha
	_place_clips(fraction)
	queue_redraw()


## Tasarım tahtasını güvenli alana sığdırır ve yazı ölçülerini yeni ölçeğe göre yeniler.
func _relayout() -> void:
	var safe: Rect2 = safe_rect()
	_scale = minf(safe.size.x / ARTBOARD.x, safe.size.y / ARTBOARD.y)
	_origin = safe.position + (safe.size - ARTBOARD * _scale) * 0.5
	_base = Transform2D(0.0, Vector2(_scale, _scale), 0.0, _origin)
	_measure_text()


## Yazı ölçüleri: yazı tipi tam sayı pikselde çizilir (ölçekli yazı bulanmasın); her harfin ve
## "Studio" çekirdeğinin (kerning dahil) genişliği ve taban çizgisi.
func _measure_text() -> void:
	_bes_px = maxi(roundi(BES_PX * _scale), 1)
	_studio_px = maxi(roundi(STUDIO_PX * _scale), 1)
	_bes_advance.resize(BES_TEXT.length())
	for i: int in BES_TEXT.length():
		_bes_advance[i] = BES_FONT.get_string_size(BES_TEXT[i],
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, _bes_px).x
	_studio_offsets.resize(STUDIO_TEXT.length())
	for i: int in STUDIO_TEXT.length():
		var width_with: float = STUDIO_FONT.get_string_size(STUDIO_TEXT.left(i + 1),
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, _studio_px).x
		var own: float = STUDIO_FONT.get_string_size(STUDIO_TEXT[i],
				HORIZONTAL_ALIGNMENT_LEFT, -1.0, _studio_px).x
		_studio_offsets[i] = width_with - own
	_studio_natural_width = STUDIO_FONT.get_string_size(STUDIO_TEXT,
			HORIZONTAL_ALIGNMENT_LEFT, -1.0, _studio_px).x
	_bes_baseline = _baseline(BES_FONT, _bes_px)
	_studio_baseline = _baseline(STUDIO_FONT, _studio_px)


## Satır yüksekliği 50 olan kutuda taban çizgisi (CSS: yarım satır boşluğu + yükseliş).
func _baseline(font: Font, px: int) -> float:
	var ascent: float = font.get_ascent(px)
	var content: float = ascent + font.get_descent(px)
	return WM_TOP * _scale + (WM_HEIGHT * _scale - content) * 0.5 + ascent


## Karedeki yazı satırı yerleşimi (tuval pikseli, q uzayı): ortalı satır, harf ve ayraç konumları.
func _layout_wordmark(fraction: float) -> void:
	_studio_spacing = _timeline.studio_spacing.sample(fraction) * _scale
	var letter_gap: float = BES_SPACING * _scale
	var gap: float = WM_GAP * _scale
	var bes_width: float = 0.0
	for advance: float in _bes_advance:
		bes_width += advance + letter_gap
	_studio_width = _studio_natural_width + STUDIO_TEXT.length() * _studio_spacing
	_row_width = bes_width + gap + SEPARATOR_SIZE.x * _scale + gap + _studio_width
	_row_left = (ARTBOARD.x * _scale - _row_width) * 0.5
	var x: float = _row_left
	for i: int in _bes_advance.size():
		_letter_left[i] = x
		x += _bes_advance[i] + letter_gap
	_separator_left = x + gap
	_studio_left = _separator_left + (SEPARATOR_SIZE.x * _scale + gap)


## q uzayından (tahta × ölçek) tuvale: yazı satırının çıkış dönüşümü (.wm).
func _text_matrix_at(fraction: float) -> Transform2D:
	var wm_scale: float = _timeline.wordmark_scale.sample(fraction)
	var shift: Vector2 = Vector2(0.0, _timeline.wordmark_y.sample(fraction))
	var center: Vector2 = WM_CENTER * _scale
	return Transform2D(0.0, Vector2.ONE, 0.0, _origin + (WM_CENTER + shift) * _scale) \
			* Transform2D(0.0, Vector2(wm_scale, wm_scale), 0.0, Vector2.ZERO) \
			* Transform2D(0.0, Vector2.ONE, 0.0, -center)


## Kırpma çocuklarını (üç harf kutusu ve Studio) bu karenin dikdörtgenlerine yerleştirir.
func _place_clips(fraction: float) -> void:
	if _clips.size() <= BES_TEXT.length():
		return
	var top: float = WM_TOP * _scale
	var height: float = WM_HEIGHT * _scale
	var letter_gap: float = BES_SPACING * _scale
	for i: int in BES_TEXT.length():
		var box: Rect2 = Rect2(_letter_left[i], top, _bes_advance[i] + letter_gap, height)
		_set_clip(_clips[i], _text_matrix * box)
	var shift: float = _timeline.studio_x.sample(fraction) * _scale
	var visible_width: float = _studio_width * (1.0 - _timeline.studio_clip_right.sample(fraction))
	var studio_box: Rect2 = Rect2(_studio_left + shift, top, visible_width, height)
	_set_clip(_clips[3], _text_matrix * studio_box)


func _set_clip(clip: WordClip, rect: Rect2) -> void:
	clip.visible = _wordmark_alpha > 0.0 and rect.size.x >= 1.0
	clip.position = rect.position
	clip.size = rect.size
	if clip.visible:
		clip.queue_redraw()


# --- Çizim -------------------------------------------------------------------------------------


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _background)
	if _content_alpha <= 0.0:
		return
	var fraction: float = _current_fraction()
	var stage: Transform2D = _stage_matrix(fraction)
	_draw_glow(fraction, stage)
	_draw_rings(fraction, stage)
	_draw_orbit(fraction, stage)
	_draw_sparks(fraction, stage)
	_draw_logo(fraction, stage)
	_draw_flash(fraction, stage)
	_draw_dot(fraction, stage)
	_draw_separator(fraction)
	_draw_bar(fraction)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_glow(fraction: float, stage: Transform2D) -> void:
	var alpha: float = _timeline.glow_opacity.sample(fraction)
	if alpha <= 0.0:
		return
	var scale_value: float = _timeline.glow_scale.sample(fraction)
	draw_set_transform_matrix(stage * _scale_about(STAGE_CENTER, scale_value))
	draw_texture_rect(_glow_texture, GLOW_RECT, false, _tint(Color.WHITE, alpha))


func _draw_rings(fraction: float, stage: Transform2D) -> void:
	var colors: Array[Color] = [LOGO.yellow, LOGO.coral, LOGO.yellow]
	var center: Vector2 = RING_BOX.get_center()
	for i: int in RING_WIDTHS.size():
		var alpha: float = _timeline.ring_opacity[i].sample(fraction)
		if alpha <= 0.0:
			continue
		var scale_value: float = _timeline.ring_scale[i].sample(fraction)
		# Tuval uzayında çizilir: kenar yumuşatma payı ölçekle büyümez (CSS kenarlığı keskin).
		var matrix: Transform2D = stage * _scale_about(center, scale_value)
		var factor: float = matrix.get_scale().x
		draw_set_transform_matrix(Transform2D.IDENTITY)
		# border-box: kenarlık kutunun içinde; çizgi, kenarlığın orta çizgisinden geçer.
		var radius: float = RING_BOX.size.x * 0.5 - RING_WIDTHS[i] * 0.5
		draw_arc(matrix * center, radius * factor, 0.0, TAU, RING_SEGMENTS,
				_tint(colors[i], alpha), RING_WIDTHS[i] * factor, true)


func _draw_orbit(fraction: float, stage: Transform2D) -> void:
	var alpha: float = _timeline.orbit_opacity.sample(fraction)
	if alpha <= 0.0:
		return
	var scale_value: float = _timeline.orbit_scale.sample(fraction)
	var rotation_value: float = _timeline.orbit_rotation.sample(fraction)
	var matrix: Transform2D = stage * _css_matrix(STAGE_CENTER, Vector2.ZERO, rotation_value,
			Vector2(scale_value, scale_value))
	var factor: float = matrix.get_scale().x
	# Tuval uzayında çizilir: kenar yumuşatma payı ölçekle büyümez, yarıçaptan düşülür.
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var colors: Array[Color] = [LOGO.yellow, LOGO.coral, LOGO.coral]
	for i: int in ORBIT_ANGLES.size():
		var radius: float = ORBIT_SIZES[i] * 0.5
		var direction: Vector2 = Vector2.RIGHT.rotated(deg_to_rad(ORBIT_ANGLES[i]))
		var center: Vector2 = matrix * (STAGE_CENTER + direction * (ORBIT_INNER_RADIUS + radius))
		draw_circle(center, maxf(radius * factor - AA_RADIUS_BIAS_PX, 0.0),
				_tint(colors[i], alpha), true, -1.0, true)


func _draw_sparks(fraction: float, stage: Transform2D) -> void:
	var colors: Array[Color] = [LOGO.coral, LOGO.yellow]
	var offsets: Array[float] = [0.0, SPARK_B_OFFSET_DEGREES]
	for k: int in SPARK_PAIRS:
		for kind: int in colors.size():
			var alpha: float = _timeline.spark_opacity[kind].sample(fraction)
			if alpha <= 0.0:
				continue
			var angle: float = k * SPARK_STEP_DEGREES + offsets[kind]
			var shift: float = _timeline.spark_x[kind].sample(fraction)
			var stretch: float = _timeline.spark_scale[kind].sample(fraction)
			draw_set_transform_matrix(stage
					* Transform2D(deg_to_rad(angle), Vector2.ONE, 0.0, STAGE_CENTER)
					* Transform2D(0.0, Vector2(stretch, 1.0), 0.0, Vector2(shift, 0.0)))
			draw_colored_polygon(_spark_polygons[kind], _tint(colors[kind], alpha))


func _draw_logo(fraction: float, stage: Transform2D) -> void:
	var group_alpha: float = _timeline.logo_opacity.sample(fraction)
	if group_alpha <= 0.0:
		return
	var logo_matrix: Transform2D = stage * _logo_local(fraction)
	for i: int in CORAL_PIECES:
		var matrix: Transform2D = logo_matrix * _piece_local(i, fraction)
		var piece_alpha: float = group_alpha * _timeline.piece_opacity.sample(fraction)
		_draw_outline(i, matrix, piece_alpha * _timeline.outline_opacity.sample(fraction),
				1.0 - _timeline.outline_dash_offset.sample(fraction))
		_draw_fill(i, matrix, piece_alpha * _timeline.fill_opacity.sample(fraction), LOGO.coral)
	var core_alpha: float = group_alpha * _timeline.core_opacity.sample(fraction)
	_draw_fill(CORE_INDEX, logo_matrix * _piece_local(CORE_INDEX, fraction), core_alpha,
			LOGO.yellow)


## Konturun başlangıçtan büyüyen çizilmiş kısmı (SVG stroke-dashoffset 1 → 0).
func _draw_outline(index: int, matrix: Transform2D, alpha: float, drawn: float) -> void:
	if alpha <= 0.0 or drawn <= 0.0:
		return
	draw_set_transform_matrix(matrix)
	var points: PackedVector2Array = _outlines[index]
	if drawn < 1.0:
		points = StudioLogo.trim_polyline(points, drawn)
	if points.size() >= 2:
		draw_polyline(points, _tint(LOGO.coral, alpha), STROKE_WIDTH_SVG * STAGE_SIZE
				/ LOGO.view_box.size.x, true)


## Kenar çizgisi yalnızca parça tam görünürken çizilir (saydamken dolgunun üstüne ikinci kez
## bindirilir).
static func draws_edge(alpha: float) -> bool:
	return alpha >= OPAQUE_ALPHA


## Kenar çizgisinin yerel kalınlığı: `total_scale` (tuval pikseli / yerel birim) ne olursa olsun
## tuvalde AA_EDGE_PX piksel kalır.
static func edge_width(total_scale: float) -> float:
	return AA_EDGE_PX / maxf(total_scale, 0.001)


## Dolgu çokgenleri ve kenarı yumuşatan ince çizgi (aynı renk). Çizgi yalnızca parça tam görünürken
## çizilir: saydamken dolguyla aynı opaklıkta ikinci kez bindirilir ve parlak bir halka verir.
## Kalınlığı bütün dönüşümün ölçeğine bölünür: logo ×7 büyürken de tuvalde 1 piksel kalır.
func _draw_fill(index: int, matrix: Transform2D, alpha: float, color: Color) -> void:
	if alpha <= 0.0:
		return
	draw_set_transform_matrix(matrix)
	var tinted: Color = _tint(color, alpha)
	var canvas: RID = get_canvas_item()
	var colors: PackedColorArray = PackedColorArray([tinted])
	var polygons: Array = _fills[index]
	var indices: Array = _fill_indices[index]
	for i: int in polygons.size():
		RenderingServer.canvas_item_add_triangle_array(canvas, indices[i] as PackedInt32Array,
				polygons[i] as PackedVector2Array, colors)
	if draws_edge(tinted.a):
		draw_polyline(_outlines[index], tinted, edge_width(matrix.get_scale().x), true)


func _draw_flash(fraction: float, stage: Transform2D) -> void:
	var alpha: float = _timeline.flash_opacity.sample(fraction)
	if alpha <= 0.0:
		return
	var scale_value: float = _timeline.flash_scale.sample(fraction)
	draw_set_transform_matrix(stage * _scale_about(FLASH_RECT.get_center(), scale_value))
	draw_texture_rect(_flash_texture, FLASH_RECT, false, _tint(Color.WHITE, alpha))


func _draw_dot(fraction: float, stage: Transform2D) -> void:
	var alpha: float = _timeline.dot_opacity.sample(fraction)
	var scale_value: float = _timeline.dot_scale.sample(fraction)
	if alpha <= 0.0 or scale_value <= 0.0:
		return
	var center: Vector2 = DOT_RECT.get_center()
	draw_set_transform_matrix(stage * _scale_about(center, scale_value))
	draw_circle(center, DOT_RECT.size.x * 0.5, _tint(LOGO.yellow, alpha), true, -1.0, true)


## Ayraç (.sep): 2 × 30 yuvarlak çubuk, kendi ortasında dikey açılır.
func _draw_separator(fraction: float) -> void:
	var alpha: float = _wordmark_alpha
	if alpha <= 0.0:
		return
	var scale_y: float = _timeline.separator_scale_y.sample(fraction)
	if scale_y <= 0.0:
		return
	var center: Vector2 = Vector2(_separator_left / _scale + SEPARATOR_SIZE.x * 0.5,
			WM_CENTER.y)
	draw_set_transform_matrix(_base * _wordmark_matrix(fraction)
			* Transform2D(0.0, Vector2(1.0, scale_y), 0.0, center))
	draw_colored_polygon(_separator_polygon, Color(LOGO.coral.r, LOGO.coral.g, LOGO.coral.b,
			alpha))


## Yükleme çubuğu (.bar): sarı iz, üstünde soldan dolan mercan dolgu.
func _draw_bar(fraction: float) -> void:
	var alpha: float = _timeline.bar_opacity.sample(fraction)
	if alpha <= 0.0:
		return
	var top_left: Vector2 = Vector2(BAR_LEFT, ARTBOARD.y - BAR_BOTTOM_MARGIN - BAR_SIZE.y)
	var track_matrix: Transform2D = _base * Transform2D(0.0, Vector2.ONE, 0.0,
			top_left + Vector2(0.0, BAR_SIZE.y * 0.5))
	draw_set_transform_matrix(track_matrix)
	var fill: float = _timeline.bar_fill_scale.sample(fraction)
	# CSS'te çubuğun opaklığı gruba uygulanır: iz, dolgunun altında görünmez. Solarken iz de
	# dolgunun altına bindirilmesin diye yalnızca dolmamış kısmına çizilir.
	var track_color: Color = _tint(LOGO.yellow, alpha * BAR_TRACK_ALPHA)
	if fill <= 0.0:
		draw_colored_polygon(_bar_polygon, track_color)
	else:
		var rest: Rect2 = Rect2(fill * BAR_SIZE.x, -BAR_SIZE.y, BAR_SIZE.x, BAR_SIZE.y * 2.0)
		for piece: PackedVector2Array in Geometry2D.intersect_polygons(_bar_polygon,
				_rect_polygon(rest)):
			if not Geometry2D.triangulate_polygon(piece).is_empty():
				draw_colored_polygon(piece, track_color)
	if fill > 0.0:
		draw_set_transform_matrix(track_matrix * Transform2D(0.0, Vector2(fill, 1.0), 0.0,
				Vector2.ZERO))
		draw_colored_polygon(_bar_polygon, _tint(LOGO.coral, alpha))


static func _rect_polygon(rect: Rect2) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end,
			Vector2(rect.position.x, rect.end.y)])


## Harfin kırpma kutusunda çizimi (BES harfi `index`): yükselirken kutu dışı kırpılır.
func _paint_letter(canvas: Control, index: int) -> void:
	var fraction: float = _current_fraction()
	var top: float = WM_TOP * _scale
	var box_width: float = _bes_advance[index] + BES_SPACING * _scale
	var center: Vector2 = Vector2(_letter_left[index] + box_width * 0.5,
			top + WM_HEIGHT * _scale * 0.5)
	var rise: float = _timeline.letter_y[index].sample(fraction) / PERCENT * WM_HEIGHT * _scale
	var spin: float = deg_to_rad(_timeline.letter_rotation[index].sample(fraction))
	var letter: Transform2D = Transform2D(0.0, Vector2.ONE, 0.0, center) \
			* Transform2D(spin, Vector2.ONE, 0.0, Vector2(0.0, rise)) \
			* Transform2D(0.0, Vector2.ONE, 0.0, -center)
	canvas.draw_set_transform_matrix(_local_matrix(canvas) * letter)
	canvas.draw_char(BES_FONT, Vector2(_letter_left[index], _bes_baseline), BES_TEXT[index],
			_bes_px, _tint_word(LOGO.cream))


## "Studio" yazısının kırpma kutusunda çizimi: soldan sağa açılır, harf aralığı daralır.
func _paint_studio(canvas: Control) -> void:
	var fraction: float = _current_fraction()
	var shift: float = _timeline.studio_x.sample(fraction) * _scale
	canvas.draw_set_transform_matrix(_local_matrix(canvas))
	var color: Color = _tint_word(LOGO.yellow)
	for i: int in STUDIO_TEXT.length():
		var x: float = _studio_left + shift + _studio_offsets[i] + i * _studio_spacing
		canvas.draw_char(STUDIO_FONT, Vector2(x, _studio_baseline), STUDIO_TEXT[i], _studio_px,
				color)


## Kırpma çocuğunun yerel uzayında q uzayı: çocuğun konumu çıkarılmış satır dönüşümü.
func _local_matrix(canvas: Control) -> Transform2D:
	return Transform2D(0.0, Vector2.ONE, 0.0, -canvas.position) * _text_matrix


# --- Dönüşümler ----------------------------------------------------------------------------------


## CSS dönüşümü: T(merkez) · öteleme · döndürme · ölçek · T(-merkez).
static func _css_matrix(origin: Vector2, translate: Vector2, degrees: float,
		scale_value: Vector2) -> Transform2D:
	return Transform2D(0.0, Vector2.ONE, 0.0, origin) \
			* Transform2D(deg_to_rad(degrees), scale_value, 0.0, translate) \
			* Transform2D(0.0, Vector2.ONE, 0.0, -origin)


static func _scale_about(origin: Vector2, scale_value: float) -> Transform2D:
	return _css_matrix(origin, Vector2.ZERO, 0.0, Vector2(scale_value, scale_value))


## Sahnenin tuvaldaki dönüşümü: tahta ölçeği, konum ve sarsıntı (@keyframes shake).
func _stage_matrix(fraction: float) -> Transform2D:
	var shake: Vector2 = Vector2(_timeline.shake_x.sample(fraction),
			_timeline.shake_y.sample(fraction))
	return _base * Transform2D(0.0, Vector2.ONE, 0.0, STAGE_POSITION + shake)


## Sahne içinde logo grubunun dönüşümü (.logo: sahne merkezinde döner ve ölçeklenir).
func _logo_local(fraction: float) -> Transform2D:
	var scale_value: float = _timeline.logo_scale.sample(fraction)
	return _css_matrix(STAGE_CENTER, Vector2.ZERO, _timeline.logo_rotation.sample(fraction),
			Vector2(scale_value, scale_value))


## Logo içinde parçanın dönüşümü: 0 = A, 1 = B, 2 = çekirdek.
func _piece_local(index: int, fraction: float) -> Transform2D:
	var origin: Vector2 = PIECE_ORIGINS[index] * STAGE_SIZE
	if index == 2:
		var core: float = _timeline.core_scale.sample(fraction)
		return _css_matrix(origin, Vector2.ZERO, _timeline.core_rotation.sample(fraction),
				Vector2(core, core))
	var scale_value: float = _timeline.piece_scale.sample(fraction)
	var shift: Vector2 = Vector2(_timeline.piece_x[index].sample(fraction),
			_timeline.piece_y[index].sample(fraction))
	return _css_matrix(origin, shift, _timeline.piece_rotation.sample(fraction),
			Vector2(scale_value, scale_value))


## Yazı satırının tahta uzayındaki çıkış dönüşümü (.wm).
func _wordmark_matrix(fraction: float) -> Transform2D:
	var scale_value: float = _timeline.wordmark_scale.sample(fraction)
	return _css_matrix(WM_CENTER, Vector2(0.0, _timeline.wordmark_y.sample(fraction)), 0.0,
			Vector2(scale_value, scale_value))


## Rengi içerik opaklığıyla (dokunuşla soldurma) ve verilen opaklıkla çarpar.
func _tint(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, clampf(alpha, 0.0, 1.0) * _content_alpha)


func _tint_word(color: Color) -> Color:
	return Color(color.r, color.g, color.b, clampf(_wordmark_alpha, 0.0, 1.0))


# --- Kurulum -------------------------------------------------------------------------------------


## Üç parçayı bir kez çokgene çevirir (kontur çizgisi ve üçgenlenebilir dolgu) ve küçük şekilleri
## (kıvılcım, ayraç, çubuk) kurar.
func _build_geometry() -> void:
	var box: Vector2 = Vector2(STAGE_SIZE, STAGE_SIZE)
	for curve: Curve2D in LOGO.parse_all():
		_outlines.append(LOGO.box_polyline(curve, box))
		var polygons: Array[PackedVector2Array] = []
		var indices: Array[PackedInt32Array] = []
		for polygon: PackedVector2Array in LOGO.box_fill_polygons(curve, box):
			var triangles: PackedInt32Array = Geometry2D.triangulate_polygon(polygon)
			if not triangles.is_empty():
				polygons.append(polygon)
				indices.append(triangles)
		_fills.append(polygons)
		_fill_indices.append(indices)
	_spark_polygons = [_capsule(SPARK_A_LENGTH, SPARK_THICKNESS),
			_capsule(SPARK_B_LENGTH, SPARK_THICKNESS)]
	_bar_polygon = _capsule(BAR_SIZE.x, BAR_SIZE.y)
	# Ayraç dikey: yatay kapsülün 90° döndürülmüş hâli, ortası (0, 0).
	var horizontal: PackedVector2Array = _capsule(SEPARATOR_SIZE.y, SEPARATOR_SIZE.x)
	_separator_polygon.resize(horizontal.size())
	for i: int in horizontal.size():
		var point: Vector2 = horizontal[i] - Vector2(SEPARATOR_SIZE.y * 0.5, 0.0)
		_separator_polygon[i] = Vector2(point.y, point.x)


## Soldan başlayan (0, 0) merkezli yuvarlak uçlu çubuk: uzunluk × kalınlık, yarıçap = kalınlık / 2.
static func _capsule(length: float, thickness: float) -> PackedVector2Array:
	var radius: float = thickness * 0.5
	var points: PackedVector2Array = PackedVector2Array()
	for i: int in CAPSULE_SEGMENTS + 1:
		var angle: float = -PI * 0.5 + PI * i / CAPSULE_SEGMENTS
		points.append(Vector2(length - radius + cos(angle) * radius, sin(angle) * radius))
	for i: int in CAPSULE_SEGMENTS + 1:
		var angle: float = PI * 0.5 + PI * i / CAPSULE_SEGMENTS
		points.append(Vector2(radius + cos(angle) * radius, sin(angle) * radius))
	return points


## CSS radial-gradient(circle, ...) dokusu (farthest-corner yarıçapı): ilk duraktaki renk `inner`,
## sonrakiler `outer`; durak aralarında ara duraklar önceden çarpılmış alfada karıştırılır.
func _radial_texture(offsets: Array[float], alphas: Array[float], inner: Color,
		outer: Color) -> GradientTexture2D:
	var stops: Array[Color] = []
	for i: int in offsets.size():
		var base: Color = inner if i == 0 else outer
		stops.append(Color(base.r, base.g, base.b, alphas[i]))
	var gradient: Gradient = Gradient.new()
	var positions: PackedFloat32Array = PackedFloat32Array()
	var colors: PackedColorArray = PackedColorArray()
	for i: int in offsets.size() - 1:
		for step: int in GRADIENT_SUBSTEPS:
			var t: float = float(step) / GRADIENT_SUBSTEPS
			positions.append(lerpf(offsets[i], offsets[i + 1], t))
			colors.append(_premultiplied_mix(stops[i], stops[i + 1], t))
	positions.append(offsets[offsets.size() - 1])
	colors.append(stops[stops.size() - 1])
	gradient.offsets = positions
	gradient.colors = colors
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.width = GRADIENT_TEXTURE_PX
	texture.height = GRADIENT_TEXTURE_PX
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5 + FARTHEST_CORNER, 0.5)
	return texture


## İki rengi önceden çarpılmış alfada karıştırır (CSS gradyan karışımı).
static func _premultiplied_mix(a: Color, b: Color, t: float) -> Color:
	var alpha: float = lerpf(a.a, b.a, t)
	if alpha <= 0.0:
		return Color(b.r, b.g, b.b, 0.0)
	var red: float = lerpf(a.r * a.a, b.r * b.a, t) / alpha
	var green: float = lerpf(a.g * a.a, b.g * b.a, t) / alpha
	var blue: float = lerpf(a.b * a.a, b.b * b.a, t) / alpha
	return Color(red, green, blue, alpha)


## Kırpmalı yazı çocuğu: kendi dikdörtgenine kırpar (clip_contents), çizimi `painter`a bırakır.
class WordClip:
	extends Control

	var painter: Callable = Callable()

	func _init() -> void:
		clip_contents = true
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if painter.is_valid():
			painter.call(self)
