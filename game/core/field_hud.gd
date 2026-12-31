extends "res://game/ui/hud.gd"
## The field controls share their touch routing and layout with the HUD.
## Theme the existing controls only. Do not add pointer targets.
func _action_style(active:bool,glyph:=false)->StyleBoxFlat:
	var face:=super._action_style(active,glyph)
	if not glyph: return face
	face.set_corner_radius_all(26)
	face.bg_color=Color("315b38") if active else Color("15342feb")
	face.border_color=GOLD if active else Color("dce7b9d9")
	face.shadow_size=1 if active else 4
	face.shadow_offset=Vector2(0,1 if active else 3)
	face.shadow_color=Color("07241d87")
	return face

const FIELD_FACE=preload("res://assets/fonts/Poppins-Bold.ttf")

func _add_action_glyph(b:Button,key:String)->void:
	super._add_action_glyph(b,key)
	b.add_theme_font_override("font",FIELD_FACE)
	b.add_theme_font_size_override("font_size",21)
	b.add_theme_color_override("icon_normal_color",Color("ffdc86"))
	b.custom_minimum_size=Vector2(maxf(136,ceilf(FIELD_FACE.get_string_size(b.text,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x)+50),clampf(root.size.y*.125,72,88))

var hint_fade:Tween
var hint_job:=""

func _show_hint(text:String)->void:
	hint.text=text
	hint.visible=not text.is_empty()
	hint_row.visible=hint.visible

func _present_coach(data:Dictionary)->void:
	var goal:=str(data.get("objective",""))
	objective.text="Pen the sheep" if goal=="Bring the sheep into the pen" else goal
	# Leave room for the optional clock even with a three-digit flock.
	var count_format:="%d / %d" if data.get("settings",{}).get("timer",false) else "%d / %d sheep"
	count_label.text=count_format % [int(data.get("count",0)),int(data.get("total",0))]
	var job:=str(data.get("job_id",""))
	var tip:=str(data.get("hint",""))
	if tip.is_empty() or job.is_empty() or job!=hint_job or hint.text.is_empty():
		hint_job=job
		if hint_fade: hint_fade.kill()
		hint.modulate.a=1
		hint_row.modulate.a=1
		_show_hint(tip)
		return
	if hint_fade and hint_fade.is_running(): return
	if tip==hint.text: return
	# Live counts update in place. Only a new instruction retires the old one.
	if tip.ends_with("sheep still to cross") and hint.text.ends_with("sheep still to cross"):
		hint.text=tip
		return
	hint_fade=hint.create_tween()
	hint_fade.tween_property(hint,"modulate:a",0.0,.25)
	hint_fade.parallel().tween_property(hint_row,"modulate:a",0.0,.25)
	hint_fade.tween_callback(func():
		hint.hide()
		hint_row.hide())
	hint_fade.tween_interval(.75)
	# The player may already have followed another step during the fade.
	hint_fade.tween_callback(func(): _show_hint(str(snapshot.get("hint",""))))
	hint_fade.tween_property(hint,"modulate:a",1.0,.18)
	hint_fade.parallel().tween_property(hint_row,"modulate:a",1.0,.18)

func _compact_coach()->void:
	var stats:=count_label.get_parent() as HBoxContainer
	var stars_label:=stats.get_child(1) as Label
	var lines:=stats.get_parent() as VBoxContainer
	var panel:=lines.get_parent() as PanelContainer
	var frame:=panel.get_theme_stylebox("panel") as StyleBoxFlat
	frame.content_margin_top=4
	frame.content_margin_bottom=4
	frame.content_margin_right=4
	# Give the close button both lines of height without enlarging the hint.
	var row:=HBoxContainer.new()
	panel.add_child(row)
	lines.reparent(row,false)
	lines.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	lines.alignment=BoxContainer.ALIGNMENT_CENTER
	lines.add_theme_constant_override("separation",1)
	hint.reparent(lines,false)
	hint_row.reparent(row,false)
	objective.reparent(stats,false)
	stats.move_child(objective,0)
	stats.add_theme_constant_override("separation",10)
	objective.autowrap_mode=TextServer.AUTOWRAP_OFF
	objective.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
	objective.clip_text=true
	objective.add_theme_font_size_override("font_size",20)
	objective.custom_minimum_size.x=198
	pace_bar.custom_minimum_size=Vector2(50,12)
	stars_label.add_theme_font_size_override("font_size",17)
	timer_label.add_theme_font_size_override("font_size",18)
	var skip:=hint_row.get_child(0) as Button
	skip.accessibility_name=skip.text
	skip.text=""
	skip.custom_minimum_size=Vector2(88,88)
	skip.icon_alignment=HORIZONTAL_ALIGNMENT_CENTER
	for state in ["normal","hover","pressed"]:
		skip.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	var icon:=Image.new()
	icon.load_svg_from_string('<svg xmlns="http://www.w3.org/2000/svg" width="44" height="44"><circle cx="22" cy="22" r="20" fill="#6a4125" stroke="#e6b46e" stroke-width="2"/><path d="M15 15L29 29M29 15L15 29" stroke="#fff7e5" stroke-width="4" stroke-linecap="round"/></svg>')
	skip.icon=ImageTexture.create_from_image(icon)
	skip.add_theme_color_override("icon_pressed_color",GOLD)

func _build_hud()->void:
	nip_disabled_label="Nip"
	super._build_hud()
	for l in root.find_children("*","Label",true,false):
		l.add_theme_font_override("font",FIELD_FACE)
		l.add_theme_font_size_override("font_size",22 if l==count_label else 21)
	_compact_coach()
	var controls:=root.get_child(1) as PanelContainer
	controls.anchor_right=.965
	controls.anchor_left=controls.anchor_right
	controls.get_child(0).add_theme_constant_override("separation",10)
	var clear:=StyleBoxEmpty.new()
	controls.add_theme_stylebox_override("panel",clear)
	# Top buttons keep their natural size and expand towards the centre.
	controls.reset_size()
	var grid:=bark.get_parent() as GridContainer
	# Expanding each column to fill an ultrawide viewport moves the
	# first column over the old second-column target. Keep both rows
	# at their natural width, anchored to the existing tray origin.
	grid.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
	var tray:=grid.get_parent() as PanelContainer
	# Transparent backing keeps the same reserved space for hint placement.
	var frame:=tray.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	frame.draw_center=false
	frame.border_color=Color.TRANSPARENT
	frame.shadow_size=0
	tray.add_theme_stylebox_override("panel",frame)
	var inactive:=_action_style(false,true)
	inactive.bg_color=Color("4b3a30db")
	inactive.border_color=Color("9a8472")
	inactive.shadow_size=1
	for key in action_buttons:
		var b:Button=action_buttons[key]
		b.add_theme_stylebox_override("normal",_action_style(false,true))
		b.add_theme_stylebox_override("hover",_action_style(false,true))
		b.add_theme_stylebox_override("pressed",_action_style(true,true))
		b.add_theme_stylebox_override("disabled",inactive)
		b.add_theme_color_override("font_disabled_color",Color("bcc8b9"))

func _set_action_visual(key:String,active:bool)->void:
	super._set_action_visual(key,active)
	if action_buttons.has(key):
		var b:Button=action_buttons[key]
		b.add_theme_stylebox_override("hover",b.get_theme_stylebox("normal"))
