extends CanvasLayer

@export var combo_window := 1.6
@onready var optics = $"../Optics"
var counter := 0
var timeout := 0.0
var energy := ProgressBar.new()
var count := Label.new()
var slots: Array[Label] = []

func _ready() -> void:
	$Panel.offset_bottom = 137
	add_child(energy)
	energy.position = Vector2(32,71)
	energy.show_percentage = false
	energy.max_value = optics.energy_max
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("58dfff")
	energy.add_theme_stylebox_override("fill",fill)
	energy.add_theme_stylebox_override("background",$Bar.get_theme_stylebox("background"))
	energy.size = Vector2(176,8)
	for i in 3:
		var label := Label.new()
		add_child(label)
		label.position = Vector2(28 + 61*i,85)
		label.size = Vector2(58,49)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size",14)
		slots.append(label)
		# Use geometry because the Web fallback font lacks symbol glyphs.
		var icon := Control.new()
		icon.position = label.position + Vector2(35,12)
		add_child(icon)
		icon.draw.connect(_draw_icon.bind(icon,i))
	add_child(count)
	count.position = Vector2(30,142)
	count.add_theme_font_size_override("font_size",22)
	count.add_theme_color_override("font_color", Color("ffcf61"))
	count.add_theme_constant_override("outline_size",5)
	$"../Melee".hit.connect(record)
	optics.hit.connect(record)
	$"../Health".died.connect(reset)

func reset() -> void:
	counter = 0
	count.text = ""

func _process(delta: float) -> void:
	timeout -= delta
	if timeout <= 0 and counter:
		reset()
	energy.value = optics.energy
	_slot(0, "Q      ", optics.quick_left)
	_slot(1, "E      ", 0, "%d%%" % roundi(energy.ratio * 100))
	_slot(2, "R      ", optics.ultimate_left)

func _slot(index: int, title: String, left: float, ready_text := "Ready") -> void:
	slots[index].text = title + "\n" + ("%.1fs" % left if left > 0 else ready_text)
	slots[index].modulate = Color("ff9991") if left > 0 else Color("d3f6ff")

func record(target: HealthComponent, amount: int) -> void:
	counter += 1
	timeout = combo_window
	count.text = "%d HIT%s" % [counter, "S" if counter > 1 else ""]
	var number := Label3D.new()
	get_parent().add_child(number)
	number.top_level = true
	number.global_position = target.global_position + Vector3.UP * 1.43
	number.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	number.no_depth_test = true
	number.pixel_size = 0.009
	number.font_size = 38
	number.text = str(amount)
	number.modulate = Color("ffdf91") if amount <= 20 else Color("ff705f")
	var tween := number.create_tween().set_parallel()
	tween.tween_property(number,"position:y",number.position.y + 1.2,0.57)
	tween.tween_property(number,"modulate:a",0.0,0.28).set_delay(0.29)
	tween.chain().tween_callback(number.queue_free)

func _draw_icon(icon: Control, index: int) -> void:
	var red := Color("ff686b")
	match index:
		0:
			icon.draw_colored_polygon(PackedVector2Array([Vector2(-7,-1),Vector2(1,-1),
				Vector2(1,-5),Vector2(8,0),Vector2(1,5),Vector2(1,1),Vector2(-7,1)]),red)
		1:
			for y in [-4,0,4]:
				icon.draw_line(Vector2(-6,y),Vector2(7,y),red,2)
		2:
			icon.draw_colored_polygon(PackedVector2Array([Vector2(-7,0),Vector2(0,-6),
				Vector2(7,0),Vector2(0,6)]),red)
			icon.draw_circle(Vector2.ZERO,2,Color.WHITE)
