extends Control

const Shift = preload("res://systems/shift.gd")
const CONFIG_PATH = "res://levels/atelier_01.json"
const P = Shift.Phase
const INK = Color("18191b")
const GOLD = Color("cfb68e")
const WHITE = Color("eee9e0")
const MUTED = Color("a5a19a")

var shift: Shift
var paused: bool = false
var customer: TextureRect
var stylist: TextureRect
var status: Label
var clock: Label
var money: Label
var patience_bar: ProgressBar
var jewelry_panel: Panel
var result: Label
var station_buttons: Dictionary = {}
var travel: Tween
var scene_root: Control
var last_phase: int = -1

func _ready() -> void:
	build_scene()
	reset_shift()

func reset_shift() -> void:
	if travel and travel.is_valid(): travel.kill()
	var settings = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
	assert(settings is Dictionary, "Invalid level configuration")
	shift = Shift.new(settings)
	paused = false
	last_phase = -1
	customer.position = Vector2(105, 335)
	stylist.position = Vector2(625, 440)
	customer.visible = false
	result.text = ""
	refresh()

func _process(delta: float) -> void:
	if shift == null or paused: return
	shift.tick(delta)
	refresh()

func make_label(parent: Node, value: String, at: Vector2, font_size: int = 18, color: Color = WHITE) -> Label:
	var l := Label.new()
	l.text = value
	l.position = at
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

func make_button(parent: Node, value: String, at: Vector2, dimensions: Vector2, action: Callable) -> Button:
	var b := Button.new()
	b.text = value
	b.position = at
	b.size = dimensions
	b.add_theme_font_size_override("font_size", 16)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("303035") if state == "normal" else Color("4c463e")
		if state == "disabled": style.bg_color = Color("202124")
		style.border_color = GOLD if state != "disabled" else Color("444448")
		style.set_border_width_all(1)
		style.set_corner_radius_all(4)
		b.add_theme_stylebox_override(state, style)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

