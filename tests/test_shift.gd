extends SceneTree
const Shift = preload("res://systems/shift.gd")
const P = Shift.Phase
var failures := 0

func _initialize() -> void:
	var settings = JSON.parse_string(FileAccess.get_file_as_string("res://levels/atelier_01.json"))
	var s = Shift.new(settings)
	check(s.phase == P.ARRIVING,"initial phase")
	check(not s.checkout(),"checkout blocked before service")
	check(not s.start_consultation(),"empty station cannot call stylist")
	s.tick(2.0)
	check(s.phase == P.WAITING,"scheduled arrival")
	check(s.seat_customer(),"seat client")
	check(not s.seat_customer(),"duplicate seating blocked")
	check(not s.start_consultation(),"cannot call stylist before customer arrives")
	s.arrived_at_station()
	check(s.phase == P.WAITING_AT_JEWELRY,"station waits for stylist tap")
	check(not s.select_jewelry("silver_cuff"),"cannot style before stylist arrives")
	var seated_patience: float = s.patience
	s.tick(1)
	check(s.patience == seated_patience - 1,"patience continues at occupied station")
	check(s.start_consultation(),"occupied station calls stylist")
	check(s.phase == P.STYLIST_APPROACHING,"stylist travels before consultation")
	check(not s.start_consultation(),"duplicate station tap blocked")
	s.arrived_at_station()
	check(s.phase == P.STYLING,"stylist arrival opens consultation")
	var old: float = s.patience
	check(not s.select_jewelry("ring"),"wrong jewelry rejected")
	check(s.patience == old - 5,"wrong choice cost")
	check(s.select_jewelry("silver_cuff"),"correct jewelry accepted")
	s.arrived_at_station()
	check(s.checkout(),"checkout succeeds")
	var paid: int = s.earnings
	check(paid == 150 + s.tip() and paid <= 180,"payment and tip")
	check(not s.checkout() and s.earnings == paid,"payment exactly once")
	s.tick(120)
	check(s.phase == P.LEAVING,"paid customer can leave after closing")
	s.arrived_at_station()
	check(s.phase == P.COMPLETE,"shift ends")
	check(s.stars() >= 2,"star scoring")
	var late = Shift.new(settings)
	late.tick(2)
	late.tick(55)
	check(late.phase == P.FAILED,"patience timeout")
	var expired = Shift.new(settings)
	expired.tick(120)
	check(expired.phase == P.FAILED,"shift timeout")
	var coarse = Shift.new(settings)
	coarse.tick(5)
	check(coarse.patience == 52,"arrival preserves only pre-arrival time")
	var clean = Shift.new(settings)
	check(clean.earnings == 0 and clean.wrong_choices == 0,"fresh state")
	print("Shift tests: ", "PASS" if failures == 0 else "FAIL (%d)" % failures)
	quit(0 if failures == 0 else 1)

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ",label)
