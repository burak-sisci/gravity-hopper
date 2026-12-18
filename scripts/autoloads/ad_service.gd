extends Node
## Ödüllü reklam servisi (M7-05, GDD §21, ADR-126): reklam eklentisini tek kapıdan sarar.
## Oyun yalnızca bunu bilir; arka uç (AdBackend) gerçek (AdmobAdBackend, yalnızca Android'de
## eklenti varken) ya da sahte (FakeAdBackend: debug masaüstü, testler, web) olabilir. Yalnızca
## ödüllü reklam vardır (D-03: geçiş, afiş ve açılış reklamı yok); reklam her zaman oyuncunun
## isteğidir.
##
## Durum: bir reklam önceden yüklenir (READY), gösterilince kullanılır, ardından yenisi yüklenir.
## Hazırlık Events.ad_availability_changed ile duyurulur: arayüz düğmeleri buna göre açılır.
## Gösterim: show_rewarded(amaç) → Events.ad_started (AudioManager oyun sesini kısar) → ödül ya da
## erken kapanış ya da hata → Events.ad_finished(amaç, sonuç). Tam ekran reklamın yol açtığı
## uygulama duraklaması "arka plana geçti" sayılmaz (seri kuralı).
##
## Onay kapısı (M7-06): tüm istekler set_consent'ten geçer. M7-06'ya dek kapı açık ve istekler
## kişiselleştirilmemiştir; M7-06 onay çözülene dek BLOCKED yapar (istek yok, reklam hazır
## sayılmaz). Birim kimlikleri AdConfig'te (depoda yalnızca Google'ın test kimliği).
##
## Reklam serisi (GDD §21): seri adımı burada (AdStreak), günlük sayaç ve son turların kazancı
## Progression.ads'ta. Seri ekranı kapanınca, tur başlayınca ya da uygulama gerçekten arka plana
## geçince bozulur; dolum yokluğu bozmaz. Ödül cüzdana hemen yazılır (Progression).

## Açılışta seçilebilen arka uç türleri.
enum BackendKind { NONE, ADMOB, FAKE }

## Yükleme başarısız olursa ya da yanıt gelmezse yeniden deneme aralığı (sn).
const RETRY_SEC: float = 30.0
## Reklam bittikten sonra bu süre (ms) içinde gelen uygulama duraklaması reklamdan sayılır
## (bildirim kapanış geri çağrısından sonra gelebilir).
const PAUSE_GRACE_MSEC: int = 1500
## Debug komut satırı: `--ad=reward|early|nofill|error` masaüstü reklamının sonucunu seçer.
const ARG_PREFIX: String = "--ad="

var _backend: AdBackend
var _consent: GameTypes.AdConsent = GameTypes.AdConsent.NON_PERSONALIZED
var _streak: AdStreak = AdStreak.new()
var _loading: bool = false
var _showing: bool = false
var _earned: bool = false
var _purpose: GameTypes.AdPurpose = GameTypes.AdPurpose.STREAK
var _was_ready: bool = false
## Yeniden deneme süreölçerinin geçerli olduğu istek numarası (eski süreölçerler yok sayılır).
var _load_token: int = 0
var _pause_guard_until_msec: int = 0


func _ready() -> void:
	Events.run_started.connect(_on_run_started)
	Events.ad_streak_screen_closed.connect(_reset_streak)
	Events.ad_streak_watch_requested.connect(_on_streak_watch_requested)
	var backend: AdBackend = _default_backend()
	if backend != null:
		use_backend(backend)


func _notification(what: int) -> void:
	if what != NOTIFICATION_APPLICATION_PAUSED:
		return
	# Tam ekran reklam uygulamayı duraklatır; bu arka plana geçmek değildir.
	if _showing or Time.get_ticks_msec() < _pause_guard_until_msec:
		return
	_reset_streak()


## Arka ucu değiştirir (açılış, testler) ve ilk reklamı yüklemeye başlar. null: reklam yok.
func use_backend(backend: AdBackend) -> void:
	_detach_backend()
	_backend = backend
	_loading = false
	_showing = false
	_load_token += 1
	if _backend != null:
		_backend.loaded.connect(_on_loaded)
		_backend.load_failed.connect(_on_load_failed)
		_backend.reward_earned.connect(_on_reward_earned)
		_backend.closed.connect(_on_closed)
		_backend.show_failed.connect(_on_show_failed)
		_request_load()
	_announce_availability()
	_announce_streak()


