extends Node2D

const LANES := 4
const MARGIN := 60.0
const CAR := Vector2(90, 160)
const SAVE := "user://save.cfg"
const COLORS := [Color("d7263d"), Color("f4f1de"), Color("2e86ab"), Color("6a4c93"), Color("3a3a3a")]

var screen := Vector2(720, 1280)
var player_x := 360.0
var target_x := 360.0
var cars: Array[Dictionary] = []
var coins: Array[Vector2] = []
var speed := 600.0
var distance := 0.0
var bonus := 0
var coin_count := 0
var best := 0
var gap := 0.0
var road_off := 0.0
var flash := 0.0
var over := false
var over_time := 0.0
var box := StyleBoxFlat.new()

func _ready() -> void:
	randomize()
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		best = cfg.get_value("game", "best", 0)
	reset()

func reset() -> void:
	screen = get_viewport_rect().size
	player_x = screen.x / 2
	target_x = player_x
	cars.clear()
	coins.clear()
	speed = 600.0
	distance = 0.0
	bonus = 0
	coin_count = 0
	gap = 0.0
	flash = 0.0
	over = false

func lane_width() -> float:
	return (screen.x - MARGIN * 2) / LANES

func lane_x(i: int) -> float:
	return MARGIN + lane_width() * (i + 0.5)

func score() -> int:
	return int(distance / 100) + bonus + coin_count * 20

func player_pos() -> Vector2:
	return Vector2(player_x, screen.y - 260)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenDrag and not over:
		target_x = clampf(target_x + event.relative.x * 1.4, MARGIN + CAR.x / 2, screen.x - MARGIN - CAR.x / 2)
	elif event is InputEventScreenTouch and event.pressed and over and over_time > 0.7:
		reset()

func _process(delta: float) -> void:
	screen = get_viewport_rect().size
	if over:
		over_time += delta
	else:
		update_game(delta)
	queue_redraw()

func update_game(delta: float) -> void:
	speed = minf(speed + delta * 9.0, 1400.0)
	var move := speed * 0.7 * delta
	distance += speed * delta
	road_off = fmod(road_off + speed * delta, 120.0)
	flash = maxf(flash - delta, 0.0)
	player_x = lerpf(player_x, target_x, minf(delta * 14.0, 1.0))

	gap -= move
	if gap <= 0:
		var lane := randi() % LANES
		cars.append({"pos": Vector2(lane_x(lane), -200), "color": COLORS.pick_random(), "passed": false})
		if randf() < 0.5:
			var other := (lane + 1 + randi() % (LANES - 1)) % LANES
			coins.append(Vector2(lane_x(other), -200))
		gap = randf_range(300, 450)

	var me := Rect2(player_pos() - CAR / 2, CAR).grow(-10)
	for c in cars:
		c.pos.y += move
		if me.intersects(Rect2(c.pos - CAR / 2, CAR).grow(-6)):
			crash()
			return
		if not c.passed and c.pos.y > player_pos().y:
			c.passed = true
			if absf(c.pos.x - player_x) < lane_width() * 0.95:
				bonus += 50
				flash = 0.8
	for i in range(coins.size() - 1, -1, -1):
		coins[i].y += move
		if me.grow(20).has_point(coins[i]):
			coins.remove_at(i)
			coin_count += 1
		elif coins[i].y > screen.y + 100:
			coins.remove_at(i)
	cars = cars.filter(func(c): return c.pos.y < screen.y + 200)

func crash() -> void:
	over = true
	over_time = 0.0
	Input.vibrate_handheld(200)
	if score() > best:
		best = score()
		var cfg := ConfigFile.new()
		cfg.set_value("game", "best", best)
		cfg.save(SAVE)

func rounded(rect: Rect2, color: Color, radius: int) -> void:
	box.bg_color = color
	box.set_corner_radius_all(radius)
	draw_style_box(box, rect)

func draw_car(p: Vector2, color: Color) -> void:
	var o := p - CAR / 2
	rounded(Rect2(o + Vector2(8, 12), CAR), Color(0, 0, 0, 0.3), 24)
	for w in [Vector2(-6, 22), Vector2(78, 22), Vector2(-6, 106), Vector2(78, 106)]:
		rounded(Rect2(o + w, Vector2(18, 34)), Color("111111"), 6)
	rounded(Rect2(o, CAR), color, 24)
	rounded(Rect2(o + Vector2(12, 40), Vector2(66, 34)), Color("1b2a3a"), 10)
	rounded(Rect2(o + Vector2(14, 112), Vector2(62, 24)), Color("1b2a3a"), 8)
	for x in [12, 58]:
		rounded(Rect2(o + Vector2(x, 4), Vector2(20, 10)), Color("fff3b0"), 4)
		rounded(Rect2(o + Vector2(x, 148), Vector2(20, 8)), Color("ff3b30"), 3)

func text(t: String, y: float, font_size: int, color := Color.WHITE) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, Vector2(0, y), t, HORIZONTAL_ALIGNMENT_CENTER, screen.x, font_size, 10, Color.BLACK)
	draw_string(font, Vector2(0, y), t, HORIZONTAL_ALIGNMENT_CENTER, screen.x, font_size, color)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, screen), Color("d9a35b"))
	draw_rect(Rect2(MARGIN, 0, screen.x - MARGIN * 2, screen.y), Color("40434e"))
	for x in [MARGIN, screen.x - MARGIN - 8]:
		draw_rect(Rect2(x, 0, 8, screen.y), Color.WHITE)
	for i in range(1, LANES):
		var y := road_off - 120.0
		while y < screen.y:
			draw_rect(Rect2(MARGIN + lane_width() * i - 3, y, 6, 60), Color(1, 1, 1, 0.7))
			y += 120.0
	for p in coins:
		draw_circle(p, 26, Color("b8860b"))
		draw_circle(p, 19, Color("ffd23f"))
	for c in cars:
		draw_car(c.pos, c.color)
	draw_car(player_pos(), Color("1fab89"))

	text("امتیاز: %d" % score(), 90, 48)
	text("سکه: %d    رکورد: %d" % [coin_count, best], 145, 30)
	if flash > 0:
		text("لایی! +۵۰", 260, 56, Color("ffd23f"))
	if over:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(0, 0, 0, 0.6))
		text("تصادف کردی!", screen.y * 0.4, 72, Color("ff6b6b"))
		text("امتیاز: %d" % score(), screen.y * 0.5, 48)
		text("برای شروع دوباره لمس کن", screen.y * 0.6, 36)
