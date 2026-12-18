extends Node
## Kök sahne (architecture.md §5.1). Sahnedeki işi yapar: turu World kabına kurar ve kaldırır.
## Kararı GameManager verir (tohum, durum, sonuç); Main uygular ve GameManager'a haber verir.
## Debug build'de debug katmanını Debug kabına yükler; yayın sürümünde yüklenmez (ADR-023).
## Efekt kalitesini ayardan neon bileşenlerine aktarır (Neon autoload kullanmaz, §9). Tur sürerken
## karelerin gerçek süresini AutoQuality'ye verir; cihaz 60 FPS'i uzun süre tutamazsa ve oyuncu
## kaliteyi seçmediyse Settings kaliteyi bir kademe düşürür (M6-11).
## Desen parçası havuzları (ChunkPools) turlar arasında burada korunur; her tura verilir (M3-10).
## Her tura Progression'ın kalıcı rekoru verilir; Run rekor çizgisini oraya koyar (M3-14, M4-02).
## Yükseltmelerin etkileri tur başında tek bir yük olarak Run'a ve GameManager'a verilir (M4-04).
## Tur, Progression'da seçilen kontrol noktasından başlar (M4-09).
## Durum makinesi (M5-01): açılışta GameManager.launch_state()'e göre menü ya da tur; menü
## durumunda tur kaldırılır, Events.play_requested ile seçili kontrol noktasından tur kurulur.
## Sonuç ekranı (M5-03) durum RESULTS iken açıktır; tur kendiliğinden yeniden başlamaz, Tekrar
## (Events.retry_requested) yeni turu kurar. Ölü tur ekranın arkasında donmuş kalır.
## Mağaza (M5-04) durum SHOP iken açıktır; menüdeki gibi tur kaldırılır.
## Duraklatma ekranı (M5-06) durum PAUSED iken açıktır; tur ekranın arkasında donmuş bekler.
## Stüdyo girişi (M6-13): işlemdeki ilk açılışta (arka plandan dönüşte değil; debug'da `--no-intro`
## ile atlanır) IntroLayer'a giriş ekranı kurulur; menü ya da ilk tur giriş bitince (`finished`)
## kurulur. Giriş sürerken GameManager BOOT durumunda kalır: tur ve menü açılmaz, o sırada gelen
## tur istekleri (debug `--start-sector=`) girişten sonraya ertelenir ya da yok sayılır.
## Reklam serisi ekranı (M7-05) menünün üstünde açılır (Events.ad_streak_screen_requested) ve
## kendi kendini yönetir; Main yalnızca onu güvenli alana sığdırır (UI'nin çocuğu).
## Günlük meydan okuma (M7-03, GDD §17): Events.daily_requested bugünün (UTC) haritasıyla tur kurar:
## tohum tarihten (DailyChallenge), yük yükseltmesiz (Progression.loadout(true)), iz kalır,
## S1'den başlar, rekor çizgisi günün en iyisinde. Tekrar günlük turdan sonra yine günlük tur
## kurar (sınırsız deneme); Başla ya da debug başlatma normal kipe döner.

const DEBUG_LAYER_PATH: String = "res://scenes/debug/debug_layer.tscn"
const RUN_SCENE: PackedScene = preload("res://scenes/levels/run.tscn")
const INTRO_SCENE: PackedScene = preload("res://scenes/ui/studio_intro.tscn")
const INTRO_TUNING: TuningConfig = preload("res://data/tuning/default_tuning.tres")

var _run: Run
## Yeni turların başladığı sektör: açılışta seçili kontrol noktası (Progression.start_sector);
## seçim değişince sonraki turdan geçerli. Debug 5 tuşu ve --start= Events.start_requested ile
## kilide bakmadan başka bir sektörden hemen başlatır. Ölüm ve Tekrar'dan sonra da aynı sektör.
var _start_sector: int
## Son kurulan tur günlük meydan okuma mı (Tekrar aynı kipi sürdürür).
var _daily: bool = false
var _auto_quality: AutoQuality = AutoQuality.new()
## Önceki karenin gerçek zamanı (µs; Engine.time_scale'den bağımsız).
var _last_frame_usec: int = 0
## Süren stüdyo girişi (yoksa null) ve girişte gelen başlat isteği (giriş bitince tur başlar).
var _intro: StudioIntro
var _start_after_intro: bool = false

