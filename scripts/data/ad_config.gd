class_name AdConfig
extends RefCounted
## Reklam kimlikleri (M7-05, ADR-126). Depoda yalnızca Google'ın herkese açık TEST kimliği durur
## (depo bilerek herkese açık, gerçek kimlik asla commit'lenmez).
##
## Gerçek reklam birimi kimliğinin gireceği yer (M8 yapar): `res://config/ads_local.cfg`, git'e
## girmez (.gitignore). İçerik:
##   [admob]
##   rewarded_unit_id="ca-app-pub-XXXXXXXXXXXXXXXX/NNNNNNNNNN"
## Dosya yoksa ya da kimlik biçimi geçersizse test kimliği kullanılır. Dışa aktarmada dosyanın
## pakete girmesi için M8, yayın ön ayarının `include_filter` alanına `config/ads_local.cfg` ekler;
## gerçek uygulama kimliği (`~` ile biten) eklentinin `android_export.cfg` dosyasına yerel olarak
## yazılır (docs/architecture.md §14).

## Google'ın herkese açık ödüllü reklam TEST birimi (Android).
const TEST_REWARDED_UNIT_ID: String = "ca-app-pub-3940256099942544/5224354917"
## Yerel (git'e girmeyen) yapılandırma dosyası.
const LOCAL_CONFIG_PATH: String = "res://config/ads_local.cfg"
const SECTION: String = "admob"
const KEY_REWARDED: String = "rewarded_unit_id"
## Reklam birimi kimliği: "ca-app-pub-<16 hane>/<10 hane>".
const UNIT_ID_PATTERN: String = "^ca-app-pub-\\d{16}/\\d{10}$"
## Google'ın herkese açık test yayıncısı (kimlikteki `3940256099942544`).
const TEST_PUBLISHER: String = "ca-app-pub-3940256099942544/"


## Yerel yapılandırmadaki gerçek ödüllü birim kimliği; dosya yoksa ya da kimlik geçersizse boş.
static func local_rewarded_unit_id(path: String = LOCAL_CONFIG_PATH) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var config: ConfigFile = ConfigFile.new()
	if config.load(path) != OK:
		return ""
	var id: String = str(config.get_value(SECTION, KEY_REWARDED, ""))
	return id if is_valid_unit_id(id) and not id.begins_with(TEST_PUBLISHER) else ""


## Ödüllü reklamda kullanılacak birim kimliği: gerçek (yerel yapılandırmadan) ya da test.
static func rewarded_unit_id(path: String = LOCAL_CONFIG_PATH) -> String:
	var real: String = local_rewarded_unit_id(path)
	return real if not real.is_empty() else TEST_REWARDED_UNIT_ID


## Gerçek kimlik kullanılıyor mu (eklenti `is_real`).
static func uses_real_ids(path: String = LOCAL_CONFIG_PATH) -> bool:
	return not local_rewarded_unit_id(path).is_empty()


## Kimlik "ca-app-pub-<16 hane>/<10 hane>" biçiminde mi.
static func is_valid_unit_id(id: String) -> bool:
	return RegEx.create_from_string(UNIT_ID_PATTERN).search(id) != null
