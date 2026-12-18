class_name AdBackend
extends RefCounted
## Ödüllü reklam arka ucunun arayüzü (M7-05, ADR-126). AdService yalnızca bunu bilir:
## gerçek arka uç (AdmobAdBackend, yalnızca Android'de eklenti varken) ve sahte arka uç
## (FakeAdBackend: masaüstü, testler, web) aynı sinyalleri yayar.
##
## Akış: request_load → loaded | load_failed. Hazırken show() → shown (tam ekran açıldı) →
## reward_earned (ödül kazanıldı; erken kapanışta hiç gelmez) → closed. Gösterilemezse
## show_failed (shown gelmeden). Bir reklam bir kez gösterilir; sonraki için yeniden yüklenir.

@warning_ignore_start("unused_signal")
## Ödüllü reklam yüklendi, gösterilmeye hazır.
signal loaded
## Reklam yüklenemedi (dolum yok, ağ yok, hata).
signal load_failed
## Reklam tam ekran açıldı.
signal shown
## Oyuncu ödülü kazandı (reklam izlendi).
signal reward_earned
## Reklam kapandı (ödülden sonra ya da önce).
signal closed
## Reklam gösterilemedi (tam ekran hiç açılmadı).
signal show_failed
@warning_ignore_restore("unused_signal")


## Reklam yüklemeyi başlatır. personalized: oyuncu kişiselleştirmeyi kabul etti (değilse
## kişiselleştirilmemiş istek, M7-06'ya dek hep böyle).
func request_load(_personalized: bool) -> void:
	pass


## Hazır reklam var mı.
func is_loaded() -> bool:
	return false


## Hazır reklamı gösterir; hazır reklam yoksa ya da gösterim başlatılamazsa false. Sonuç
## sinyallerle gelir.
func show() -> bool:
	return false