@onready var _world: Node2D = %World
@onready var _chunk_pools: ChunkPools = %ChunkPools
@onready var _debug: CanvasLayer = %Debug
@onready var _hud: Hud = %Hud
@onready var _menu: MainMenu = %MainMenu
@onready var _results: ResultsScreen = %ResultsScreen
@onready var _shop: ShopScreen = %ShopScreen
@onready var _pause: PauseScreen = %PauseScreen
@onready var _ui: CanvasLayer = %UI
@onready var _intro_layer: CanvasLayer = %IntroLayer


func _ready() -> void:
	if OS.is_debug_build() and ResourceLoader.exists(DEBUG_LAYER_PATH):
		_debug.add_child((load(DEBUG_LAYER_PATH) as PackedScene).instantiate())
	_apply_quality()
	_apply_safe_area()
	get_viewport().size_changed.connect(_apply_safe_area)
	Events.settings_changed.connect(_apply_quality)
	Events.retry_requested.connect(_start_run)
	Events.start_requested.connect(_on_start_requested)
	Events.start_sector_selected.connect(_on_start_sector_selected)
	Events.play_requested.connect(_on_play_requested)
	Events.daily_requested.connect(_on_daily_requested)
	Events.app_state_changed.connect(_on_app_state_changed)
	_start_sector = Progression.start_sector
	if StudioIntro.should_show(get_tree().current_scene == self, OS.get_cmdline_user_args()):
		_show_intro()
	else:
		_launch()


## Açılış durumuna geçer: ana menü ya da (ilk açılış deneyimi bitmemişse) doğrudan ilk tur.
func _launch() -> void:
	if GameManager.launch_state() == GameTypes.AppState.MENU and not _start_after_intro:
		GameManager.change_state(GameTypes.AppState.MENU)
	else:
		_start_run()


## Stüdyo girişini kurar ve başlatır; bitince açılış akışı sürer.
func _show_intro() -> void:
	_intro = INTRO_SCENE.instantiate() as StudioIntro
	_intro_layer.add_child(_intro)
	_apply_safe_area()
	_intro.finished.connect(_on_intro_finished)
	# Giriş, açılacak ekranın zeminine solar (menü zemini; ilk turda oyunun temizleme rengi):
	# hand-over'da renk sıçraması olmaz.
	if GameManager.launch_state() == GameTypes.AppState.MENU:
		_intro.set_handover_color(_menu.background_color())
	_intro.start(INTRO_TUNING)
	Events.studio_intro_started.emit()


func _on_intro_finished() -> void:
	var skipped: bool = _intro.was_skipped()
	_intro_layer.remove_child(_intro)
	_intro.queue_free()
	_intro = null
	Events.studio_intro_finished.emit(skipped)
	_launch()


## Arayüz ekranlarını cihazın güvenli alanına (çentik, kamera deliği) alır; zeminleri tam ekran
## kalır (M6-01, SafeArea). Pencere boyutu değişince yeniden hesaplanır.
func _apply_safe_area() -> void:
	var insets: Vector4 = SafeArea.device_insets(get_viewport())
	var shift: Vector4 = SafeArea.content_insets(insets)
	for screen: Node in _ui.get_children():
		if screen is Control:
			SafeArea.fit(screen as Control, shift)
	# Giriş tam ekran kalır (zemin); yalnızca tasarım tahtası güvenli alana sığar.
	if _intro != null:
		_intro.set_insets(shift)
	if OS.is_debug_build():
		print("SAFE insets=%s shift=%s safe_area=%s window=%s canvas=%s" % [insets, shift,
				DisplayServer.get_display_safe_area(), DisplayServer.window_get_size(),
				get_viewport().get_visible_rect().size])


## Başla: normal kipte, seçili kontrol noktasından tur.
func _on_play_requested() -> void:
	_daily = false
	_start_run()


## Günlük: bugünün haritasıyla günlük tur.
func _on_daily_requested() -> void:
	_daily = true
	_start_run()


