extends GdUnitTestSuite
## Gerçek arka uç (M7-05, ADR-126): eklentinin Admob düğümünü AdBackend sinyallerine çevirir.
## Masaüstünde eklenti tekili yoktur; düğüm ağaca eklenmez (eklenti ağaçta tekile bağlanır) ve
## eklentinin sinyalleri elle yayılarak çeviri sınanır. Birim kimliği ve kişiselleştirilmemiş
## istek ayarı düğümde ölçülür. Android'de çalıştığı telefonda doğrulanır (M7-05 notu).

var _log: Array[String] = []


func before_test() -> void:
	_log.clear()


func test_it_is_unavailable_without_the_plugin_singleton() -> void:
	assert_bool(AdmobAdBackend.is_available()).is_false()


## Depodaki ayar: Google'ın test birimi, kişiselleştirilmemiş istek, test uygulama kimliği.
func test_the_node_uses_the_test_unit_and_non_personalized_requests() -> void:
	var admob: Admob = AdmobAdBackend.make_node(AdConfig.rewarded_unit_id(),
			AdConfig.uses_real_ids())
	assert_bool(admob.is_real).is_false()
	assert_str(admob.android_debug_rewarded_id).is_equal(AdConfig.TEST_REWARDED_UNIT_ID)
	assert_int(admob.personalization_state).is_equal(
			AdmobConfig.PersonalizationState.DISABLED)
	admob.free()
	# Eklentinin dışa aktarma ayarında yalnızca Google'ın test uygulama kimliği var.
	var export_cfg: String = FileAccess.get_file_as_string(
			"res://addons/AdmobPlugin/android_export.cfg")
	assert_str(export_cfg).contains("ca-app-pub-3940256099942544~3347511713")
	assert_str(export_cfg).contains("is_real=false")


func test_plugin_signals_become_backend_signals() -> void:
	var admob: Admob = Admob.new()
	var backend: AdmobAdBackend = AdmobAdBackend.new(admob)
	for signal_name: String in ["loaded", "load_failed", "shown", "reward_earned", "closed",
			"show_failed"]:
		Signal(backend, signal_name).connect(func() -> void: _log.append(signal_name))
	var info: AdInfo = AdInfo.new({})
	assert_bool(backend.is_loaded()).is_false()
	admob.rewarded_ad_loaded.emit(info, ResponseInfo.new({}))
	assert_bool(backend.is_loaded()).is_true()
	admob.rewarded_ad_failed_to_load.emit(info, LoadAdError.new({}))
	assert_bool(backend.is_loaded()).is_false()
	admob.rewarded_ad_showed_full_screen_content.emit(info)
	admob.rewarded_ad_user_earned_reward.emit(info, RewardItem.new({}))
	admob.rewarded_ad_dismissed_full_screen_content.emit(info)
	admob.rewarded_ad_failed_to_show_full_screen_content.emit(info, AdError.new({}))
	assert_array(_log).is_equal(["loaded", "load_failed", "shown", "reward_earned", "closed",
			"show_failed"])
	admob.free()


## Hazır reklam yokken gösterim reddedilir (eklentiye hiç çağrı gitmez: tekil yok, çökmez).
func test_show_without_a_loaded_ad_is_refused() -> void:
	var admob: Admob = Admob.new()
	var backend: AdmobAdBackend = AdmobAdBackend.new(admob)
	assert_bool(backend.show()).is_false()
	admob.free()
