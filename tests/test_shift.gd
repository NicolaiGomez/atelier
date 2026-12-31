extends SceneTree

const Shift = preload("res://systems/shift.gd")
const P = Shift.Phase
var failures := 0

func _initialize() -> void:
	var settings = JSON.parse_string(FileAccess.get_file_as_string("res://levels/atelier_01.json"))
	var s = Shift.new(settings)
	check(s.phase == P.ARRIVING, "initial phase")
	check(not s.checkout(), "checkout blocked before service")
	s.tick(2.0)
	check(s.phase == P.WAITING, "scheduled arrival")
	check(s.seat_customer(), "seat customer")
	check(not s.seat_customer(), "duplicate seating blocked")
	s.arrived_at_station()
	check(s.phase == P.STYLING, "arrive at jewelry")
	var previous: float = s.patience
	check(not s.select_jewelry("ring"), "incorrect jewelry rejected")
	check(s.patience == previous - 5, "wrong item penalty")
	check(s.select_jewelry("silver_cuff"), "correct jewelry accepted")
	s.arrived_at_station()
	check(s.checkout(), "checkout succeeds")
	var paid: int = s.earnings
	check(paid >= 150 and paid <= 180, "payment and tip range")
	check(not s.checkout() and s.earnings == paid, "payment exactly once")
	s.arrived_at_station()
	check(s.phase == P.COMPLETE, "customer leaves and shift ends")
	check(s.stars() >= 2, "star scoring")
	var late = Shift.new(settings)
	late.tick(2.0)
	late.tick(55.0)
	check(late.phase == P.FAILED, "patience timeout")
	var expired = Shift.new(settings)
	expired.tick(120.0)
	check(expired.phase == P.FAILED, "shift timeout")
	var clean = Shift.new(settings)
	check(clean.earnings == 0 and clean.wrong_choices == 0, "fresh shift resets state")
	print("Shift tests: ", "PASS" if failures == 0 else "FAIL (%d)" % failures)
	quit(0 if failures == 0 else 1)

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ", label)
