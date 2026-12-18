class_name AdStreakScreen
extends Control
## Reklam serisi ekranı (M7-05, GDD §21, §20, architecture.md §5.3): oyuncu "ödül için reklam
## izle" der; her reklamdan sonra "bir tane daha?" sunulur ve her reklam bir öncekinin iki katı
## verir (beşinci adımdan sonra sabit). Sıradaki ödül, adım (n/5) ve bugün kalan hak görünür; izle
## düğmesi hazır reklam yokken ya da hak bittiğinde kapalıdır, durum yazısı nedenini söyler.
## Menünün üstünde açılır (Events.ad_streak_screen_requested); geri düğmesi ya da durum değişimi
## kapatır ve Events.ad_streak_screen_closed yayar (seri biter). Dünyaya erişmez: düğme niyet yayar,
## değerler AdService servisinden okunur ve Events ile yenilenir (.clauderules §3).

## Reklam sonrası durum yazısı: neden izlenemediği ya da ne beklendiği.
enum Status { READY, LOADING, PLAYING, DONE, NO_FILL, EARLY }

## Durum yazılarının çeviri anahtarları.
const STATUS_KEYS: Dictionary[Status, String] = {
	Status.READY: "AD_STREAK_STATUS_READY",
	Status.LOADING: "AD_STREAK_STATUS_LOADING",
	Status.PLAYING: "AD_STREAK_STATUS_PLAYING",
	Status.DONE: "AD_STREAK_STATUS_DONE",
	Status.NO_FILL: "AD_STREAK_STATUS_NO_FILL",
	Status.EARLY: "AD_STREAK_STATUS_EARLY",
}

## Son reklamın başarısızlık nedeni (yazıyı belirler); sonraki reklamda ya da hazır olunca silinir.
var _failure: Status = Status.READY
## Bu açılışta son verilen ödül (0 = henüz yok).
var _gained: int = 0

@onready var _back: NeonButton = %BackButton
@onready var _step: NeonLabel = %StepLabel
@onready var _next: NeonLabel = %NextLabel
@onready var _gain: NeonLabel = %GainedLabel
@onready var _left: NeonLabel = %LeftLabel
@onready var _status: NeonLabel = %StatusLabel
@onready var _watch: NeonButton = %WatchButton


func _ready() -> void:
	_back.pressed.connect(close)
	_watch.pressed.connect(_on_watch_pressed)
	Events.ad_streak_screen_requested.connect(open)
	Events.app_state_changed.connect(func(_state: GameTypes.AppState) -> void: close())
	Events.ad_streak_rewarded.connect(_on_rewarded)
	Events.ad_streak_changed.connect(func(_step_index: int, _reward: int, _left_today: int) -> void:
		refresh())
	Events.ad_availability_changed.connect(_on_availability_changed)
	Events.ad_started.connect(func(_purpose: GameTypes.AdPurpose) -> void: refresh())
	Events.ad_finished.connect(_on_ad_finished)


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		refresh()


## Ekranı açar: yeni bir seri (ödül yazısı boş).
func open() -> void:
	_gained = 0
	_failure = Status.READY
	visible = true
	refresh()


## Ekranı kapatır; açıksa seri biter (Events.ad_streak_screen_closed).
func close() -> void:
	if not visible:
		return
	visible = false
	Events.ad_streak_screen_closed.emit()


## Şu anki durum yazısının türü (testler).
func status() -> Status:
	return _status_now()


## Yazıları ve izle düğmesini AdService'teki değerlere göre yeniler.
func refresh() -> void:
	var tuning: TuningConfig = Earnings.tuning
	var left_today: int = AdService.streak_ads_left()
	_step.text = tr("AD_STREAK_STEP") % [AdService.streak_step(), tuning.ad_streak_cap_step]
	_next.text = tr("AD_STREAK_NEXT") % AdService.streak_next_reward()
	_gain.visible = _gained > 0
	_gain.text = tr("AD_STREAK_GAINED") % _gained if _gained > 0 else ""
	_left.text = tr("AD_STREAK_LEFT") % left_today
	var status_now: Status = _status_now()
	_status.text = tr(STATUS_KEYS[status_now])
	_watch.text = "AD_STREAK_MORE" if AdService.streak_position() > 1 else "AD_STREAK_WATCH"
	_watch.disabled = status_now == Status.PLAYING or status_now == Status.DONE \
			or not AdService.is_ready()


func _status_now() -> Status:
	if AdService.is_showing():
		return Status.PLAYING
	if AdService.streak_ads_left() <= 0:
		return Status.DONE
	if _failure != Status.READY:
		return _failure
	if not AdService.is_ready():
		return Status.LOADING
	return Status.READY


func _on_watch_pressed() -> void:
	_failure = Status.READY
	Events.ad_streak_watch_requested.emit()


func _on_rewarded(amount: int) -> void:
	_gained = amount
	_failure = Status.READY


func _on_availability_changed(available: bool) -> void:
	if available and _failure == Status.NO_FILL:
		_failure = Status.READY
	refresh()


func _on_ad_finished(purpose: GameTypes.AdPurpose, outcome: GameTypes.AdOutcome) -> void:
	if purpose == GameTypes.AdPurpose.STREAK and visible:
		match outcome:
			GameTypes.AdOutcome.CLOSED_EARLY:
				_failure = Status.EARLY
			GameTypes.AdOutcome.NO_FILL, GameTypes.AdOutcome.ERROR:
				_failure = Status.NO_FILL
	refresh()
