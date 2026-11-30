class_name WallModel
extends RefCounted
## Çöküş duvarı benzetimi (M6-12, ADR-116; GDD §14, architecture.md §8.4). Ekonomi benzetiminin
## (EconomyModel) gerçek yerleştiriciyle kurduğu haritalarda, sektörün başından başlayan bir
## oyuncunun duvarla arasındaki mesafeyi 0,1 sn adımla sürer: duvar sektörün sürünmesiyle yaklaşır,
## alınan her Glimmer glimmer_push iter (en çok wall_max_distance). Glimmer alma olasılığı
## oyuncu profilinden gelir (EconomyModel.Profile.collect_rate, mıknatıssız).
## Mıknatıs (D-13): oyuncunun mıknatıssız da alacağı Glimmer iter, mıknatısın ötekinden getirdiği
## itmez; yeni kuralda mıknatıs itiş olasılığını değiştirmez. Eski kural (her alınan iter) yan yana
## karşılaştırma için durur (old_rule).
## Ölçüler: gerilim payı (sürenin mesafe < wall_tension_distance geçen kısmı; vinyet ve gerilim
## sesi o sürede açık), yakalanma oranı (sektör bitmeden duvarın yakaladığı turların payı),
## ortalama mesafe. Kıl payı itişi ve kalkan benzetilmez: ikisi de oyuncuya yardım eder (kalkanla
## darbe duvarı çeker ama ölümü önler), model bu yüzden temkinli taraftadır.
## Taşma (son sektör) EconomyModel.MAP_TOP'ta kesilir.

## Benzetim adımı (sn) ve itiş zarlarının tohumu (her ölçü aynı zarlarla: değerler
## karşılaştırılabilir).
const STEP: float = 0.1
const DICE_SEED: int = 5


class Result:
	## Sürenin gerilimde geçen payı (0–1).
	var tension: float = 0.0
	## Sektör bitmeden yakalanan turların payı (0–1).
	var caught: float = 0.0
	## Ortalama mesafe (m).
	var mean_gap: float = 0.0


var _sectors: SectorCatalog
var _tuning: TuningConfig
## Sektör → her harita için Glimmer'ların sektörün başından geçen süresi (sn, sıralı).
var _times: Dictionary[int, Array] = {}


## economy.sample_maps() çağrılmış olmalı (her başlangıç sektörünün haritaları).
func _init(economy: EconomyModel, sectors: SectorCatalog, tuning: TuningConfig) -> void:
	_sectors = sectors
	_tuning = tuning
	for sector: int in range(1, sectors.count() + 1):
		var bottom: float = sectors.start_height(sector)
		var top: float = top_height(sector)
		var speed: float = sectors.def_at(sector).climb_speed
		var list: Array = []
		for item: Variant in economy.maps(sector):
			var map: EconomyModel.MapSample = item as EconomyModel.MapSample
			var times: PackedFloat64Array = PackedFloat64Array()
			for height: float in map.glimmer_heights:
				if height >= bottom and height < top:
					times.append((height - bottom) / speed)
			times.sort()
			list.append(times)
		_times[sector] = list


## Sektörün benzetilen üst kenarı (m).
func top_height(sector: int) -> float:
	return minf(_sectors.end_height(sector), EconomyModel.MAP_TOP)


## Sektörün tırmanış süresi (sn).
func seconds(sector: int) -> float:
	return (top_height(sector) - _sectors.start_height(sector)) / _sectors.def_at(sector).climb_speed


## Bir Glimmer'ın duvarı itme olasılığı. Yeni kural: mıknatıs değiştirmez (oyuncunun kendi yolundaki
## pay). old_rule: mıknatısın getirdiği de iter (EconomyModel.collect_rate).
static func push_chance(economy: EconomyModel, profile: EconomyModel.Profile,
		loadout: RunLoadout, old_rule: bool) -> float:
	return economy.collect_rate(profile, loadout) if old_rule else profile.collect_rate


## Sektörün bütün haritalarında, sürünmesi creep (m/sn) ve itiş olasılığı chance olan tur.
func simulate(sector: int, creep: float, chance: float) -> Result:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = DICE_SEED
	var duration: float = seconds(sector)
	var steps: int = 0
	var tense: int = 0
	var caught: int = 0
	var total: float = 0.0
	var list: Array = _times[sector]
	for item: Variant in list:
		var times: PackedFloat64Array = item as PackedFloat64Array
		var gap: float = _tuning.wall_start_distance
		var next: int = 0
		var now: float = 0.0
		while now < duration:
			now += STEP
			gap -= creep * STEP
			if gap <= 0.0:
				caught += 1
				break
			while next < times.size() and times[next] <= now:
				if dice.randf() < chance:
					gap = minf(gap + _tuning.glimmer_push, _tuning.wall_max_distance)
				next += 1
			steps += 1
			total += gap
			if gap < _tuning.wall_tension_distance:
				tense += 1
	var result: Result = Result.new()
	result.tension = float(tense) / steps if steps > 0 else 0.0
	result.caught = float(caught) / list.size() if not list.is_empty() else 0.0
	result.mean_gap = total / steps if steps > 0 else 0.0
	return result


## Yakalanma oranı en çok max_caught olan en büyük sürünme (m/sn; step'lik ızgarada, from'dan
## başlayarak). Kalibrasyon önerisi içindir.
func largest_creep(sector: int, chance: float, max_caught: float, from: float,
		step: float) -> float:
	var creep: float = from
	while simulate(sector, creep + step, chance).caught <= max_caught:
		creep += step
	return creep
