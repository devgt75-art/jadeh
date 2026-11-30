extends "res://main.gd"

const ZONES := ["جاده‌ی کویر", "جنگل شمال", "شهر شب"]

var energy := 0.0
var boost := 0.0
var gift := ""
var engine_snd: AudioStreamPlayer
var coin_snd: AudioStreamPlayer
var crash_snd: AudioStreamPlayer

func _ready() -> void:
	super()
	engine_snd = sound(55.0, 1.0, false, 0.12, true)
	coin_snd = sound(1320.0, 0.15, false, 0.2, false)
	crash_snd = sound(0.0, 0.7, true, 0.5, false)
	var cfg := ConfigFile.new()
	cfg.load("user://daily.cfg")
	var today := Time.get_date_string_from_system()
	if cfg.get_value("daily", "date", "") != today:
		cfg.set_value("daily", "date", today)
		cfg.save("user://daily.cfg")
		garage.coins += 100
		garage.save_data()
		gift = "جایزه‌ی امروز: ۱۰۰ سکه!"

# صداها با کد ساخته می‌شن و فایل صوتی لازم نیست
func sound(freq: float, dur: float, noise: bool, vol: float, loop: bool) -> AudioStreamPlayer:
	var rate := 22050
	var n := int(rate * dur)
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		var v := randf_range(-1, 1) if noise else fposmod(i * freq / rate, 1.0) * 2.0 - 1.0
		var fade := 1.0 if loop else 1.0 - float(i) / n
		data.encode_s16(i * 2, int(v * fade * vol * 32767))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = rate
	s.data = data
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = n
	var player := AudioStreamPlayer.new()
	player.stream = s
	add_child(player)
	return player

func reset() -> void:
	super()
	energy = 0.0
	boost = 0.0

func zone() -> int:
	return int(distance / 20000) % 3

func nitro_pos() -> Vector2:
	return Vector2(screen.x - 105, screen.y - 95)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and not in_menu and not over:
		if energy >= 1.0 and event.position.distance_to(nitro_pos()) < 90:
			energy = 0.0
			boost = 4.0
			return
	super(event)

func _process(delta: float) -> void:
	super(delta)
	if in_menu or over:
		engine_snd.stop()
	else:
		if not engine_snd.playing:
			engine_snd.play()
		engine_snd.pitch_scale = speed / 600.0 * (1.4 if boost > 0 else 1.0)

func update_game(delta: float) -> void:
	var old_coins := coin_count
	var old_bonus := bonus
	var step := delta
	if boost > 0:
		boost -= delta
		step = delta * 1.5
		# موقع نیترو ماشین‌های جلو پرت می‌شن
		for i in range(cars.size() - 1, -1, -1):
			var p: Vector2 = cars[i].pos
			if absf(p.x - player_x) < 100 and p.y > player_pos().y - 330 and p.y < player_pos().y + 200:
				for k in 20:
					puff(p, Vector2.from_angle(randf() * TAU) * 350, Color("ffba08"), 12, 0.5)
				cars.remove_at(i)
		puff(player_pos() + Vector2(0, 100), Vector2(randf_range(-60, 60), 600), Color("4cc9f0"), 16, 0.3)
	super.update_game(step)
	if coin_count > old_coins:
		coin_snd.play()
	if boost <= 0:
		energy = minf(energy + delta / 20.0 + (coin_count - old_coins) * 0.08 + (bonus - old_bonus) * 0.002, 1.0)

func crash() -> void:
	super()
	crash_snd.play()

func draw_world(z: int) -> void:
	if z == 0:
		Art.road(self, screen, MARGIN, LANES, distance)
		Art.scenery(self, screen, distance)
		return
	var w := screen.x - MARGIN * 2
	draw_rect(Rect2(Vector2.ZERO, screen), Color("2d6a4f") if z == 1 else Color("0b1020"))
	draw_rect(Rect2(MARGIN, 0, w, screen.y), Color("454a52") if z == 1 else Color("1c1f2b"))
	var y := fposmod(distance, 120.0) - 120.0
	while y < screen.y:
		for i in range(1, LANES):
			draw_rect(Rect2(MARGIN + lane_width() * i - 3, y, 6, 60), Color(1, 1, 1, 0.7))
		y += 120.0
	var count := int(screen.y / 160.0) + 3
	for i in count:
		var sy := fposmod(distance + i * 160.0, count * 160.0) - 160.0
		for x: float in [27.0, screen.x - 27.0]:
			if z == 1:
				draw_circle(Vector2(x + 6, sy + 10), 34, Color(0, 0, 0, 0.25))
				draw_circle(Vector2(x, sy), 34, Color("1b4332"))
				draw_circle(Vector2(x - 8, sy - 8), 20, Color("40916c"))
				draw_circle(Vector2(x, sy + 70), 22, Color("52b788"))
			else:
				Art.rounded(self, Rect2(x - 26, sy, 52, 135), Color("232946"), 6)
				for k in 8:
					var lit := (i + k) % 3 != 0
					draw_rect(Rect2(x - 18 + (k % 2) * 22, sy + 12 + (k / 2) * 30, 14, 16), Color("ffd166") if lit else Color("3d4466"))
				draw_circle(Vector2(MARGIN if x < 100 else screen.x - MARGIN, sy + 150), 16, Color(1, 0.85, 0.4, 0.5))

func _draw() -> void:
	var z := zone()
	draw_world(z)
	if in_menu:
		garage.draw_page(self, screen)
		if garage.page == "menu":
			text(gift, screen.y - 90, 34, Color("ffd23f"))
		return
	for p in coins:
		Art.coin(self, p, time)
	for c in cars:
		Art.car(self, c.pos, c.color, c.kind, z == 2)
	Art.car(self, player_pos(), garage.color(), 0, true)
	for q in parts:
		var col: Color = q.color
		col.a *= q.life / q.full
		draw_circle(q.pos, q.r, col)

	Art.rounded(self, Rect2(90, 40, screen.x - 180, 160), Color(0, 0, 0, 0.5), 30)
	text("امتیاز: %d" % score(), 100, 48)
	text("سکه: %d    رکورد: %d" % [coin_count, garage.best], 145, 28)
	text(ZONES[z], 183, 26, Color("7bdff2"))
	if flash > 0:
		text("لایی! +۵۰", 290, 60, Color("ffd23f"))
	var n := nitro_pos()
	draw_circle(n, 75, Color("0077b6") if energy >= 1.0 else Color(0, 0, 0, 0.5))
	draw_arc(n, 68, -PI / 2, -PI / 2 + TAU * energy, 40, Color("4cc9f0"), 10)
	garage.label(self, "نیترو", n, 32)
	if over and over_time > 0.5:
		draw_rect(Rect2(Vector2.ZERO, screen), Color(0, 0, 0, 0.7))
		text("تصادف کردی!", screen.y * 0.32, 72, Color("ff6b6b"))
		text("امتیاز: %d" % score(), screen.y * 0.42, 48)
		text("سکه‌ی این دور: %d" % coin_count, screen.y * 0.50, 36, Color("ffd23f"))
		garage.buttons.clear()
		garage.button(self, "again", "دوباره", again_rect(), Color("e63946"))
		garage.button(self, "menu", "منو و گاراژ", menu_rect(), Color("2e86ab"))
