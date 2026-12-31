extends Control

const Shift = preload("res://systems/shift.gd")
const UI = preload("res://ui/atelier_theme.gd")
const Actor = preload("res://characters/actor.gd")
const Feedback = preload("res://systems/feedback.gd")
const P = Shift.Phase
const CONFIG_PATH = "res://levels/atelier_01.json"
const ENTRY = Vector2(80, 360)
const WAIT = Vector2(234, 448)
const JEWEL = Vector2(654, 539)
const CASH = Vector2(1070, 446)
const HOME = Vector2(1168, 439)
const STYLIST_JEWEL = Vector2(763, 535)
const JEWEL_ZONE = Rect2(510, 344, 300, 246)
const FLOOR_ZONE = Rect2(15, 85, 1250, 525)
const NO_POINTER = -2
const MOUSE_POINTER = -1
const ITEMS = [
	{"id":"silver_cuff","name":"01 / SCULPTURAL CUFF","detail":"Brushed silver"},
	{"id":"chain","name":"02 / FINE CHAIN","detail":"Polished silver"},
	{"id":"ring","name":"03 / SIGNET RING","detail":"Solid silver"}
]

var shift: Shift
var started := false
var paused := false
var arrival_pending := false
var drag_pointer: int = NO_POINTER
var drag_offset := Vector2.ZERO
var drag_origin := Vector2.ZERO
var station_press: int = NO_POINTER
var drop_highlight: Panel
var last_phase := -1
var travel: Tween
var customer: Actor
var stylist: Actor
var world: Node2D
var hud: Control
var overlay: Control
var dialog: Control
var clock: Label
var money: Label
var stars_label: Label
var status: Label
var step_label: Label
var patience_bar: ProgressBar
var patience_label: Label
var request: Panel
var request_label: Label
var jewel_button: Button
var cash_button: Button
var pause_button: Button
var wrong_label: Label
var result_title: Label
var result_detail: Label
var result_stars: Label
var intro: Control
var results: Control
var pause_layer: Control
var sound_button: Button
var sound: AudioStreamPlayer
var muted := false
var audio: Dictionary = {}

func _ready() -> void:
	build_world()
	build_hud()
	build_overlays()
	sound = AudioStreamPlayer.new()
	add_child(sound)
	audio = {"tap":Feedback.chime([520.0],0.10),"good":Feedback.chime([523.25,659.25,783.99],0.24),"wrong":Feedback.chime([196.0,220.0],0.19),"cash":Feedback.chime([880.0,1174.66],0.35)}
	reset_shift(false)

func build_world() -> void:
	world = Node2D.new()
	add_child(world)
	UI.picture(world,"res://assets/atelier.svg",Rect2(0,0,1280,720))
	station("consultation", Rect2(330,246,224,124), "CONSULTATION", Vector2(345,362))
	station("fitting", Rect2(850,151,240,180), "FITTING", Vector2(890,313))
	station("waiting", Rect2(35,294,244,128), "WAITING", Vector2(45,408))
	station("checkout", Rect2(1010,292,240,145), "CHECKOUT", Vector2(1052,425))
	station("jewelry", Rect2(510,344,300,180), "JEWELRY", Vector2(565,512))
	station("finishing", Rect2(927,455,230,130), "FINISHING", Vector2(948,577))
	for p in [Vector2(345,386),Vector2(890,337),Vector2(948,598)]:
		UI.label(world,"LATER / LOCKED",Rect2(p,Vector2(160,18)),12,UI.MUTED)
	stylist = Actor.new()
	world.add_child(stylist)
	stylist.setup("res://assets/stylist.svg")
	customer = Actor.new()
	world.add_child(customer)
	customer.setup("res://assets/customer.svg")
	jewel_button = UI.button(world,"JEWELRY",Rect2(550,548,215,43),start_consultation)
	drop_highlight = UI.panel(world,JEWEL_ZONE,Color(0.84,0.73,0.57,0.09),UI.GOLD)
	drop_highlight.visible = false
	drop_highlight.z_index = 1
	cash_button = UI.button(world,"03  /  COLLECT",Rect2(990,452,210,43),collect_payment)
	request = UI.panel(world,Rect2(0,0,160,50),Color("e2d7c7"),Color("bca27e"))
	UI.picture(request,"res://assets/silver_cuff.svg",Rect2(5,4,42,42))
	request_label = UI.label(request,"SILVER CUFF",Rect2(48,0,108,50),13,UI.DARK)
	request.z_index = 4

