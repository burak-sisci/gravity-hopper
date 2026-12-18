class_name AdmobAdBackend
extends AdBackend
## Gerçek reklam arka ucu (M7-05, ADR-120, ADR-126): godot-admob eklentisinin `Admob` düğümünü
## sarar. Yalnızca Android'de ve eklentinin tekili (`AdmobPlugin`) varken kurulur; masaüstünde,
## testlerde ve webde FakeAdBackend kullanılır. Eklenti dosyalarına dokunulmaz.
##
## Birim kimliği AdConfig'ten gelir: depoda yalnızca Google'ın TEST kimliği vardır; gerçek kimlik
## M8'de yerel yapılandırmadan okunur. İstekler kişiselleştirilmemiştir (personalization_state
## DISABLED) ta ki oyuncu kabul edene dek (AdService.set_consent, M7-06).

## Eklentinin tekil adı (Admob.PLUGIN_SINGLETON_NAME).
const SINGLETON: String = "AdmobPlugin"

var _admob: Admob
var _initialized: bool = false
var _initializing: bool = false
var _loaded: bool = false
var _load_wanted: bool = false
var _personalized: bool = false


## Düğüm, AdService'in altına eklenmiş bir Admob'dur (ağaçtayken `_ready` eklentiyi bağlar).
func _init(admob: Admob) -> void:
	_admob = admob
	_admob.initialization_completed.connect(_on_initialization_completed)
	_admob.rewarded_ad_loaded.connect(_on_rewarded_ad_loaded)
	_admob.rewarded_ad_failed_to_load.connect(_on_rewarded_ad_failed_to_load)
	_admob.rewarded_ad_showed_full_screen_content.connect(_on_showed)
	_admob.rewarded_ad_failed_to_show_full_screen_content.connect(_on_failed_to_show)
	_admob.rewarded_ad_user_earned_reward.connect(_on_user_earned_reward)
	_admob.rewarded_ad_dismissed_full_screen_content.connect(_on_dismissed)


## Eklenti bu cihazda kullanılabilir mi: Android ve tekil kayıtlı.
static func is_available() -> bool:
	return OS.get_name() == "Android" and Engine.has_singleton(SINGLETON)


## Admob düğümünü kurar (henüz ağaçta değil): birim kimliği ve kişiselleştirilmemiş istek.
## Çağıran düğümü ağaca ekler, sonra arka ucu kurar.
static func make_node(rewarded_id: String, real: bool) -> Admob:
	var admob: Admob = Admob.new()
	admob.is_real = real
	admob.android_debug_rewarded_id = rewarded_id
	admob.android_real_rewarded_id = rewarded_id
	admob.personalization_state = AdmobConfig.PersonalizationState.DISABLED
	return admob


func request_load(personalized: bool) -> void:
	_personalized = personalized
	_load_wanted = true
	if _initialized:
		_load()
	elif not _initializing:
		_initializing = true
		_admob.initialize()


func is_loaded() -> bool:
	return _loaded


func show() -> bool:
	if not _loaded:
		return false
	_loaded = false
	_admob.show_rewarded_ad()
	return true


func _load() -> void:
	_load_wanted = false
	var state: AdmobConfig.PersonalizationState = AdmobConfig.PersonalizationState.ENABLED \
			if _personalized else AdmobConfig.PersonalizationState.DISABLED
	if _admob.personalization_state != state:
		_admob.personalization_state = state
		_admob.set_request_configuration()
	_admob.load_rewarded_ad()


func _on_initialization_completed(_status: InitializationStatus) -> void:
	_initialized = true
	_initializing = false
	if _load_wanted:
		_load()


func _on_rewarded_ad_loaded(_ad: AdInfo, _response: ResponseInfo) -> void:
	_loaded = true
	loaded.emit()


func _on_rewarded_ad_failed_to_load(_ad: AdInfo, _error: LoadAdError) -> void:
	_loaded = false
	load_failed.emit()


func _on_showed(_ad: AdInfo) -> void:
	shown.emit()


func _on_failed_to_show(_ad: AdInfo, _error: AdError) -> void:
	show_failed.emit()


func _on_user_earned_reward(_ad: AdInfo, _reward: RewardItem) -> void:
	reward_earned.emit()


func _on_dismissed(_ad: AdInfo) -> void:
	closed.emit()