func sprite(path: String, at: Vector2, dimensions: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(path)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.position = at
	t.size = dimensions
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scene_root.add_child(t)
	return t

func build_scene() -> void:
	scene_root = Control.new()
	add_child(scene_root)
	sprite("res://assets/atelier.svg", Vector2(0, 0), Vector2(1280, 720))
	make_label(scene_root, "A T E L I E R   /   R U S H", Vector2(32, 16), 25, GOLD)
	make_label(scene_root, "01  —  THE ATELIER", Vector2(34, 50), 15, MUTED)
	clock = make_label(scene_root, "02:00", Vector2(595, 26), 26)
	money = make_label(scene_root, "$0", Vector2(790, 28), 24, GOLD)
	make_button(scene_root, "PAUSE", Vector2(1000, 22), Vector2(108, 42), toggle_pause)
	make_button(scene_root, "RESTART", Vector2(1120, 22), Vector2(126, 42), reset_shift)
	make_label(scene_root, "WAITING", Vector2(120, 284), 15, GOLD)
	make_label(scene_root, "JEWELRY", Vector2(534, 184), 15, GOLD)
	make_label(scene_root, "CHECKOUT", Vector2(1000, 278), 15, GOLD)
	make_label(scene_root, "FITTING  /  LOCKED", Vector2(835, 144), 13, MUTED)
	make_label(scene_root, "FINISHING  /  LOCKED", Vector2(215, 144), 13, MUTED)
	station_buttons["waiting"] = make_button(scene_root, "SEAT CLIENT", Vector2(110, 460), Vector2(160, 42), seat_customer)
	station_buttons["checkout"] = make_button(scene_root, "COLLECT PAYMENT", Vector2(966, 460), Vector2(185, 42), collect_payment)
	customer = sprite("res://assets/customer.svg", Vector2(105,335), Vector2(84, 126))
	stylist = sprite("res://assets/stylist.svg", Vector2(625,440), Vector2(76, 118))
	patience_bar = ProgressBar.new()
	patience_bar.position = Vector2(35, 589)
	patience_bar.size = Vector2(220, 12)
	patience_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = GOLD
	patience_bar.add_theme_stylebox_override("fill", fill)
	scene_root.add_child(patience_bar)
	make_label(scene_root, "CLIENT PATIENCE", Vector2(35, 562), 13, MUTED)
	status = make_label(scene_root, "", Vector2(35, 625), 20)
	result = make_label(scene_root, "", Vector2(935, 625), 20, GOLD)
	jewelry_panel = Panel.new()
	jewelry_panel.position = Vector2(375, 290)
	jewelry_panel.size = Vector2(530, 235)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("191a1e")
	panel_style.border_color = GOLD
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(5)
	jewelry_panel.add_theme_stylebox_override("panel", panel_style)
	scene_root.add_child(jewelry_panel)
	make_label(jewelry_panel, "THE CONSULTATION", Vector2(20, 15), 20, GOLD)
	make_label(jewelry_panel, "“A sculptural silver cuff, please.”", Vector2(20, 49), 18)
	var ids := ["silver_cuff", "chain", "ring"]
	var names := ["SILVER CUFF", "CHAIN", "RING"]
	for i in range(ids.size()):
		var b = make_button(jewelry_panel, names[i], Vector2(20 + i * 165, 92), Vector2(158, 124), choose_jewelry.bind(ids[i]))
		b.icon = load("res://assets/" + ids[i] + ".svg")
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.expand_icon = true
		b.add_theme_constant_override("icon_max_width", 54)

func refresh() -> void:
	var remaining := maxi(0, ceili(float(shift.config.get("duration",120)) - shift.elapsed))
	clock.text = "%02d:%02d" % [floori(float(remaining) / 60.0), remaining % 60]
	money.text = "$%d" % shift.earnings
	patience_bar.max_value = float(shift.config.get("patience",55))
	patience_bar.value = shift.patience
	station_buttons["waiting"].disabled = paused or shift.phase != P.WAITING
	station_buttons["checkout"].disabled = paused or shift.phase != P.CHECKOUT
	jewelry_panel.visible = not paused and shift.phase == P.STYLING
	if paused:
		status.text = "PAUSED  /  Tap pause to resume."
		return
	match shift.phase:
		P.ARRIVING: status.text = "A client is on her way…"
		P.WAITING:
			customer.visible = true
			status.text = "01  /  Your client is waiting. Seat her at jewelry."
		P.MOVING_TO_JEWELRY: status.text = "02  /  Escorting client to the jewelry station."
		P.STYLING: status.text = "03  /  Select the requested piece." if shift.wrong_choices == 0 else "Not quite. She wants a sculptural cuff."
		P.MOVING_TO_CHECKOUT: status.text = "04  /  The client loves her selection."
		P.CHECKOUT: status.text = "05  /  Collect payment at the counter."
		P.LEAVING: status.text = "06  /  A satisfied client is leaving."
		P.COMPLETE:
			status.text = "SHIFT COMPLETE  /  Beautifully styled."
			result.text = "%s  %d/3" % ["★".repeat(shift.stars()), shift.stars()]
			customer.visible = false
		P.FAILED:
			status.text = "SHIFT ENDED  /  Restart to try again."
			if travel and travel.is_valid(): travel.kill()
	if last_phase != shift.phase:
		last_phase = shift.phase

func toggle_pause() -> void:
	paused = not paused
	if travel and travel.is_valid():
		if paused: travel.pause()
		else: travel.play()
	refresh()

func seat_customer() -> void:
	if shift.seat_customer(): move_pair(Vector2(544, 258), Vector2(640, 264))

func choose_jewelry(item: String) -> void:
	if shift.select_jewelry(item): move_pair(Vector2(970, 335), Vector2(1065, 340))
	refresh()

func collect_payment() -> void:
	if shift.checkout(): move_pair(Vector2(30, 375), Vector2(625, 440))

func move_pair(client_at: Vector2, stylist_at: Vector2) -> void:
	if travel and travel.is_valid(): travel.kill()
	travel = create_tween().set_parallel(true)
	travel.tween_property(customer, "position", client_at, 1.15).set_trans(Tween.TRANS_SINE)
	travel.tween_property(stylist, "position", stylist_at, 1.15).set_trans(Tween.TRANS_SINE)
	travel.finished.connect(func():
		shift.arrived_at_station()
		refresh()
	)
	refresh()