func station(id: String, rect: Rect2, title: String, label_at: Vector2) -> void:
	UI.picture(world,"res://assets/stations/" + id + ".svg",rect)
	UI.label(world,title,Rect2(label_at,Vector2(190,22)),16,UI.GOLD)

func build_hud() -> void:
	hud = Control.new()
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud)
	UI.panel(hud,Rect2(-1,-1,1282,78),Color("111115"),Color("5a5046"))
	UI.label(hud,"A T E L I E R   /   R U S H",Rect2(30,9,330,32),26,UI.WHITE)
	UI.label(hud,"P A R I S   /   0 1   /   J E W E L R Y",Rect2(31,44,370,20),12,UI.GOLD)
	UI.label(hud,"TIME",Rect2(478,12,90,16),12,UI.MUTED,true)
	clock = UI.label(hud,"02:00",Rect2(460,28,125,35),28,UI.WHITE,true)
	UI.label(hud,"EARNINGS",Rect2(604,12,130,16),12,UI.MUTED,true)
	money = UI.label(hud,"$0",Rect2(604,28,130,35),28,UI.GOLD,true)
	UI.label(hud,"REPUTATION",Rect2(758,12,170,16),12,UI.MUTED,true)
	stars_label = UI.label(hud,"☆ ☆ ☆",Rect2(758,28,170,35),26,UI.GOLD,true)
	sound_button = UI.button(hud,"SOUND",Rect2(950,19,92,40),toggle_sound)
	pause_button = UI.button(hud,"PAUSE",Rect2(1050,19,100,40),toggle_pause)
	UI.button(hud,"RESTART",Rect2(1158,19,104,40),restart)
	UI.panel(hud,Rect2(-1,621,1282,100),Color("141418"),Color("5a5046"))
	UI.label(hud,"CLIENT / PATIENCE",Rect2(25,635,236,19),12,UI.MUTED)
	patience_bar = ProgressBar.new()
	patience_bar.position = Vector2(25,662)
	patience_bar.size = Vector2(220,10)
	patience_bar.show_percentage = false
	patience_bar.add_theme_stylebox_override("background",UI.box(Color("3a373b")))
	patience_bar.add_theme_stylebox_override("fill",UI.box(UI.GOLD))
	hud.add_child(patience_bar)
	patience_label = UI.label(hud,"—",Rect2(25,679,240,20),13,UI.MUTED)
	step_label = UI.label(hud,"01 / ARRIVAL",Rect2(280,635,600,23),15,UI.GOLD)
	status = UI.label(hud,"",Rect2(280,660,950,35),20,UI.WHITE)
	UI.label(hud,"GOAL  /  $150",Rect2(1100,635,160,20),13,UI.MUTED,true)

func layer() -> Control:
	var l := Control.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l

func modal(parent: Control, rect: Rect2) -> Panel:
	var shade := ColorRect.new()
	shade.color = Color(0.035,0.035,0.045,0.73)
	shade.size = Vector2(1280,720)
	parent.add_child(shade)
	return UI.panel(parent,rect,Color("1e1d23"),Color("9b8568"))

