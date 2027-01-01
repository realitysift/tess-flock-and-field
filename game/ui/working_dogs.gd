extends RefCounted
## Small painted portraits for the dog book. Markings follow the four field coats.
const COATS:={
	"tess":["212337","344055","e55a30"],
	"moss":["545664","9f9c96","387463"],
	"bracken":["692a1f","aa4821","247f87"],
	"fern":["222137","34344c","a04364"]
}

static func portrait(id:String)->String:
	var ink=COATS[id]
	var near:="<path d='M16 30Q2 4 9 4Q17 3 25 18Z'/>"
	var far:="<path d='M42 17Q53 0 59 4Q61 14 50 31Z'/>"
	if id!="fern":
		near="<path d='M26 18Q8-1 3 13Q4 20 13 27L18 17 16 30Z'/>"
	if id=="moss" or id=="bracken":
		far="<path d='M41 18Q55 3 62 12L55 26 48 20 50 29Z'/>"
	var spots:=""
	if id=="moss":
		spots="""<path fill="#444558" d="M15 26Q17 16 26 15L23 24 18 29ZM42 15L50 25 47 35 42 28 38 27Z"/>
		<path fill="#e6d8bc" d="M12 39L17 34 23 38 14 44ZM44 18L47 22 44 27 42 23Z"/>"""
	var bib:="""<path fill="#fff4d5" d="M30 13L34 13 36 26 41 34 31 39 25 32 30 23Z"/>"""
	if id=="fern":
		bib="""<path fill="#fff4d5" d="M34 13L30 29 36 35 33 37 27 31Z"/>"""
	var grin:="""<path d="M25 41Q32 46 40 40Q34 52 25 41Z" fill="#402431"/>"""
	if id=="tess":
		grin="""<path d="M24 40Q32 46 41 39Q33 55 24 40" fill="#39212d"/>
		<path d="M29 44Q29 52 34 52T39 43Z" fill="#f4776c"/><path d="M34 44V48" stroke="#c95253"/>"""
	return """<circle cx="32" cy="34" r="29" fill="#ffe492" stroke="#562c20" stroke-width="2"/>
	<circle cx="32" cy="34" r="26" fill="#%s"/>
	<path d="M15 53L21 35H42L50 53Q32 69 15 53" fill="#eddbbc"/>
	<path d="M19 48L22 43H43L46 48Q31 55 19 48" fill="#b84924"/>
	<circle cx="32" cy="53" r="4" fill="#ffbc38" stroke="#8b481b"/>
	<g fill="#%s" stroke="#251f2c" stroke-width="1.5" stroke-linejoin="round">%s%s
	<path d="M12 30Q14 11 32 12Q49 11 52 31L57 38 51 37 54 44 46 42Q32 56 18 42L10 44 13 38 7 39Z"/></g>
	<path fill="#%s" d="M13 32Q19 6 39 15L24 26 22 33 14 37 17 31Z"/>%s%s
	<g fill="#e5964a"><ellipse cx="21" cy="25" rx="3" ry="1.5"/><ellipse cx="43" cy="25" rx="3" ry="1.5"/></g>
	<g fill="#170f1e"><ellipse cx="22" cy="31" rx="3.6" ry="4"/><ellipse cx="42" cy="31" rx="3.6" ry="4"/></g>
	<g fill="#fff9df"><circle cx="21" cy="30" r="1.4"/><circle cx="41" cy="30" r="1.4"/>
	<path d="M17 37Q24 39 29 30H35Q39 39 47 37Q33 60 17 37"/></g>%s
	<path d="M26 35Q32 32 38 35Q38 39 32 41Q26 39 26 35" fill="#221924"/>
	<path d="M29 36L33 35" stroke="#ac9ea9" stroke-linecap="round"/>""" % [ink[2],ink[0],near,far,ink[1],spots,bib,grin]

static func paint(panel:Control,face:Texture2D):
	var s:=panel.size
	# Inset the picture inside the wooden edge. Keep the text side in shade.
	var w:=s.x-9.
	var h:=s.y-9.
	panel.draw_texture_rect(preload("res://game/ui/weald.svg"),Rect2(9,9,w-9,h-9),false)
	var dark:=Color("193830f8")
	var light:=Color("452d223a")
	panel.draw_polygon(PackedVector2Array([Vector2(9,9),Vector2(w,9),Vector2(w,h),Vector2(9,h)]),
		PackedColorArray([dark,light,light,dark]))
	var d:=minf(204.,s.x*.34)
	panel.draw_texture_rect(face,Rect2(s.x*.78-d*.5,348.-d*.5,d,d),false)
