extends Node
## Uygulama durum makinesi ve tur yaşam döngüsü (architecture.md §5.1, §7.3).
##
## Karar verir, sahneye dokunmaz: tohumu seçer, durumu tutar, turun başladığını ve bittiğini
## Events ile duyurur. Sahnedeki işi (eski turu kaldırıp yenisini kurmak) kök sahne Main yapar;
## autoload'lar sahne düğümlerine erişmez (.clauderules §3).
##
## İkinci Şans (M4-07, M5-03, GDD §7): yükte diriliş hakkı varsa ölüm turu bitirmez; hak harcanır,
## durum RESULTS olur ve Events.revive_offered duyurulur (sonuç ekranı teklifi gösterir).
## revive_requested → oyuncu kaldığı yerde canlanır (Events.player_revived, durum RUNNING);
## revive_declined → tur biter. Teklif açıkken yeni tur ya da menü istenirse tur önce biter
## (kazanç kaybolmaz). Hak yoksa ölüm turu hemen bitirir.
##
## Duraklatma (M5-06): pause_requested (HUD) ya da uygulamanın arka plana geçmesi süren turu
## PAUSED'a alır; PAUSED'a girince oyun ağacı duraklar (fizik, Run, müzik), çıkınca sürer
## (Events.pause_changed). resume_requested → RUNNING. Duraklatmadan menüye dönmek turu ölüm gibi
## bitirir (neden QUIT): toplanan Glimmer ve rekor kaydedilir, sonuç ekranı açılmaz.
##
## Reklamlar (M7-05, GDD §7, §21): İkinci Şans hakkı yokken (ya da harcandıktan sonra) tur başına
## bir kez reklamla diriliş teklif edilir, yalnızca hazır bir ödüllü reklam varken
## (Events.ad_revive_offered). ad_revive_requested reklamı ister; ödül diriltir (REWARDED), erken
## kapanış, dolum yokluğu ya da hata turu normal bitirir. Tur sonu kazancı reklamla ikiye katlanır
## (ad_double_requested; tur başına bir kez, ödülde Progression.apply_ad_double).
##
## Günlük meydan okuma (M7-03, GDD §17): begin_run'a verilen daily_date turun günlük olduğunu ve
## BAŞLADIĞI UTC günü bildirir; tur gece yarısını aşsa da sonuç o günün kaydına gider. Tohumu ve
## yüksiz yükü (DailyChallenge, Progression.daily_loadout) Main verir; burada yalnızca tutulur ve
## Events.daily_run_started ile duyurulur.

## Durum makinesi (M5-01, architecture.md §5.1): her durumdan gidilebilecek durumlar. Burada
## olmayan geçiş reddedilir (debug günlüğüne "STATE rejected" yazılır). Yeni tur her durumdan
## başlayabilir (debug 5 tuşu ve --start= süren turu da yeniler).
const TRANSITIONS: Dictionary[GameTypes.AppState, Array] = {
	GameTypes.AppState.BOOT: [GameTypes.AppState.MENU, GameTypes.AppState.RUNNING],
	GameTypes.AppState.MENU: [GameTypes.AppState.RUNNING, GameTypes.AppState.SHOP],
	GameTypes.AppState.RUNNING: [
		GameTypes.AppState.RUNNING, GameTypes.AppState.PAUSED, GameTypes.AppState.RESULTS,
	],
	GameTypes.AppState.PAUSED: [GameTypes.AppState.RUNNING, GameTypes.AppState.MENU],
	GameTypes.AppState.RESULTS: [
		GameTypes.AppState.RUNNING, GameTypes.AppState.MENU, GameTypes.AppState.SHOP,
	],
	GameTypes.AppState.SHOP: [GameTypes.AppState.MENU, GameTypes.AppState.RUNNING],
}

## Uygulamanın şu anki durumu.
var state: GameTypes.AppState = GameTypes.AppState.BOOT