func build_overlays() -> void:
	overlay = layer()
	intro = Control.new()
	intro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(intro)
	var welcome := modal(intro,Rect2(340,154,600,411))
	UI.label(welcome,"P A R I S   /   D A Y   0 1",Rect2(25,22,550,26),15,UI.GOLD,true)
	UI.label(welcome,"THE ATELIER",Rect2(25,58,550,62),42,UI.WHITE,true)
	UI.label(welcome,"Your first private jewelry consultation.",Rect2(25,130,550,35),21,UI.MUTED,true)
	UI.picture(welcome,"res://assets/silver_cuff.svg",Rect2(249,169,102,102))
	UI.label(welcome,"Drag the client to Jewelry, then tap the station.",Rect2(25,277,550,30),18,UI.WHITE,true)
	UI.button(welcome,"OPEN THE ATELIER",Rect2(150,333,300,52),begin_shift,true)
	dialog = Control.new()
	dialog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(dialog)
	var consultation := modal(dialog,Rect2(223,142,834,440))
	UI.label(consultation,"PRIVATE CONSULTATION  /  01",Rect2(25,18,780,26),15,UI.GOLD)
	UI.label(consultation,"A finishing touch",Rect2(25,49,780,49),32)
	UI.label(consultation,"“I'd like a sculptural silver cuff, please.”",Rect2(25,100,780,34),20,UI.MUTED)
	for i in range(ITEMS.size()):
		var item: Dictionary = ITEMS[i]
		var x := 25 + i * 264
		var card := UI.panel(consultation,Rect2(x,150,254,218),Color("29282f"),Color("62584e"))
		UI.picture(card,"res://assets/" + str(item["id"]) + ".svg",Rect2(72,8,110,110))
		UI.label(card,str(item["name"]),Rect2(7,116,240,27),16,UI.WHITE,true)
		UI.label(card,str(item["detail"]),Rect2(7,146,240,23),14,UI.MUTED,true)
		UI.button(card,"STYLE THIS PIECE",Rect2(15,174,224,34),choose_jewelry.bind(str(item["id"])),true)
	wrong_label = UI.label(consultation,"Select the piece matching her request.",Rect2(25,381,660,34),17,UI.GOLD)
	UI.button(consultation,"PAUSE",Rect2(695,385,114,36),toggle_pause)
	results = Control.new()
	results.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(results)
	var end := modal(results,Rect2(345,144,590,432))
	UI.label(end,"D A Y   0 1   /   S H I F T   R E P O R T",Rect2(25,23,540,26),14,UI.GOLD,true)
	result_title = UI.label(end,"",Rect2(25,60,540,62),38,UI.WHITE,true)
	result_stars = UI.label(end,"",Rect2(25,132,540,67),48,UI.GOLD,true)
	result_detail = UI.label(end,"",Rect2(25,212,540,105),21,UI.WHITE,true)
	UI.button(end,"PLAY AGAIN",Rect2(145,343,300,54),restart,true)
	pause_layer = Control.new()
	pause_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(pause_layer)
	var hold := modal(pause_layer,Rect2(420,230,440,260))
	UI.label(hold,"INTERMISSION",Rect2(25,32,390,45),28,UI.WHITE,true)
	UI.label(hold,"Your client's patience is paused.",Rect2(25,90,390,30),17,UI.MUTED,true)
	UI.button(hold,"RESUME",Rect2(100,145,240,48),toggle_pause,true)
	UI.button(hold,"RESTART SHIFT",Rect2(100,200,240,40),restart)

func reset_shift(run_now: bool) -> void:
	if travel and travel.is_valid(): travel.kill()
	var settings = JSON.parse_string(FileAccess.get_file_as_string(CONFIG_PATH))
	assert(settings is Dictionary,"Invalid level configuration")
	shift = Shift.new(settings)
	started = run_now
	paused = false
	arrival_pending = false
	drag_pointer = NO_POINTER
	station_press = NO_POINTER
	customer.z_index = 0
	last_phase = -1
	customer.position = ENTRY
	stylist.position = HOME
	customer.visible = false
	customer.stop()
	stylist.stop()
	customer.suspended = false
	stylist.suspended = false
	refresh()

func begin_shift() -> void:
	started = true
	play_feedback("tap")
	refresh()

func restart() -> void:
	reset_shift(true)

func _process(delta: float) -> void:
	if shift == null: return
	if started and not paused:
		shift.tick(delta)
		if shift.phase == P.WAITING and last_phase == P.ARRIVING:
			arrival_pending = true
			customer.visible = true
			move_customer_to_wait()
	refresh()

func move_customer_to_wait() -> void:
	customer.walk_toward(WAIT)
	travel = create_tween()
	travel.tween_property(customer,"position",WAIT,1.15)
	travel.finished.connect(func():
		customer.stop()
		arrival_pending = false
		refresh()
	)

