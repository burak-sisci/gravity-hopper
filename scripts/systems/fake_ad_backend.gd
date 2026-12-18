class_name FakeAdBackend
extends AdBackend
## Sahte reklam arka ucu (M7-05, ADR-126): masaüstü debug'ında oynanabilir kısa bir reklam,
## testlerde ve webde belirlenimli, yönetilebilir sonuçlar. Gerçek ağ ya da kayıt yoktur.
##
## Sonuçlar komutla seçilir: load_ok (yükleme başarılı / dolum yok) ve show_script (ödül, erken
## kapanış, gösterim hatası). delay_sec = 0 ve manual = false ise reklam show() içinde hemen
## oynanır; delay_sec > 0 ise o kadar sonra (SceneTree süreölçeri; debug'da reklamın
## "oynadığı" süre);
## manual = true ise testler `finish()` çağırana dek reklam ekranda kalır.

## show() sonucunun betiği.
enum ShowScript {
	REWARD, ## Ödül kazanılır, reklam kapanır
	CLOSE_EARLY, ## Ödül gelmeden kapanır
	SHOW_ERROR, ## Gösterilemez (show_failed)
}

## Debug masaüstünde benzetilen reklamın süresi (sn).
const SIMULATED_DELAY_SEC: float = 1.5

## Sonraki yüklemeler başarılı mı (false: dolum yok → load_failed).
var load_ok: bool = true
## Sonraki gösterimin betiği.
var show_script: ShowScript = ShowScript.REWARD
## Reklamın "oynadığı" süre; 0 = hemen. Süreölçer için tree gerekir.
var delay_sec: float = 0.0
## Bitişi testler `finish()` ile verir.
var manual: bool = false
## Yükleme ve gösterim sayaçları (testler).
var load_count: int = 0
var show_count: int = 0
## Son request_load'a verilen kişiselleştirme bayrağı (testler).
var last_personalized: bool = false

var _tree: SceneTree
var _loaded: bool = false
var _playing: bool = false


func _init(tree: SceneTree = null) -> void:
	_tree = tree


func request_load(personalized: bool) -> void:
	load_count += 1
	last_personalized = personalized
	_loaded = load_ok
	if load_ok:
		loaded.emit()
	else:
		load_failed.emit()


func is_loaded() -> bool:
	return _loaded


func show() -> bool:
	if not _loaded or _playing:
		return false
	_loaded = false
	show_count += 1
	if show_script == ShowScript.SHOW_ERROR:
		show_failed.emit()
		return true
	_playing = true
	shown.emit()
	if manual:
		return true
	if delay_sec > 0.0 and _tree != null:
		_tree.create_timer(delay_sec, true, false, true).timeout.connect(finish)
	else:
		finish()
	return true


## Süren reklamı betiğe göre bitirir (süreölçer ve testler çağırır).
func finish() -> void:
	if not _playing:
		return
	_playing = false
	if show_script == ShowScript.REWARD:
		reward_earned.emit()
	closed.emit()


## Reklam şu an ekranda mı (testler).
func is_playing() -> bool:
	return _playing