## Bu cihazda reklam özelliği var mı (düğmeler görünür mü): arka uç kurulu. Yayın sürümünde
## Android dışında yoktur.
func is_supported() -> bool:
	return _backend != null


## Gösterilmeye hazır reklam var mı (düğmeler açık mı). Onay kapısı kapalıyken hep false.
func is_ready() -> bool:
	return _backend != null and not _showing and _consent != GameTypes.AdConsent.BLOCKED \
			and _backend.is_loaded()


## Bir reklam şu an ekranda mı.
func is_showing() -> bool:
	return _showing


## Onay kapısını ayarlar (M7-06). BLOCKED: istek yapılmaz, hazır reklam gösterilmez; kapı açılınca
## yükleme başlar. PERSONALIZED: sonraki istekler kişiselleştirilmiş.
func set_consent(state: GameTypes.AdConsent) -> void:
	if state == _consent:
		return
	_consent = state
	if _backend != null and not _showing and not _loading and not _backend.is_loaded():
		_request_load()
	_announce_availability()


func consent() -> GameTypes.AdConsent:
	return _consent


## Hazır ödüllü reklamı gösterir. Hazır değilse reklam gösterilmez, `ad_finished(amaç, NO_FILL)`
## yayılır, yeni yükleme denenir ve false döner. Gösterim başlarsa true: sonuç `ad_finished` ile.
func show_rewarded(purpose: GameTypes.AdPurpose) -> bool:
	if _showing:
		return false
	if not is_ready():
		Events.ad_finished.emit(purpose, GameTypes.AdOutcome.NO_FILL)
		if _backend != null and not _loading and _consent != GameTypes.AdConsent.BLOCKED:
			_request_load()
		return false
	_showing = true
	_earned = false
	_purpose = purpose
	_announce_availability()
	Events.ad_started.emit(purpose)
	if not _backend.show():
		_finish(GameTypes.AdOutcome.ERROR)
	return true


## Sıradaki seri reklamının ödülü (Glimmer).
func streak_next_reward() -> int:
	return _streak.next_reward(streak_base(), Earnings.tuning)


## Serinin taban ödülü T (son turların ortalamasından).
func streak_base() -> int:
	var tuning: TuningConfig = Earnings.tuning
	return AdStreak.base_reward(Progression.ads.recent_earned(tuning.ad_streak_history_runs),
			tuning)


## Bugün kalan seri reklamı hakkı.
func streak_ads_left() -> int:
	return maxi(Earnings.tuning.ad_streak_daily_limit - Progression.ads.streak_ads_today(), 0)


## Sıradaki seri reklamının ekranda gösterilen adımı (1..sınır).
func streak_step() -> int:
	return _streak.shown_step(Earnings.tuning)


## Seri sırası (testler): bozulunca 1.
func streak_position() -> int:
	return _streak.step


## Seriyi bozar (1. adıma döner) ve durumu duyurur.
func _reset_streak() -> void:
	if _streak.step != 1:
		_streak.reset()
		_announce_streak()


func _on_run_started(_run_seed: int, _start_sector: int) -> void:
	_reset_streak()


func _on_streak_watch_requested() -> void:
	if streak_ads_left() > 0:
		show_rewarded(GameTypes.AdPurpose.STREAK)


func _on_loaded() -> void:
	_loading = false
	_load_token += 1
	_announce_availability()


func _on_load_failed() -> void:
	_loading = false
	_schedule_retry()
	_announce_availability()


func _on_reward_earned() -> void:
	_earned = true


func _on_closed() -> void:
	if _showing:
		_finish(GameTypes.AdOutcome.REWARDED if _earned else GameTypes.AdOutcome.CLOSED_EARLY)


func _on_show_failed() -> void:
	if _showing:
		_finish(GameTypes.AdOutcome.ERROR)


## Gösterim bitti: durum sıfırlanır, seri ödülü yazılır, sonuç duyurulur, yeni reklam yüklenir.
func _finish(outcome: GameTypes.AdOutcome) -> void:
	var purpose: GameTypes.AdPurpose = _purpose
	_showing = false
	_pause_guard_until_msec = Time.get_ticks_msec() + PAUSE_GRACE_MSEC
	if purpose == GameTypes.AdPurpose.STREAK and outcome == GameTypes.AdOutcome.REWARDED:
		_pay_streak()
	Events.ad_finished.emit(purpose, outcome)
	_request_load()
	_announce_availability()
	_announce_streak()