# Pointer events are consumed only for active customer drags or station taps.
# Native touch is handled directly; ignore its synthesized mouse duplicate.
func _input(event: InputEvent) -> void:
	if shift == null or not started or paused:
		return
	if event is InputEventMouseButton:
		if event.device == InputEvent.DEVICE_ID_EMULATION or event.button_index != MOUSE_BUTTON_LEFT:
			return
		handle_pointer_button(MOUSE_POINTER, event.position, event.pressed)
	elif event is InputEventMouseMotion:
		if event.device != InputEvent.DEVICE_ID_EMULATION:
			handle_pointer_motion(MOUSE_POINTER, event.position)
	elif event is InputEventScreenTouch:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		if event.canceled:
			if drag_pointer == event.index: cancel_customer_drag()
			if station_press == event.index: station_press = NO_POINTER
			return
		handle_pointer_button(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		if event.device != InputEvent.DEVICE_ID_EMULATION:
			handle_pointer_motion(event.index, event.position)

func world_pointer(viewport_position: Vector2) -> Vector2:
	return world.get_global_transform_with_canvas().affine_inverse() * viewport_position

func handle_pointer_button(pointer: int, viewport_position: Vector2, pressed: bool) -> void:
	var point := world_pointer(viewport_position)
	if pressed:
		if drag_pointer != NO_POINTER or station_press != NO_POINTER:
			return
		if begin_customer_drag(point, pointer):
			get_viewport().set_input_as_handled()
		elif shift.phase == P.WAITING_AT_JEWELRY and JEWEL_ZONE.has_point(point):
			station_press = pointer
			get_viewport().set_input_as_handled()
	elif drag_pointer == pointer:
		end_customer_drag(point)
		get_viewport().set_input_as_handled()
	elif station_press == pointer:
		station_press = NO_POINTER
		if JEWEL_ZONE.has_point(point): start_consultation()
		get_viewport().set_input_as_handled()

func handle_pointer_motion(pointer: int, viewport_position: Vector2) -> void:
	if drag_pointer == pointer:
		move_customer_drag(world_pointer(viewport_position))
		get_viewport().set_input_as_handled()

func begin_customer_drag(point: Vector2, pointer: int = MOUSE_POINTER) -> bool:
	if not started or paused or arrival_pending or shift.phase != P.WAITING or not customer.visible or drag_pointer != NO_POINTER:
		return false
	var hitbox := Rect2(customer.position + Vector2(-51,-160),Vector2(102,170))
	if not hitbox.has_point(point) and not request.get_rect().has_point(point):
		return false
	drag_pointer = pointer
	drag_origin = customer.position
	drag_offset = customer.position - point
	customer.stop()
	customer.z_index = 3
	play_feedback("tap")
	refresh()
	return true

func move_customer_drag(point: Vector2) -> void:
	if drag_pointer == NO_POINTER: return
	var target := point + drag_offset
	customer.position = target.clamp(FLOOR_ZONE.position,FLOOR_ZONE.end)
	drop_highlight.modulate = Color.WHITE if JEWEL_ZONE.has_point(point) else Color(1,1,1,0.55)

func end_customer_drag(point: Vector2) -> void:
	if drag_pointer == NO_POINTER: return
	if not paused and JEWEL_ZONE.has_point(point) and shift.seat_customer():
		drag_pointer = NO_POINTER
		customer.z_index = 0
		play_feedback("tap")
		move_actor(customer,JEWEL,true)
	else:
		cancel_customer_drag()
	refresh()

func cancel_customer_drag() -> void:
	if drag_pointer == NO_POINTER: return
	drag_pointer = NO_POINTER
	customer.position = drag_origin
	customer.z_index = 0
	customer.stop()
	refresh()

func start_consultation() -> void:
	if not started or paused: return
	if shift.start_consultation():
		play_feedback("tap")
		move_actor(stylist,STYLIST_JEWEL,true)

func move_actor(actor: Actor, destination: Vector2, advance_phase: bool) -> void:
	if travel and travel.is_valid(): travel.kill()
	actor.walk_toward(destination)
	travel = create_tween()
	var duration := clampf(actor.position.distance_to(destination)/355.0,0.15,2.5)
	travel.tween_property(actor,"position",destination,duration)
	travel.finished.connect(func():
		actor.stop()
		if advance_phase: shift.arrived_at_station()
		refresh()
	)
	refresh()

func choose_jewelry(id: String) -> void:
	if paused or shift.phase != P.STYLING: return
	if shift.select_jewelry(id):
		play_feedback("good")
		move_pair(CASH,HOME)
	else:
		play_feedback("wrong")
	refresh()

func collect_payment() -> void:
	if paused: return
	if shift.checkout():
		play_feedback("cash")
		move_actor(customer,ENTRY,true)

func move_pair(client_at: Vector2, stylist_at: Vector2) -> void:
	if travel and travel.is_valid(): travel.kill()
	customer.walk_toward(client_at)
	stylist.walk_toward(stylist_at)
	travel = create_tween().set_parallel(true)
	var client_time := clampf(customer.position.distance_to(client_at) / 355.0,0.6,2.5)
	var stylist_time := clampf(stylist.position.distance_to(stylist_at) / 355.0,0.6,2.5)
	travel.tween_property(customer,"position",client_at,client_time)
	travel.tween_property(stylist,"position",stylist_at,stylist_time)
	travel.finished.connect(func():
		customer.stop()
		stylist.stop()
		shift.arrived_at_station()
		refresh()
	)
	refresh()

func toggle_pause() -> void:
	if not started or shift.phase in [P.COMPLETE,P.FAILED]: return
	if drag_pointer != NO_POINTER: cancel_customer_drag()
	station_press = NO_POINTER
	paused = not paused
	if travel and travel.is_valid():
		if paused: travel.pause()
		else: travel.play()
	customer.suspended = paused
	stylist.suspended = paused
	refresh()

func toggle_sound() -> void:
	muted = not muted
	if muted: sound.stop()
	sound_button.text = "MUTED" if muted else "SOUND"

func play_feedback(id: String) -> void:
	if muted: return
	sound.stream = audio[id]
	sound.play()

func refresh() -> void:
	var phase := shift.phase
	var remaining := maxi(0,ceili(float(shift.config.get("duration",120))-shift.elapsed))
	clock.text = "%02d:%02d" % [floori(float(remaining)/60.0),remaining%60]
	money.text = "$%d" % shift.earnings
	stars_label.text = "★ ".repeat(shift.stars()) + "☆ ".repeat(3-shift.stars())
	patience_bar.max_value = 1.0
	patience_bar.value = shift.patience_ratio()
	patience_bar.modulate = Color("e6a08c") if shift.patience_ratio() < 0.30 else Color.WHITE
	patience_label.text = "%d%% remaining" % roundi(shift.patience_ratio()*100.0) if customer.visible else "Awaiting first client"
	var interactive := started and not paused
	jewel_button.disabled = not interactive or phase != P.WAITING_AT_JEWELRY
	jewel_button.text = "DROP CLIENT HERE" if drag_pointer != NO_POINTER else ("START STYLING" if phase == P.WAITING_AT_JEWELRY else "JEWELRY")
	drop_highlight.visible = interactive and drag_pointer != NO_POINTER
	cash_button.disabled = not interactive or phase != P.CHECKOUT
	pause_button.disabled = not interactive or phase in [P.COMPLETE,P.FAILED]
	request.visible = interactive and phase in [P.WAITING,P.WAITING_AT_JEWELRY] and not arrival_pending and drag_pointer == NO_POINTER
	request.position = customer.position + Vector2(-75,-197)
	intro.visible = not started
	dialog.visible = interactive and phase == P.STYLING
	results.visible = started and phase in [P.COMPLETE,P.FAILED]
	pause_layer.visible = paused
	wrong_label.text = "Not quite. A cuff, not a ring or chain. −5 patience." if shift.wrong_choices > 0 else "Select the piece matching her request."
	match phase:
		P.ARRIVING:
			step_label.text = "01 / ARRIVAL"
			status.text = "Your first private client is on her way."
		P.WAITING:
			step_label.text = "02 / WELCOME"
			status.text = "Drop her on the jewelry station." if drag_pointer != NO_POINTER else "Drag your client to the jewelry station."
		P.MOVING_TO_JEWELRY:
			step_label.text = "03 / SEATING"
			status.text = "Your client is taking her place."
		P.WAITING_AT_JEWELRY:
			step_label.text = "04 / READY FOR STYLING"
			status.text = "Tap the jewelry station to send your stylist."
		P.STYLIST_APPROACHING:
			step_label.text = "04 / CONSULTATION"
			status.text = "Your stylist is on the way."
		P.STYLING:
			step_label.text = "03 / CONSULTATION"
			status.text = "Find the piece she requested."
		P.MOVING_TO_CHECKOUT:
			step_label.text = "04 / APPROVAL"
			status.text = "She loves it. Take her to checkout."
		P.CHECKOUT:
			step_label.text = "05 / CHECKOUT"
			status.text = "Collect payment and her patience-based tip."
		P.LEAVING:
			step_label.text = "06 / FAREWELL"
			status.text = "A satisfied client. Beautifully styled."
		P.COMPLETE:
			customer.visible = false
			step_label.text = "SHIFT COMPLETE"
			status.text = "Your first consultation is complete."
		P.FAILED:
			step_label.text = "SHIFT CLOSED"
			status.text = "The client ran out of patience or time."
			if drag_pointer != NO_POINTER:
				drag_pointer = NO_POINTER
				customer.position = drag_origin
				customer.z_index = 0
				drop_highlight.visible = false
			station_press = NO_POINTER
			if travel and travel.is_valid(): travel.kill()
			customer.stop()
			stylist.stop()
	if results.visible:
		result_title.text = "BEAUTIFULLY STYLED" if phase == P.COMPLETE else "ANOTHER DAY"
		result_stars.text = stars_label.text
		result_detail.text = "Revenue   $%d\nTip   $%d\nClients served   1 / 1" % [shift.earnings,shift.tip()] if phase == P.COMPLETE else "No sale completed.\nTry again to earn your first three stars."
	last_phase = phase
