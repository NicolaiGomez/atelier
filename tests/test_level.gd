extends SceneTree

const Shift = preload("res://systems/shift.gd")
const P = Shift.Phase
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var level = load("res://levels/atelier_01.tscn").instantiate()
	root.add_child(level)
	level.set_process(false)
	level.begin_shift()
	level._process(2.0)
	level.travel.custom_step(5.0)
	check(level.shift.phase == P.WAITING and not level.arrival_pending,"customer enters waiting area")
	check(level.stylist.position.is_equal_approx(level.HOME),"stylist starts at register")
	var grab: Vector2 = level.customer.position + Vector2(0,-60)
	check(level.begin_customer_drag(grab),"customer can be grabbed")
	level.move_customer_drag(Vector2(400,400))
	check(not level.customer.position.is_equal_approx(level.WAIT),"customer follows pointer")
	level.end_customer_drag(Vector2(400,400))
	check(level.customer.position.is_equal_approx(level.WAIT),"invalid drop snaps back")
	check(level.shift.phase == P.WAITING,"invalid drop does not seat")
	check(level.begin_customer_drag(grab),"customer can be dragged again")
	var drop: Vector2 = level.JEWEL_ZONE.get_center()
	level.move_customer_drag(drop)
	level.end_customer_drag(drop)
	level.travel.custom_step(5.0)
	check(level.shift.phase == P.WAITING_AT_JEWELRY,"valid drop seats client")
	check(level.stylist.position.is_equal_approx(level.HOME),"stylist remains at register on drop")
	check(not level.dialog.visible,"drop alone does not open consultation")
	level.start_consultation()
	check(level.shift.phase == P.STYLIST_APPROACHING,"station tap dispatches stylist")
	check(not level.dialog.visible,"dialog waits until stylist arrival")
	level.travel.custom_step(5.0)
	check(level.shift.phase == P.STYLING and level.dialog.visible,"stylist arrival opens consultation")
	level.choose_jewelry("silver_cuff")
	level.travel.custom_step(5.0)
	check(level.shift.phase == P.CHECKOUT and level.stylist.position.is_equal_approx(level.HOME),"stylist returns to register")
	level.collect_payment()
	level.travel.custom_step(5.0)
	check(level.shift.phase == P.COMPLETE and level.shift.earnings >= 150,"checkout finishes shift")
	level.restart()
	check(level.stylist.position.is_equal_approx(level.HOME) and level.drag_pointer == level.NO_POINTER,"restart resets drag and stylist")
	level.queue_free()
	print("Level tests: ", "PASS" if failures == 0 else "FAIL (%d)" % failures)
	quit(0 if failures == 0 else 1)

func check(condition: bool, label: String) -> void:
	if not condition:
		failures += 1
		printerr("FAIL: ",label)