var _run_seed: int = 0
var _start_sector: int = 1
var _height_m: int = 0
var _sector_reached: int = 1
var _glimmers: int = 0
var _near_misses: int = 0
## Süren turun günlük tarihi ("2026-12-15"); normal turda boş (M7-03).
var _daily_date: String = ""
## Turun Glimmer Çarpanı (yükten, M4-04).
var _glimmer_boost: float = 0.0
## Turda kalan diriliş hakkı ve bekleyen diriliş (M4-07).
var _revives_left: int = 0
var _revive_pending: bool = false
## Teklif açıkken turu bitirecek ölüm nedeni.
var _death_cause: GameTypes.DeathCause = GameTypes.DeathCause.HAZARD
## Açık diriliş teklifi reklamla mı (İkinci Şans'ın ücretsiz teklifi değil).
var _ad_offer: bool = false
## Bu turda reklamla diriliş kullanıldı (tur başına bir).
var _ad_revive_used: bool = false
## Son biten turun sonucu: tur sonu reklamı ×2 buna uygulanır (yeni tur başlayınca silinir).
var _last_result: RunResult = null


func _ready() -> void:
	Events.player_died.connect(_on_player_died)
	Events.height_changed.connect(_on_height_changed)
	Events.sector_entered.connect(_on_sector_entered)
	Events.glimmer_collected.connect(_on_glimmer_collected)
	Events.near_miss.connect(_on_near_miss)
	Events.menu_requested.connect(_on_menu_requested)
	Events.pause_requested.connect(pause)
	Events.resume_requested.connect(resume)
	Events.shop_requested.connect(_on_shop_requested)
	Events.revive_requested.connect(_on_revive_requested)
	Events.revive_declined.connect(_on_revive_declined)
	Events.ad_revive_requested.connect(_on_ad_revive_requested)
	Events.ad_double_requested.connect(_on_ad_double_requested)
	Events.ad_finished.connect(_on_ad_finished)


## Uygulama arka plana geçince ya da odağı kaybedince süren tur duraklar (M5-06).
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pause()


## İzinliyse durumu değiştirir ve Events.app_state_changed duyurur; değilse durum aynı kalır.
func change_state(new_state: GameTypes.AppState) -> bool:
	if not can_change_to(new_state):
		if OS.is_debug_build():
			print("STATE rejected %s -> %s" % [
				GameTypes.AppState.keys()[state], GameTypes.AppState.keys()[new_state],
			])
		return false
	state = new_state
	_set_paused(new_state == GameTypes.AppState.PAUSED)
	Events.app_state_changed.emit(new_state)
	return true


## Şu anki durumdan new_state'e geçmek izinli mi.
func can_change_to(new_state: GameTypes.AppState) -> bool:
	return TRANSITIONS[state].has(new_state)


## Açılışta gidilecek durum. Main açılışta buna göre menüyü açar ya da turu başlatır.
## Açılış ana menüden (M5-02); ilk açılış deneyimi bitmemişse (M5-07, GDD §18) doğrudan tura.
func launch_state() -> GameTypes.AppState:
	return GameTypes.AppState.MENU if Progression.ftue_done else GameTypes.AppState.RUNNING


## Durumu duyurmadan açılışa döndürür. Yalnızca testler içindir (her test temiz başlasın).
func reset() -> void:
	state = GameTypes.AppState.BOOT
	_set_paused(false)
	_revive_pending = false
	_ad_offer = false
	_ad_revive_used = false
	_last_result = null
	_daily_date = ""


## Yeni normal turun tohumu. Günlük meydan okumanın tohumu tarihten gelir (DailyChallenge.seed_for).
func new_run_seed() -> int:
	return RunRng.make_seed()


