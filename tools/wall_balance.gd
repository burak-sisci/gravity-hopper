extends SceneTree
## Çöküş duvarı dengesi raporu (M6-12, ADR-116; benzetim tools/wall_model.gd): her sektör ve
## oyuncu profili için gerilim payı, yakalanma oranı, ortalama mesafe; mıknatıssız ve tam
## mıknatısla, yeni kural ve eski kural (mıknatısın getirdiği Glimmer da iter) yan yana.
## Kullanım:
##   <godot> --headless --path . --script res://tools/wall_balance.gd [-- --seeds=48
##   --creep=S:değer ...]
## --creep "ya şöyle olsaydı" denemesidir (yalnızca bellekte, tekrarlanabilir).
## Rapor ilk karede yolundan yüklenir (tools/simulate_economy.gd ile aynı neden: autoload'lar).

const REPORT_PATH: String = "res://tools/wall_report.gd"

var _done: bool = false


func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	var report: RefCounted = (load(REPORT_PATH) as GDScript).new() as RefCounted
	quit(report.call("run", root, OS.get_cmdline_user_args()) as int)
	return true
