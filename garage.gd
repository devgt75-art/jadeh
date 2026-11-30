extends RefCounted

const Art := preload("res://art.gd")
const SAVE := "user://save.cfg"
const MAX_LEVEL := 5
const CARS := [
	{"name": "سبز تیزرو", "price": 0, "color": Color("1fab89"), "handling": 10.0},
	{"name": "شعله", "price": 150, "color": Color("e63946"), "handling": 12.0},
	{"name": "صاعقه", "price": 400, "color": Color("ffbe0b"), "handling": 14.0},
	{"name": "پلنگ", "price": 800, "color": Color("8338ec"), "handling": 16.0},
	{"name": "سیمرغ", "price": 1500, "color": Color("111827"), "handling": 18.0},
]

var coins := 0
var best := 0
var owned: Array = [0]
var selected := 0
var engine := 0
var steering := 0
var page := "menu"
var view := 0
var buttons: Array[Dictionary] = []

func load_data() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) != OK:
		return
	coins = cfg.get_value("game", "coins", 0)
	best = cfg.get_value("game", "best", 0)
	owned = cfg.get_value("game", "owned", [0])
	selected = cfg.get_value("game", "selected", 0)
	engine = cfg.get_value("game", "engine", 0)
	steering = cfg.get_value("game", "steering", 0)

func save_data() -> void:
	var cfg := ConfigFile.new()
	var data := {"coins": coins, "best": best, "owned": owned, "selected": selected, "engine": engine, "steering": steering}
	for key: String in data:
		cfg.set_value("game", key, data[key])
	cfg.save(SAVE)

func color() -> Color:
	return CARS[selected].color

func handling() -> float:
	return CARS[selected].handling + steering * 2.0

func start_speed() -> float:
	return 600.0 + engine * 50.0

func multiplier() -> float:
	return 1.0 + selected * 0.25 + engine * 0.1

func finish_run(score: int, run_coins: int) -> void:
	coins += run_coins
	best = maxi(best, score)
	save_data()

func upgrade_price(level: int) -> int:
	return 100 * (level + 1)

func label(c: CanvasItem, t: String, center: Vector2, size: int, col := Color.WHITE) -> void:
	var font := ThemeDB.fallback_font
	var p := center + Vector2(-340, size * 0.35)
	c.draw_string_outline(font, p, t, HORIZONTAL_ALIGNMENT_CENTER, 680, size, 8, Color.BLACK)
	c.draw_string(font, p, t, HORIZONTAL_ALIGNMENT_CENTER, 680, size, col)

func button(c: CanvasItem, id: String, t: String, r: Rect2, col: Color) -> void:
	Art.rounded(c, Rect2(r.position + Vector2(0, 8), r.size), col.darkened(0.5), 28)
	Art.rounded(c, r, col, 28)
	label(c, t, r.get_center(), 34)
	buttons.append({"id": id, "rect": r})

func preview(c: CanvasItem, p: Vector2, col: Color) -> void:
	c.draw_set_transform(p, 0, Vector2(1.6, 1.6))
	Art.car(c, Vector2.ZERO, col, 0)
	c.draw_set_transform(Vector2.ZERO)

func draw_page(c: CanvasItem, screen: Vector2) -> void:
	buttons.clear()
	var mid := screen.x / 2
	c.draw_rect(Rect2(Vector2.ZERO, screen), Color(0.03, 0.05, 0.12, 0.82))
	label(c, "سکه: %d" % coins, Vector2(mid, 170), 36, Color("ffd23f"))
	if page == "menu":
		label(c, "جاده", Vector2(mid, 90), 90)
		preview(c, Vector2(mid, 430), color())
		label(c, "رکورد: %d" % best, Vector2(mid, 640), 38)
		button(c, "play", "شروع بازی", Rect2(mid - 220, 730, 440, 110), Color("e63946"))
		button(c, "garage", "گاراژ", Rect2(mid - 220, 880, 440, 110), Color("2e86ab"))
		return

	var car: Dictionary = CARS[view]
	label(c, "گاراژ", Vector2(mid, 90), 60)
	preview(c, Vector2(mid, 400), car.color)
	button(c, "prev", "قبلی", Rect2(40, 350, 150, 90), Color("495057"))
	button(c, "next", "بعدی", Rect2(screen.x - 190, 350, 150, 90), Color("495057"))
	label(c, car.name, Vector2(mid, 575), 44)
	label(c, "ضریب امتیاز: %.2f" % (1.0 + view * 0.25), Vector2(mid, 625), 28)
	var t: String = "خرید: %d سکه" % car.price
	if view == selected:
		t = "انتخاب شده ✓"
	elif owned.has(view):
		t = "انتخاب"
	button(c, "buy", t, Rect2(mid - 220, 670, 440, 95), Color("2a9d8f"))
	var e := "پر شد" if engine >= MAX_LEVEL else "%d سکه" % upgrade_price(engine)
	var s := "پر شد" if steering >= MAX_LEVEL else "%d سکه" % upgrade_price(steering)
	button(c, "engine", "موتور %d/5 — %s" % [engine, e], Rect2(mid - 270, 800, 540, 95), Color("f77f00"))
	button(c, "steering", "فرمان %d/5 — %s" % [steering, s], Rect2(mid - 270, 925, 540, 95), Color("6a4c93"))
	button(c, "back", "بازگشت", Rect2(mid - 150, 1080, 300, 90), Color("495057"))

# اگه بازی باید شروع بشه، true برمی‌گردونه
func tap(p: Vector2) -> bool:
	for b in buttons:
		if not b.rect.has_point(p):
			continue
		match b.id:
			"play":
				return true
			"garage":
				page = "garage"
				view = selected
			"back":
				page = "menu"
			"prev":
				view = posmod(view - 1, CARS.size())
			"next":
				view = posmod(view + 1, CARS.size())
			"buy":
				if owned.has(view):
					selected = view
				elif coins >= CARS[view].price:
					coins -= CARS[view].price
					owned.append(view)
					selected = view
			"engine":
				if engine < MAX_LEVEL and coins >= upgrade_price(engine):
					coins -= upgrade_price(engine)
					engine += 1
			"steering":
				if steering < MAX_LEVEL and coins >= upgrade_price(steering):
					coins -= upgrade_price(steering)
					steering += 1
		save_data()
		break
	return false