## Main, yeni turu dünyaya ekledikten sonra çağırır; tur başlamış sayılır ve duyurulur.
## Kalıcı değerler (cüzdan, rekor) de yeniden duyurulur: arayüz ilk değerlerini böyle alır.
## Yük (M4-04) turun yükseltmeleridir; Glimmer Çarpanı tur sonu kazancına uygulanır.
## daily_date doluysa tur günlük meydan okumadır (M7-03): sonuç o günün kaydına gider.
func begin_run(run_seed: int, start_sector: int, loadout: RunLoadout = null,
		daily_date: String = "") -> void:
	_close_offer()
	_run_seed = run_seed
	_glimmer_boost = loadout.glimmer_boost if loadout != null else 0.0
	_revives_left = loadout.revives if loadout != null else 0
	_ad_revive_used = false
	_last_result = null
	_start_sector = start_sector
	_height_m = 0
	_sector_reached = start_sector
	_glimmers = 0
	_near_misses = 0
	_daily_date = daily_date
	change_state(GameTypes.AppState.RUNNING)
	Progression.announce()
	Events.run_started.emit(run_seed, start_sector)
	if is_daily_run():
		Events.daily_run_started.emit(daily_date, Progression.daily.best_for(daily_date),
				Progression.daily.streak())


## Teklif edilen dirilişi yapar (sonuç ekranındaki Dirilt): durum RUNNING olur,
## Events.player_revived duyurulur, tur sürer. Teklif yoksa bir şey olmaz. Reklamlı teklifte
## yalnızca reklam ödülü diriltir (Dirilt niyeti sayılmaz).
func revive() -> void:
	if _ad_offer:
		return
	_revive_now()


## Reklamlı diriliş teklifi açık mı (testler ve sonuç ekranı).
func is_ad_revive_offered() -> bool:
	return _revive_pending and _ad_offer


## Tur sonu reklamı ×2 uygulanabilir mi: biten tur var, kazancı var ve henüz katlanmadı.
func can_double_earnings() -> bool:
	return _last_result != null and _last_result.earned > 0 and not _last_result.ad_doubled


func _revive_now() -> void:
	if not _revive_pending or state != GameTypes.AppState.RESULTS:
		return
	_revive_pending = false
	_ad_offer = false
	change_state(GameTypes.AppState.RUNNING)
	Events.player_revived.emit()


## Süren turu duraklatır (HUD düğmesi, arka plana geçiş). Tur sürmüyorsa bir şey olmaz.
func pause() -> void:
	if state == GameTypes.AppState.RUNNING:
		change_state(GameTypes.AppState.PAUSED)


## Duraklatılan turu sürdürür (Devam sayımı bitince).
func resume() -> void:
	if state == GameTypes.AppState.PAUSED:
		change_state(GameTypes.AppState.RUNNING)


## Süren tur günlük meydan okuma mı (Progression: günlük tur sektör ilerlemesini değiştirmez).
func is_daily_run() -> bool:
	return not _daily_date.is_empty()


## Diriliş teklifi açık mı (testler ve sonuç ekranı).
func is_revive_offered() -> bool:
	return _revive_pending


## Turda kalan diriliş hakkı (testler).
func revives_left() -> int:
	return _revives_left


func _on_height_changed(meters: int) -> void:
	_height_m = meters


func _on_glimmer_collected(value: int) -> void:
	if state == GameTypes.AppState.RUNNING:
		_glimmers += value


func _on_near_miss(_combo: int, _multiplier: int) -> void:
	if state == GameTypes.AppState.RUNNING:
		_near_misses += 1


func _on_sector_entered(index: int) -> void:
	_sector_reached = maxi(_sector_reached, index)


func _on_player_died(cause: GameTypes.DeathCause) -> void:
	if state != GameTypes.AppState.RUNNING or _revive_pending:
		return
	_death_cause = cause
	change_state(GameTypes.AppState.RESULTS)
	if _revives_left > 0:
		_revives_left -= 1
		_revive_pending = true
		Events.revive_offered.emit(_height_m)
		return
	if not _ad_revive_used and AdService.is_ready():
		_revive_pending = true
		_ad_offer = true
		Events.ad_revive_offered.emit(_height_m)
		return
	_end_run()


