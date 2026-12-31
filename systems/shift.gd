class_name AtelierShift
extends RefCounted

signal changed
enum Phase { ARRIVING, WAITING, MOVING_TO_JEWELRY, WAITING_AT_JEWELRY, STYLIST_APPROACHING, STYLING, MOVING_TO_CHECKOUT, CHECKOUT, LEAVING, COMPLETE, FAILED }
var phase: Phase = Phase.ARRIVING
var elapsed: float = 0.0
var patience: float = 0.0
var earnings: int = 0
var wrong_choices: int = 0
var config: Dictionary

func _init(settings: Dictionary = {}) -> void:
	config = settings.duplicate(true)
	patience = float(config.get("patience", 55))

func tick(delta: float) -> void:
	if phase in [Phase.COMPLETE, Phase.FAILED, Phase.LEAVING]:
		return
	delta = maxf(0.0, delta)
	var previous := elapsed
	elapsed = minf(elapsed + delta, float(config.get("duration", 120)))
	if elapsed >= float(config.get("duration", 120)):
		phase = Phase.FAILED
	elif phase == Phase.ARRIVING and elapsed >= float(config.get("arrival_time", 2)):
		phase = Phase.WAITING
		patience = maxf(0.0, patience - maxf(0.0, elapsed - maxf(previous, float(config.get("arrival_time", 2)))))
	elif phase in [Phase.WAITING, Phase.WAITING_AT_JEWELRY, Phase.STYLIST_APPROACHING, Phase.STYLING, Phase.CHECKOUT]:
		patience = maxf(0.0, patience - delta)
	if patience <= 0.0 and phase in [Phase.WAITING, Phase.WAITING_AT_JEWELRY, Phase.STYLIST_APPROACHING, Phase.STYLING, Phase.CHECKOUT]:
		phase = Phase.FAILED
	changed.emit()

func seat_customer() -> bool:
	if phase != Phase.WAITING:
		return false
	phase = Phase.MOVING_TO_JEWELRY
	changed.emit()
	return true

func arrived_at_station() -> void:
	match phase:
		Phase.MOVING_TO_JEWELRY: phase = Phase.WAITING_AT_JEWELRY
		Phase.STYLIST_APPROACHING: phase = Phase.STYLING
		Phase.MOVING_TO_CHECKOUT: phase = Phase.CHECKOUT
		Phase.LEAVING: phase = Phase.COMPLETE
		_: return
	changed.emit()

func start_consultation() -> bool:
	if phase != Phase.WAITING_AT_JEWELRY:
		return false
	phase = Phase.STYLIST_APPROACHING
	changed.emit()
	return true

func select_jewelry(item_id: String) -> bool:
	if phase != Phase.STYLING:
		return false
	if item_id != str(config.get("request", "silver_cuff")):
		wrong_choices += 1
		patience = maxf(0.0, patience - 5.0)
		if patience <= 0.0:
			phase = Phase.FAILED
		changed.emit()
		return false
	phase = Phase.MOVING_TO_CHECKOUT
	changed.emit()
	return true

func checkout() -> bool:
	if phase != Phase.CHECKOUT:
		return false
	earnings = int(config.get("payment", 150)) + roundi(float(config.get("max_tip", 30)) * patience_ratio())
	phase = Phase.LEAVING
	changed.emit()
	return true

func patience_ratio() -> float:
	return clampf(patience / maxf(1.0, float(config.get("patience", 55))), 0.0, 1.0)

func tip() -> int:
	return maxi(0, earnings - int(config.get("payment", 150)))

func stars() -> int:
	var count: int = 0
	for threshold in config.get("star_thresholds", [100, 150, 175]):
		if earnings >= int(threshold):
			count += 1
	return count
