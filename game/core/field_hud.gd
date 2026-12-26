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

func _build_hud()->void:
	super._build_hud()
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