## Turu bitirir: sonuç kurulur, kazanç ve rekor kaydedilir, Events.run_ended duyurulur.
func _end_run() -> void:
	var result: RunResult = RunResult.new()
	result.height_m = _height_m
	result.cause = _death_cause
	result.run_seed = _run_seed
	result.start_sector = _start_sector
	result.sector_reached = _sector_reached
	result.glimmers = _glimmers
	result.near_misses = _near_misses
	result.glimmer_boost = _glimmer_boost
	result.daily_date = _daily_date
	_daily_date = ""
	# Kazanç ve rekor sonuca yazılır, kayıt run_ended'den önce diske iner (§7.3).
	Progression.finish_run(result)
	_last_result = result
	Events.run_ended.emit(result)


## Menü isteği: turdan çıkılır (sonuç ekranından ya da duraklatmadan). İzinsizse bir şey olmaz.
## Diriliş teklifi açıksa tur önce biter; duraklatılan tur QUIT nedeniyle biter.
func _on_menu_requested() -> void:
	if can_change_to(GameTypes.AppState.MENU):
		_close_offer()
		if state == GameTypes.AppState.PAUSED:
			_death_cause = GameTypes.DeathCause.QUIT
			_end_run()
		change_state(GameTypes.AppState.MENU)


## Mağaza isteği (ana menü ve sonuç ekranı, M5-04); sekmeyi ekran kendisi seçer.
func _on_shop_requested(_tab: GameTypes.ShopTab) -> void:
	if can_change_to(GameTypes.AppState.SHOP):
		_close_offer()
		change_state(GameTypes.AppState.SHOP)


func _on_revive_requested() -> void:
	revive()


func _on_revive_declined() -> void:
	if state == GameTypes.AppState.RESULTS and not AdService.is_showing():
		_close_offer()


## Reklamla diriliş istendi: teklif açıksa hazır reklam gösterilir. Sonuç ad_finished'ta.
func _on_ad_revive_requested() -> void:
	if is_ad_revive_offered() and not AdService.is_showing():
		AdService.show_rewarded(GameTypes.AdPurpose.REVIVE)


## Tur sonu ×2 istendi: uygulanabilirse hazır reklam gösterilir. Ödül ad_finished'ta.
func _on_ad_double_requested() -> void:
	if state == GameTypes.AppState.RESULTS and can_double_earnings() \
			and not AdService.is_showing():
		AdService.show_rewarded(GameTypes.AdPurpose.DOUBLE)


## Reklam bitti: reklamla diriliş ödülde diriltir, başka her sonuçta tur normal biter; tur sonu
## ×2 ödülde uygulanır (Progression kaydeder).
func _on_ad_finished(purpose: GameTypes.AdPurpose, outcome: GameTypes.AdOutcome) -> void:
	match purpose:
		GameTypes.AdPurpose.REVIVE:
			if not is_ad_revive_offered():
				return
			if outcome == GameTypes.AdOutcome.REWARDED:
				_ad_revive_used = true
				_revive_now()
			else:
				_close_offer()
		GameTypes.AdPurpose.DOUBLE:
			if outcome == GameTypes.AdOutcome.REWARDED and _last_result != null:
				Progression.apply_ad_double(_last_result)


## Açık diriliş teklifi varsa turu bitirir (Vazgeç, yeni tur ya da menü).
func _close_offer() -> void:
	if not _revive_pending:
		return
	_revive_pending = false
	_ad_offer = false
	_end_run()


## Oyun ağacını duraklatır ya da sürdürür; değişince Events.pause_changed duyurulur.
func _set_paused(paused: bool) -> void:
	if not is_inside_tree() or get_tree().paused == paused:
		return
	get_tree().paused = paused
	Events.pause_changed.emit(paused)
