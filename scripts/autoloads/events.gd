extends Node
## Global sinyal veri yolu.
##
## Yalnızca sinyal tanımları içerir, mantık içermez. Farklı sahne ağaçları
## (World ↔ UI ↔ autoload) arasındaki iletişim buradan geçer. Aynı sahnenin
## içindeki iletişim için kullanılmaz; orada ebeveyn çocuklarının sinyallerini bağlar.
## Katalog: docs/architecture.md §7.2

# Sinyaller başka sınıflardan yayıldığı için bu dosyada "kullanılmayan sinyal" uyarısı kapalı.
@warning_ignore_start("unused_signal")

# --- Tur yaşam döngüsü ---
signal run_started(run_seed: int, start_sector: int)
signal run_ended(result: RunResult)
## Günlük meydan okuma turu başladı (M7-03, GameManager yayar; run_started'dan hemen sonra).
## date_key: turun başladığı UTC günü ("2026-12-15"); best_today_m: günün şimdiye dek en iyisi;
## streak_days: şu anki ardışık gün serisi. Arayüz günlük kipini buradan öğrenir; Play Games
## liderliği (M7-02) ve paylaşım kartı (M7-04) da bunu dinleyecek.
signal daily_run_started(date_key: String, best_today_m: int, streak_days: int)
## Günlük tur bitti ve sonucu günün kaydına işlendi (M7-03, Progression yayar; run_ended'den
## önce). is_today_best: bu tur günün en iyisini geçti. streak_days: turdan sonraki seri.
signal daily_result_recorded(date_key: String, height_m: int, is_today_best: bool, streak_days: int)
## Oyun ağacı duraklatıldı ya da sürdü (M5-06; durum PAUSED'a girince / çıkınca).
signal pause_changed(paused: bool)
## Uygulama durumu değişti (M5-01). Aynı duruma geçiş de duyurulur
## (ör. yeni tur: RUNNING → RUNNING).
signal app_state_changed(state: GameTypes.AppState)

## Stüdyo giriş ekranı (M6-13) açıldı / bitti; `skipped`: dokunuşla geçildi. Main yayar, debug
## günlüğü dinler (telefonda açılıştan ilk oynanabilir kareye süre ölçümü).
signal studio_intro_started
signal studio_intro_finished(skipped: bool)

# --- Oyuncu ---
signal player_died(cause: GameTypes.DeathCause)
signal player_revived
## Ölümde İkinci Şans hakkı var: sonuç ekranı dirilişi teklif eder (M5-03).
signal revive_offered(height_m: int)
## Ölümde reklamla diriliş teklifi (M7-05, GameManager yayar): İkinci Şans hakkı kalmadı, tur
## başına bir kez ve yalnızca hazır bir ödüllü reklam varken. Sonuç ekranı "reklamla diril" ve
## Vazgeç gösterir; reklam ödülü diriltir, başka her sonuç turu bitirir.
signal ad_revive_offered(height_m: int)
signal player_flipped
signal player_landed
signal shield_changed(active: bool)
signal head_start_changed(active: bool)

# --- İlerleme ---
signal height_changed(meters: int)
signal sector_entered(index: int)
signal great_storage_reached
signal chunk_placed(chunk_id: StringName, difficulty: int, sector: int)
signal glimmer_collected(value: int)
signal record_broken
signal near_miss(combo: int, multiplier: int)
signal combo_ended
## Çöküş duvarının yakınlığı: 0 gerilim mesafesinde ya da uzakta, 1 oyuncuda (Run yayar).
signal wall_proximity_changed(ratio: float)
signal beat(index: int)

# --- UI niyetleri (UI yayar, GameManager dinler) ---
signal start_requested(sector: int)
## Seçili kontrol noktasından tur başlat (ana menüdeki Başla, M5-01 / M5-02).
signal play_requested
## Bugünün günlük meydan okumasını başlat (ana menüdeki Günlük, M7-03).
signal daily_requested
signal retry_requested
signal revive_requested
## Diriliş teklifi geri çevrildi: tur biter (M5-03).
signal revive_declined
signal menu_requested
## Mağaza ekranını aç (ana menü ve sonuç ekranı, M5-04).
signal shop_requested(tab: GameTypes.ShopTab)
## Ayarlar ekranını aç (ana menü; duraklatma M5-06). Ekran menünün üstünde açılır, durum
## değişmez.
signal settings_requested
## Ayarlar'daki Hakkında düğmesi (M5-09): Hakkında / lisanslar ekranı ayarların üstünde açılır.
signal about_requested
## HUD'daki duraklat düğmesi (M5-06). Arka plana geçişte GameManager kendisi duraklatır.
signal pause_requested
## Duraklatma ekranındaki Devam, 3-2-1 sayımı bitince (M5-06).
signal resume_requested
## Sonuç ekranındaki "reklamla diril" (M7-05): GameManager reklamı ister, ödülde diriltir.
signal ad_revive_requested
## Sonuç ekranındaki "reklam izle: ×2" (M7-05): tur sonu kazancını ikiye katlar (tur başına bir).
signal ad_double_requested
## Menüdeki Ödüller düğmesi (M7-05): reklam serisi ekranı menünün üstünde açılır.
signal ad_streak_screen_requested
## Reklam serisi ekranındaki "reklam izle" / "bir tane daha" (M7-05).
signal ad_streak_watch_requested
## Reklam serisi ekranı kapandı (M7-05): seri biter, sonraki seri 1. adımdan başlar.
signal ad_streak_screen_closed

# --- Ekonomi ve ayarlar ---
signal glimmers_changed(total: int)
signal best_height_changed(meters: int)
signal upgrade_purchased(id: StringName, level: int)
signal trail_unlocked(id: StringName)
signal trail_equipped(id: StringName)
## Mağazada bir şey satın alındı (yükseltme ya da iz; satın alma sesi, M5-10).
signal item_purchased(cost: int)
signal sector_unlocked(index: int)
signal start_sector_selected(index: int)
signal settings_changed

# --- Reklamlar (M7-05; AdService, GameManager ve Progression yayar) ---
## Gösterilmeye hazır ödüllü reklam var / yok (düğmeler buna göre açılır ya da kapanır).
signal ad_availability_changed(available: bool)
## Tam ekran reklam ekranda (oyun sesi kısılır; uygulama duraklaması arka plana geçiş sayılmaz).
signal ad_started(purpose: GameTypes.AdPurpose)
## Reklam bitti (ödül, erken kapanış, dolum yok ya da hata). Ödül yalnızca REWARDED'da verilir.
signal ad_finished(purpose: GameTypes.AdPurpose, outcome: GameTypes.AdOutcome)
## Tur sonu kazancı reklamla ikiye katlandı ve cüzdana işlendi; extra eklenen miktar.
signal earnings_doubled(extra: int)
## Reklam serisinde ödül verildi: amount Glimmer cüzdana girdi.
signal ad_streak_rewarded(amount: int)
## Seri durumu değişti: sıradaki reklamın adımı (1..sınır), ödülü ve bugün kalan hak.
signal ad_streak_changed(next_step: int, next_reward: int, ads_left: int)

# --- Debug (yalnızca debug katmanı yayar; yayın sürümünde hiç yayılmaz) ---
signal debug_invincibility_changed(enabled: bool)
signal debug_shield_requested

@warning_ignore_restore("unused_signal")