## Varsa eski turu kaldırır, yeni tohumla yeni bir tur kurar ve GameManager'a bildirir. Kip
## (normal / günlük) son istekten gelir.
## Turlar arasında düğüm oluşturmak serbesttir; tur sırasında yasaktır (.clauderules §6).
func _start_run() -> void:
	if _intro != null:
		return
	_remove_run()
	_run = RUN_SCENE.instantiate() as Run
	_run.chunk_pools = _chunk_pools
	var daily_key: String = _build_daily_run() if _daily else ""
	if not _daily:
		_build_normal_run()
	_world.add_child(_run)
	if _daily:
		GameManager.begin_run(_run.run_seed, DailyChallenge.START_SECTOR, _run.loadout, daily_key)
		return
	# Run, katalog dışı sektörü sınırlar; duyurulan sektör gerçek başlangıçtır.
	_start_sector = _run.start_sector
	GameManager.begin_run(_run.run_seed, _start_sector, _run.loadout)
	if _run.ftue:
		_hud.show_tap_hint()


## Normal tur: yeni tohum, seçili kontrol noktası, kalıcı rekor, yükseltmelerin yükü; ilk açılış
## turunda (M5-07) ilk parça tanıtım parçası ve ekranda "dokun" eli.
func _build_normal_run() -> void:
	_run.run_seed = GameManager.new_run_seed()
	_run.start_sector = _start_sector
	_run.record_height = Progression.best_height_m
	_run.loadout = Progression.loadout()
	_run.ftue = not Progression.ftue_done


## Günlük tur: bugünün tohumu, S1, günün en iyisi rekor çizgisinde, yükseltmesiz yük, tanıtım yok.
## Gün tur başında bir kez okunur (tohum, rekor ve kayıt günü aynı gün); kayıt günü döner.
func _build_daily_run() -> String:
	var today: int = DailyChallenge.today()
	_run.run_seed = DailyChallenge.seed_for(today)
	_run.start_sector = DailyChallenge.START_SECTOR
	var key: String = DailyChallenge.key_of(today)
	_run.record_height = Progression.daily.best_for(key)
	_run.loadout = Progression.loadout(true)
	_run.ftue = false
	return key


## Görsel kalite kararı: yalnızca tur sürerken sayılır (menü, duraklatma ve sonuç ekranı hariç).
func _process(_delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	_track_frame((now - _last_frame_usec) / 1_000_000.0)
	_last_frame_usec = now


## Karenin gerçek süresini (sn) otomatik kalite kuralına verir.
func _track_frame(frame_sec: float) -> void:
	if GameManager.state != GameTypes.AppState.RUNNING or not Settings.can_lower_quality():
		return
	if _auto_quality.add_frame(frame_sec):
		if OS.is_debug_build():
			print("QUALITY auto window_ms=%.1f" % _auto_quality.last_window_ms)
		Settings.lower_quality_automatically()


func _apply_quality() -> void:
	Neon.set_quality(Settings.effect_quality, get_tree())


func _on_start_requested(sector: int) -> void:
	_daily = false
	_start_sector = sector
	if _intro != null:
		_start_after_intro = true
	_start_run()


## Süren tur bozulmaz; seçim sonraki turdan geçerli.
func _on_start_sector_selected(sector: int) -> void:
	_start_sector = sector


## Menüde ve mağazada tur kalmaz: dünya boşalır, ekran açılır, HUD gizlenir (M5-02, M5-04).
## Sonuç durumunda sonuç ekranı açılır (M5-03); her ekran kendi durumu dışında kapalıdır.
func _on_app_state_changed(state: GameTypes.AppState) -> void:
	var in_menu: bool = state == GameTypes.AppState.MENU
	var in_shop: bool = state == GameTypes.AppState.SHOP
	_hud.visible = not (in_menu or in_shop)
	if in_menu or in_shop:
		_remove_run()
	_show(_results, state == GameTypes.AppState.RESULTS, _results.open)
	_show(_menu, in_menu, _menu.open)
	_show(_shop, in_shop, _shop.open)
	_show(_pause, state == GameTypes.AppState.PAUSED, _pause.open)


func _show(screen: Control, shown: bool, opener: Callable) -> void:
	if shown:
		opener.call()
	else:
		screen.visible = false


func _remove_run() -> void:
	if _run == null:
		return
	_world.remove_child(_run)
	_run.queue_free()
	_run = null
