extends Node2D

const Art := preload("res://art.gd")
const LANES := 4
const MARGIN := 60.0
const SAVE := "user://save.cfg"
const COLORS := [Color("d7263d"), Color("f4f1de"), Color("2e86ab"), Color("6a4c93"), Color("f77f00")]

var screen := Vector2(720, 1280)
var player_x := 360.0
var target_x := 360.0
var cars: Array[Dictionary] = []
var coins: Array[Vector2] = []
var parts: Array[Dictionary] = []
var speed := 600.0
var distance := 0.0
var bonus := 0
var coin_count := 0
var best := 0
var gap := 0.0
var flash := 0.0
var shake := 0.0
var smoke_t := 0.0
var time := 0.0
var over := false
var over_time := 0.0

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
	parts.clear()
	speed = 600.0
	distance = 0.0
	bonus = 0
	coin_count = 0
	gap = 0.0
	flash = 0.0
	shake = 0.0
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
		target_x = clampf(target_x + event.relative.x * 1.4, MARGIN + 45, screen.x - MARGIN - 45)
	elif event is InputEventScreenTouch and event.pressed and over and over_time > 0.7:
		reset()

func _process(delta: float) -> void:
	screen = get_viewport_rect().size
	time += delta
	if over:
		over_time += delta
	else:
		update_game(delta)
	for q in parts:
		q.pos += q.vel * delta
		q.life -= delta
	parts = parts.filter(func(q): return q.life > 0)
	shake = maxf(shake - delta * 2.0, 0.0)
	position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * shake * 18.0
	queue_redraw()

func puff(p: Vector2, vel: Vector2, color: Color, radius: float, life: float) -> void:
	parts.append({"pos": p, "vel": vel, "color": color, "r": radius, "life": life, "full": life})

func update_game(delta: float) -> void:
	speed = minf(speed + delta * 9.0, 1400.0)
	var move := speed * 0.7 * delta
	distance += speed * delta
	flash = maxf(flash - delta, 0.0)
	var old_x := player_x
	player_x = lerpf(player_x, target_x, minf(delta * 14.0, 1.0))

	smoke_t -= delta
	if smoke_t <= 0:
		smoke_t = 0.04
		puff(player_pos() + Vector2(-22, 88), Vector2(randf_range(-30, 30), speed * 0.35), Color(0.85, 0.85, 0.85, 0.5), 8, 0.35)
		if absf(player_x - old_x) > 6:
			for x in [-38, 38]:
				puff(player_pos() + Vector2(x, 70), Vector2(0, speed * 0.5), Color(1, 1, 1, 0.5), 11, 0.3)

	gap -= move
	if gap <= 0:
		var lane := randi() % LANES
		var r := randf()
		var kind := 0
		if r < 0.15:
			kind = 1
		elif r < 0.27:
			kind = 2
		cars.append({"pos": Vector2(lane_x(lane), -200), "color": COLORS.pick_random(), "kind": kind, "passed": false})
		if randf() < 0.5:
			var other := (lane + 1 + randi() % (LANES - 1)) % LANES
			coins.append(Vector2(lane_x(other), -200))
		gap = Art.size_of(kind).y + randf_range(180, 320)

	var me := Rect2(player_pos() - Art.size_of(0) / 2, Art.size_of(0)).grow(-10)
	for c in cars:
		c.pos.y += move
		var s := Art.size_of(c.kind)
		if me.intersects(Rect2(c.pos - s / 2, s).grow(-6)):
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
			for n in 10:
				puff(coins[i], Vector2.from_angle(n * TAU / 10) * 260, Color("ffd23f"), 7, 0.4)
			coins.remove_at(i)
			coin_count += 1
		elif coins[i].y > screen.y + 100:
			coins.remove_at(i)
	cars = cars.filter(func(c): return c.pos.y < screen.y + 250)

func crash() -> void:
	over = true
	over_time = 0.0
	shake = 1.0
	var p := player_pos() + Vector2(0, -70)
	for i in 60:
		var dir := Vector2.from_angle(randf() * TAU)
		var color: Color = [Color("ffba08"), Color("f25c05"), Color(0.3, 0.3, 0.3)].pick_random()
		puff(p, dir * randf_range(60, 420), color, randf_range(6, 20), randf_range(0.4, 1.2))
	Input.vibrate_handheld(300)
	if score() > best:
		best = score()
		var cfg := ConfigFile.new()
		cfg.set_value("game", "best", best)
		cfg.save(SAVE)

func text(t: String, y: float, font_size: int, color := Color.WHITE) -> void:
	var font := ThemeDB.fallback_font
	draw_string_outline(font, Vector2(0, y), t, HORIZONTAL_ALIGNMENT_CENTER, screen.x, font_size, 10, Color.BLACK)
	draw_string(font, Vector2(0, y), t, HORIZONTAL_ALIGNMENT_CENTER, screen.x, font_size, color)

func _draw() -> void:
	Art.road(self, screen, MARGIN, LANES, distance)
	Art.scenery(self, screen, distance)
	if speed > 850 and not over:
		for i in 12:
			var x := MARGIN + fposmod(i * 137.0, screen.x - MARGIN * 2)
			var y := fposmod(distance * 1.8 + i * 311.0, screen.y)
			draw_line(Vector2(x, y), Vector2(x, y + 90), Color(1, 1, 1, 0.18), 3)
	for p in coins:
		Art.coin(self, p, time)
	for c in cars:
		Art.car(self, c.pos, c.color, c.kind)
	Art.car(self, player_pos(), Color("1fab89"), 0, true)
	for q in parts:
		var col: Color = q.color
		col.a *= q.life / q.full
		draw_circle(q.pos, q.r, col)

	Art.rounded(self, Rect2(90, 40, screen.x - 180, 160), Color(0, 0, 0, 0.5), 30)
	text("امتیاز: %d" % score(), 100, 48)
	text("سکه: %d    رکورد: %d" % [coin_count, best], 145, 28)
	text("سرعت: %d" % int(speed * 0.16), 183, 26, Color("7bdff2"))
	if flash > 0:
		text("لایی! +۵۰", 290, 60, Color("ffd23f"))
	if over and over_time > 0.5:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(0, 0, 0, 0.6))
		text("تصادف کردی!", screen.y * 0.4, 72, Color("ff6b6b"))
		text("امتیاز: %d" % score(), screen.y * 0.5, 48)
		text("برای شروع دوباره لمس کن", screen.y * 0.6, 36)
