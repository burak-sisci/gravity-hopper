class_name GameTypes
extends RefCounted
## Oyun genelinde paylaşılan türler (enum'lar).
##
## Birden fazla sistemin kullandığı türler burada durur; örneğin ölüm nedenini
## hem Player hem PressureSystem yayar.

## Turun neden bittiği.
enum DeathCause {
	HAZARD, ## Bir tehlikeye çarptı
	FELL, ## Duvar boşluğundan koridorun dışına düştü
	WALL, ## Çöküş duvarına yakalandı
	QUIT, ## Oyuncu duraklatmadan menüye döndü (M5-06)
}

## Efekt kalitesi seviyesi (Ayarlar).
enum Quality {
	LOW, ## Parlama kapalı ya da sahte, az parçacık
	MEDIUM, ## Ara seviye
	HIGH, ## Tüm efektler açık
}

## Uygulama durumu (M5-01, architecture.md §5.1). İzinli geçişler GameManager.TRANSITIONS'ta.
enum AppState {
	BOOT, ## Açılış: henüz menü ya da tur yok
	MENU, ## Ana menü
	RUNNING, ## Tur sürüyor
	PAUSED, ## Tur duraklatıldı (M5-06)
	RESULTS, ## Tur bitti, sonuç ekranı
	SHOP, ## Yükseltmeler / izler ekranı (M5-04)
}

## Neon bileşenin renk kaynağı (M3-05): sektörden bağımsız sabit renkler NeonStyle'da durur.
enum NeonTone {
	CUSTOM, ## Bileşenin kendi rengi (color)
	HAZARD, ## Tehlike kırmızısı
	GLIMMER, ## Glimmer yeşili
	PLAYER, ## Oyuncu beyazı
	RECORD, ## Rekor sarısı (M3-18: HUD'un rekor satırı)
}

## Ses efekti olayları (M3-15, architecture.md §8.8). Sıra tools/sfx_prep.py'deki SOUNDS (Kenney),
## ardından tools/sfx_synth.py'deki SYNTH (özgün) ile aynı.
enum Sfx {
	FLIP, ## Çevirme (her dokunuş)
	LAND, ## Duvara tutunma
	GLIMMER, ## Glimmer toplama
	NEAR_MISS, ## Kıl payı
	COMBO_UP, ## Kombo eşiği: çarpan ×2 ya da ×3'e çıktı
	SHIELD_BREAK, ## Kalkan kırıldı
	DEATH, ## Ölüm
	SECTOR, ## Yeni sektöre geçiş
	RECORD, ## Oturum rekoru kırıldı (rekor çizgisine varıldı)
	FINALE, ## Büyük Depolama Birimi'ne varış (M4-13; özgün ses)
	UI_TAP, ## Arayüz düğmesine dokunuş (M5-10; özgün ses)
	PURCHASE, ## Yükseltme ya da iz satın alındı (M5-10; özgün ses)
}

## Titreşim olayları (M5-08, GDD §19; süreler Haptics.PATTERNS'ta).
enum Haptic {
	FLIP, ## Çevirme: çok hafif
	NEAR_MISS, ## Kıl payı: kısa
	DEATH, ## Ölüm: belirgin
}

## Mağaza ekranının sekmesi (M5-04).
enum ShopTab {
	UPGRADES, ## Kalıcı yükseltmeler
	TRAILS, ## Kozmetik izler
}

## Kozmetik izin nasıl açıldığı (M4-08, GDD §11). Yedi günlük seri başarımı M7-03'te eklendi.
enum TrailUnlock {
	FREE, ## Baştan açık (varsayılan iz)
	PURCHASE, ## Glimmer ile satın alınır (TrailDef.cost)
	GREAT_STORAGE, ## Başarım: Büyük Depolama Birimi'ne ulaş (M4-13)
	NEAR_MISSES, ## Başarım: toplam kıl payı sayısı TrailDef.goal'a ulaşır
	DAILY_STREAK, ## Başarım: günlük meydan okumada TrailDef.goal gün üst üste (M7-03)
}

## Ödüllü reklamın ne için izlendiği (M7-05, GDD §21). Reklamı isteyen ekran ve ödülü veren sistem
## bunu paylaşır.
enum AdPurpose {
	REVIVE, ## Ölümde reklamla diriliş (tur başına 1)
	DOUBLE, ## Tur sonu kazancı ×2 (tur başına 1)
	STREAK, ## Reklam serisi ekranı (günde en çok 10)
}

## Ödüllü reklamın sonucu (M7-05). Yalnızca REWARDED ödül verir.
enum AdOutcome {
	REWARDED, ## Oyuncu ödülü kazandı
	CLOSED_EARLY, ## Reklam ödülden önce kapatıldı
	NO_FILL, ## Gösterilecek hazır reklam yoktu (reklam ağı dolduramadı)
	ERROR, ## Reklam gösterilirken hata oldu
}

## Reklam isteklerinin onay kapısı (M7-05; M7-06 kapıyı onay akışına bağlar).
enum AdConsent {
	NON_PERSONALIZED, ## Kapı açık, kişiselleştirilmemiş istek (M7-06'ya dek varsayılan)
	PERSONALIZED, ## Kapı açık, oyuncu kişiselleştirmeyi kabul etti
	BLOCKED, ## Kapı kapalı: onay çözülene dek istek yapılmaz, reklam hazır sayılmaz
}