## Seri reklamı izlendi: ödül cüzdana yazılır, sıradaki adıma geçilir.
func _pay_streak() -> void:
	if streak_ads_left() <= 0:
		return
	var amount: int = streak_next_reward()
	Progression.pay_streak_reward(amount)
	_streak.advance()
	Events.ad_streak_rewarded.emit(amount)


## Yeni reklam yükletir (kapı açıksa ve yükleme sürmüyorsa).
func _request_load() -> void:
	if _backend == null or _loading or _consent == GameTypes.AdConsent.BLOCKED:
		return
	_loading = true
	_load_token += 1
	_backend.request_load(_consent == GameTypes.AdConsent.PERSONALIZED)
	if _loading:
		_schedule_retry()


## RETRY_SEC sonra hâlâ hazır reklam yoksa yeniden dener (yük başarısız ya da yanıt yok).
func _schedule_retry() -> void:
	if not is_inside_tree():
		return
	var token: int = _load_token
	get_tree().create_timer(RETRY_SEC, true, false, true).timeout.connect(
			_on_retry_due.bind(token))


func _on_retry_due(token: int) -> void:
	if token != _load_token or _backend == null or _showing or _backend.is_loaded():
		return
	_loading = false
	_request_load()


## Hazırlık durumu değiştiyse duyurur (aynı değer yeniden duyurulmaz).
func _announce_availability() -> void:
	var ready_now: bool = is_ready()
	if ready_now == _was_ready:
		return
	_was_ready = ready_now
	Events.ad_availability_changed.emit(ready_now)


func _announce_streak() -> void:
	Events.ad_streak_changed.emit(streak_step(), streak_next_reward(), streak_ads_left())


func _detach_backend() -> void:
	if _backend == null:
		return
	_backend.loaded.disconnect(_on_loaded)
	_backend.load_failed.disconnect(_on_load_failed)
	_backend.reward_earned.disconnect(_on_reward_earned)
	_backend.closed.disconnect(_on_closed)
	_backend.show_failed.disconnect(_on_show_failed)


## Açılışta seçilen arka uç türü (saf karar): test koşucusunda hiç; Android'de eklenti varsa gerçek,
## yoksa hiç (cihazda sahte reklam gösterilmez); öteki platformlarda (masaüstü, web) debug
## sürümünde kısa bir benzetim, yayın sürümünde hiç (reklam düğmeleri gizli).
func backend_kind(test_run: bool, os_name: String, debug_build: bool,
		plugin_available: bool) -> BackendKind:
	if test_run:
		return BackendKind.NONE
	if os_name == "Android":
		return BackendKind.ADMOB if plugin_available else BackendKind.NONE
	return BackendKind.FAKE if debug_build else BackendKind.NONE


## Açılışta seçilen arka uç.
func _default_backend() -> AdBackend:
	match backend_kind(_is_test_run(), OS.get_name(), OS.is_debug_build(),
			AdmobAdBackend.is_available()):
		BackendKind.ADMOB:
			return _make_admob_backend()
		BackendKind.FAKE:
			var fake: FakeAdBackend = FakeAdBackend.new(get_tree())
			fake.delay_sec = FakeAdBackend.SIMULATED_DELAY_SEC
			_apply_debug_outcome(fake, OS.get_cmdline_user_args())
			return fake
	return null


## Gerçek arka ucu kurar; eklenti yoksa null (reklam yok, düğmeler gizli).
func _make_admob_backend() -> AdBackend:
	if not AdmobAdBackend.is_available():
		return null
	var admob: Admob = AdmobAdBackend.make_node(AdConfig.rewarded_unit_id(),
			AdConfig.uses_real_ids())
	add_child(admob)
	return AdmobAdBackend.new(admob)


## `--ad=reward|early|nofill|error`: debug masaüstü reklamının sonucu.
func _apply_debug_outcome(fake: FakeAdBackend, args: PackedStringArray) -> void:
	for arg: String in args:
		if not arg.begins_with(ARG_PREFIX):
			continue
		match arg.trim_prefix(ARG_PREFIX):
			"early":
				fake.show_script = FakeAdBackend.ShowScript.CLOSE_EARLY
			"error":
				fake.show_script = FakeAdBackend.ShowScript.SHOW_ERROR
			"nofill":
				fake.load_ok = false


func _is_test_run() -> bool:
	for arg: String in OS.get_cmdline_args():
		if arg.ends_with(SaveManager.TEST_RUNNER_SCRIPT):
			return true
	return false
