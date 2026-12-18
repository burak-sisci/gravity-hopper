extends GdUnitTestSuite
## Reklam kimlikleri (M7-05, ADR-126): depoda yalnızca Google'ın herkese açık TEST kimliği durur;
## gerçek kimlik yalnızca yerel (git'e girmeyen) yapılandırmadan okunur. Depo bilerek herkese açık:
## kaynakta başka hiçbir yayıncı kimliği olmadığı kalıcı testle ölçülür.

const TEST_PUBLISHER_NUMBER: String = "3940256099942544"
const SANDBOX_DIR: String = "user://test_runs/ad_config"
## Gerçek kimlik gibi görünen (ama gerçek olmayan) örnek: 16 hane / 10 hane.
const SAMPLE_REAL_ID: String = "ca-app-pub-1111222233334444/5555666677"
## Taranan kök klasörler ve dosyalar (testler hariç: örnekler orada).
const SCAN_ROOTS: Array[String] = ["res://scripts", "res://data", "res://scenes",
		"res://addons/AdmobPlugin", "res://project.godot", "res://export_presets.cfg"]
const SCAN_EXTENSIONS: Array[String] = ["gd", "tscn", "tres", "cfg", "godot"]


func before_test() -> void:
	DirAccess.make_dir_recursive_absolute(SANDBOX_DIR)


func after_test() -> void:
	for file: String in DirAccess.get_files_at(SANDBOX_DIR):
		DirAccess.remove_absolute(SANDBOX_DIR.path_join(file))


func test_the_default_unit_is_googles_public_test_unit() -> void:
	assert_str(AdConfig.TEST_REWARDED_UNIT_ID).is_equal("ca-app-pub-3940256099942544/5224354917")
	assert_str(AdConfig.TEST_REWARDED_UNIT_ID).is_equal(Admob.ANDROID_REWARDED_DEMO_AD_UNIT_ID)
	assert_bool(AdConfig.is_valid_unit_id(AdConfig.TEST_REWARDED_UNIT_ID)).is_true()
	# Yerel yapılandırma yoksa test kimliği ve gerçek kimlik kapalı.
	var missing: String = SANDBOX_DIR.path_join("yok.cfg")
	assert_str(AdConfig.rewarded_unit_id(missing)).is_equal(AdConfig.TEST_REWARDED_UNIT_ID)
	assert_bool(AdConfig.uses_real_ids(missing)).is_false()
	assert_str(AdConfig.local_rewarded_unit_id(missing)).is_empty()


func test_a_valid_local_unit_id_is_used() -> void:
	var path: String = _write_config(SAMPLE_REAL_ID)
	assert_str(AdConfig.rewarded_unit_id(path)).is_equal(SAMPLE_REAL_ID)
	assert_bool(AdConfig.uses_real_ids(path)).is_true()


func test_invalid_or_test_ids_in_the_local_file_fall_back_to_the_test_unit() -> void:
	for bad: String in ["", "abc", "ca-app-pub-1111222233334444~5555666677",
			"ca-app-pub-111122223333444/5555666677", "ca-app-pub-1111222233334444/55556666",
			AdConfig.TEST_REWARDED_UNIT_ID]:
		var path: String = _write_config(bad)
		assert_str(AdConfig.rewarded_unit_id(path)).override_failure_message(
				"'%s'" % bad).is_equal(AdConfig.TEST_REWARDED_UNIT_ID)
		assert_bool(AdConfig.uses_real_ids(path)).is_false()
	# Bozuk dosya da test kimliğine düşer.
	var broken: String = SANDBOX_DIR.path_join("broken.cfg")
	var file: FileAccess = FileAccess.open(broken, FileAccess.WRITE)
	file.store_string("[admob\nrewarded_unit_id = ?")
	file.close()
	assert_str(AdConfig.rewarded_unit_id(broken)).is_equal(AdConfig.TEST_REWARDED_UNIT_ID)


func test_the_local_config_is_git_ignored_and_not_in_the_repo() -> void:
	assert_bool(FileAccess.file_exists(AdConfig.LOCAL_CONFIG_PATH)).is_false()
	var ignore: String = FileAccess.get_file_as_string("res://.gitignore")
	assert_str(ignore).contains("/config/ads_local.cfg")


## Kaynaktaki her reklam kimliği Google'ın herkese açık test yayıncısındandır (gerçek kimlik
## commit'lenmez). Tarama, test kimliği olmayan bir örnek eklenince düşecek biçimde sınanır.
func test_no_real_publisher_id_in_the_source() -> void:
	var found: Array[String] = []
	for root: String in SCAN_ROOTS:
		_scan(root, found)
	assert_array(found).override_failure_message("gerçek kimlik gibi: %s" % [found]).is_empty()
	# Tarayıcı gerçek kimliği yakalıyor mu (yanlış güven vermesin).
	assert_array(_foreign_ids("x ca-app-pub-1111222233334444/5555666677 y")).has_size(1)
	assert_array(_foreign_ids("ca-app-pub-1111222233334444~5555666677")).has_size(1)
	assert_array(_foreign_ids("ca-app-pub-%s/5224354917" % TEST_PUBLISHER_NUMBER)).is_empty()


func _write_config(id: String) -> String:
	var path: String = SANDBOX_DIR.path_join("ads_local.cfg")
	var config: ConfigFile = ConfigFile.new()
	config.set_value(AdConfig.SECTION, AdConfig.KEY_REWARDED, id)
	config.save(path)
	return path


func _scan(path: String, found: Array[String]) -> void:
	if DirAccess.dir_exists_absolute(path):
		for file: String in DirAccess.get_files_at(path):
			_scan(path.path_join(file), found)
		for dir: String in DirAccess.get_directories_at(path):
			_scan(path.path_join(dir), found)
	elif path.get_extension() in SCAN_EXTENSIONS and FileAccess.file_exists(path):
		for id: String in _foreign_ids(FileAccess.get_file_as_string(path)):
			found.append("%s: %s" % [path, id])


## Metindeki test yayıncısından olmayan reklam kimlikleri (birim "/" ve uygulama "~" biçimi).
func _foreign_ids(text: String) -> Array[String]:
	var ids: Array[String] = []
	var pattern: RegEx = RegEx.create_from_string("ca-app-pub-(\\d{16})[/~]\\d+")
	for hit: RegExMatch in pattern.search_all(text):
		if hit.get_string(1) != TEST_PUBLISHER_NUMBER:
			ids.append(hit.get_string())
	return ids
