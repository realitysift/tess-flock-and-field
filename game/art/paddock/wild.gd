extends MultiMeshInstance3D
## Deep, soft grass for painted fields, tall enough to hide a
## collie's legs. Same interface as meadow.gd. Thick clumps wrap round the dog,
## a second thin layer of broad tussocks carries the field into the distance,
## and drifts of foxglove and cow parsley stand along the edges.
const N=preload("res://game/art/nature.gd")
const TILE:=21.0
const FAR:=58.0
const COUNT=[0,7600,11800]
const TUSSOCKS=[0,2600,4200]
# Set before plant(). Mid-height grass in evening greens, flowers at the edges.
var evening:=false
# Review sample only. Select the played job, since other modes borrow this layout.
var green:=false
const Tracks=preload("res://game/art/paddock/trample.gd")
var tracks:Tracks
# Keyed by the played level, never its borrowed scenery. Keep weather separate.
const SWARDS={
	"first_paddock":"evening","meadow_gate":"evening",
	"mud_slide":"marsh","the_humps":"downs","market_garden":"winter",
	"hedge_bend":"morning","orchard_edge":"morning","long_meadow":"morning",
	"orchard_rows":"spring","the_turning_gate":"spring","orchard_sweep":"spring",
	"valley_gathering":"valley","streamside_drive":"valley","hill_and_hollow":"valley",
}
const WINTER=[Vector3(.162,.339,.183),Vector3(.389,.614,.228),Vector3(.345,.604,.243),Vector3(.73,.834,.354)]
const MARSH=[Vector3(.148,.289,.153),Vector3(.404,.53,.219),Vector3(.30,.494,.19),Vector3(.746,.77,.351)]
const MORNING=[Vector3(.20,.337,.178),Vector3(.47,.59,.256),Vector3(.40,.589,.236),Vector3(.79,.812,.393)]
const SPRING=[Vector3(.185,.306,.148),Vector3(.418,.554,.232),Vector3(.394,.526,.206),Vector3(.795,.736,.363)]
const VALLEY=[Vector3(.153,.285,.155),Vector3(.365,.530,.242),Vector3(.355,.505,.242),Vector3(.753,.746,.402)]
const ROMNEY=[Vector3(.19,.36,.20),Vector3(.425,.60,.26),Vector3(.35,.53,.24),Vector3(.76,.78,.39)]
const ESTATE=[Vector3(.23,.38,.19),Vector3(.46,.56,.24),Vector3(.39,.53,.23),Vector3(.79,.70,.34)]
const CHALK=[Vector3(.18,.30,.13),Vector3(.38,.50,.22),Vector3(.33,.48,.19),Vector3(.64,.73,.36)]
const EVENING=[Vector3(.219,.374,.192),Vector3(.413,.573,.253),Vector3(.39,.625,.245),Vector3(.655,.825,.40)]
var paddock:=false
# Start of a worn track, its bend, and the position of the sunny gap.
const VERGES={
	"meadow_gate":Vector3(-1.5,.27,1.1),
	"hedge_bend":Vector3(-1.8,-.16,3.4),
	"orchard_edge":Vector3(1.8,.09,4.6),
	"long_meadow":Vector3(1.4,.23,2.2),
}
var verge:=false
var sparse_field:=false
var orchard:=false
var valley:=false
var chalk:=false
var estate:=false
var romney:=false
var ground:ShaderMaterial
var distance_:MultiMeshInstance3D
var drifts:Array[MultiMeshInstance3D]=[]
# The wash and worn paths still follow the original layout. Fold the painted
# sheet at its borders, warping the joins in metres to break up reflections.
const PASTURE="""
shader_type spatial;
render_mode specular_disabled;
uniform sampler2D strokes : filter_linear_mipmap,repeat_disable;
uniform sampler2D pasture_mask : filter_linear,repeat_disable;
uniform sampler2D wash : filter_linear,repeat_disable,hint_default_white;
uniform vec4 mask_area;
uniform vec3 turf_low;
uniform vec3 turf_high;
uniform bool green=false;
uniform bool winter=false;
uniform bool humps=false;
uniform bool verge=false;
uniform bool orchard=false;
uniform bool valley=false;
uniform bool chalk=false;
uniform bool estate=false;
uniform bool romney=false;
varying vec2 sheet;
varying float terrain_height;
varying float cloud_light;
float cloud_shadow(vec2 p){
	vec2 q=p-vec2(.9,.35)*TIME*.9;
	float c=sin(q.x*.052+sin(q.y*.035)*1.6)*cos(q.y*.047+q.x*.019);
	return 1.-.18*smoothstep(-.12,.61,c);
}
void vertex(){
	vec2 p=UV*4.;
	sheet=p*vec2(.127,.151)+.19*sin(.47*p.yx+.17*p);
	terrain_height=VERTEX.y;
	cloud_light=(chalk || romney)?cloud_shadow(p):1.;
}
void fragment(){
	vec2 pos=(UV*4.-mask_area.xy)/mask_area.zw;
	vec4 mask=texture(pasture_mask,pos);
	float paint=texture(strokes,abs(fract(sheet*.5)*2.-1.)).g;
	// Let the worn path and moving blades carry detail in the verges.
	// The same brush motif used at full strength reads as leaves on bare turf.
	if(verge) paint=mix(.56,paint,.29-.17*smoothstep(.08,.58,mask.g));
	if(orchard || valley || chalk || estate || romney) paint=mix(.56,paint,.44+.20*smoothstep(.18,.62,mask.g));
	float light=smoothstep(.01,1.04,mask.r+.76*(paint-.56));
	vec3 pasture=mix(turf_low,turf_high,light);
	// Tint the folds without exposing the triangulated vertex colours.
	if(humps) pasture*=mix(.88,1.09,smoothstep(.28,.78,COLOR.r));
	pasture+=vec3(.108,.070,.028)*smoothstep(.63,.86,paint);
	float border=max(abs(pos.x-.5),abs(pos.y-.5));
	float mix_in=(1.-smoothstep(.44,.50,border))*(1.-smoothstep(.03,.63,mask.g));
	vec3 soil=COLOR.rgb*(.73+.39*paint);
	if(green){
		// Roll the last bright fold into the ochre shadow of the painted hills.
		float far_fade=smoothstep(.72,1.29,border);
		// Preserve the field divisions already baked into the mesh.
		vec3 fold=mix(vec3(.192,.115,.046),vec3(.345,.237,.074),smoothstep(.4,.77,COLOR.r));
		if(!orchard && !valley && !chalk && !estate && !romney) soil=mix(soil,fold*(.68+.53*paint),far_fade);
		soil=mix(soil,vec3(.425,.335,.228)*(.66+.63*paint),smoothstep(.1,.99,mask.g));
		if(orchard || valley) soil=mix(soil,vec3(.38,.326,.193)*(.62+.69*paint),smoothstep(.25,.91,mask.g));
        if(romney){
            vec2 p=UV*4.;
            float patches=sin(p.x*.079+sin(p.y*.045)*2.)*cos(p.y*.056);
            vec3 wet=mix(vec3(.18,.32,.21),vec3(.44,.54,.31),smoothstep(-.6,.7,patches+.32*(paint-.5)));
            soil=mix(soil,wet,smoothstep(.42,.68,border));
            soil=mix(soil,vec3(.46,.53,.41),smoothstep(.85,1.65,border)*.70);
        }
        if(estate){
            soil=mix(soil,vec3(.30,.31,.17)*(.66+.63*paint),smoothstep(.20,.88,mask.g));
            vec2 p=UV*4.;
            float bands=sin(p.x*.11+sin(p.y*.065)*1.8)*cos(p.y*.096-p.x*.032);
            float rows=sin(p.x*.49+p.y*.15+sin(p.y*.10)*1.5);
            vec3 lawn=mix(vec3(.17,.30,.14),vec3(.43,.49,.22),smoothstep(-.65,.75,bands+.45*(paint-.5)));
            lawn*=1.+.10*rows*(1.-smoothstep(.35,1.6,fwidth(rows)));
            // Loose patches of coppice over the distant folds, with grassy
            // gaps between the tree belts rather than a bare solid hill.
            float grove=smoothstep(.22,.78,sin(p.x*.16+sin(p.y*.12)*1.5)*cos(p.y*.17+p.x*.069));
            float foliage=sin(p.x*.73+sin(p.y*.42))*cos(p.y*.62+sin(p.x*.46));
            vec3 copse=mix(vec3(.18,.27,.14),vec3(.36,.41,.21),smoothstep(-.40,.72,foliage+.42*(paint-.5)));
            lawn=mix(lawn,copse,grove*smoothstep(.66,.91,border)*.72);
            soil=mix(soil,lawn,smoothstep(.49,.76,border));
            soil=mix(soil,vec3(.39,.46,.32),smoothstep(.99,1.82,border)*.62);
        }
        if(chalk){
            vec2 p=UV*4.;
            float crest=sin(p.x*.118+sin(p.y*.091)*1.6)*cos(p.y*.077+p.x*.032);
            float outside=smoothstep(.48,.76,border);
            // Weathered chalk cuts in the actual exterior slopes, broken
            // by clumps of turf and small vertical ribs rather than a white stripe.
            float rough=sin(p.x*.83+p.y*.54)*cos(p.y*.72-p.x*.34);
            float cut=1.-smoothstep(.38,2.1,abs(terrain_height-7.6-1.3*sin(p.x*.224+p.y*.104)+.54*rough));
            cut*=smoothstep(-.30,.54,cos(p.x*.059-p.y*.08)+.24*rough);
            vec3 fresh=mix(vec3(.20,.32,.15),vec3(.48,.56,.27),smoothstep(-.81,.71,crest+.42*(paint-.5)));
            vec3 limestone=mix(vec3(.58,.60,.49),vec3(.87,.85,.73),smoothstep(.25,.80,paint+.15*rough));
            float path=smoothstep(.16,.79,mask.g+.12*(paint-.5))*(1.-smoothstep(.44,.50,border));
            // Light weathered chalk, not a white ribbon. A second material
            // tone distinguishes worn footways from the exposed cliff faces.
            vec3 worn=mix(vec3(.37,.39,.31),vec3(.65,.64,.52),smoothstep(.25,.82,paint+.13*rough));
            soil=mix(soil,worn,path);
            mix_in*=1.-path*.70;
            float thorns=sin(p.x*.19+1.4*sin(p.y*.16))*cos(p.y*.21-p.x*.075);
            float scrub=smoothstep(.30,.78,thorns+.22*rough);
            fresh=mix(fresh,vec3(.12,.245,.11)+.13*paint,scrub*.83);
            float tracks=1.-smoothstep(.10,.31,abs(sin(p.x*.11+p.y*.09+sin(p.y*.10)*.9)));
            tracks*=smoothstep(.13,.61,crest+.24*rough)*smoothstep(2.5,4.5,terrain_height)*(1.-smoothstep(10.,13.,terrain_height));
            fresh=mix(fresh,limestone,tracks*.65);
            float scuff=cut*(.65+.30*smoothstep(-.45,.5,rough));
            soil=mix(soil,mix(fresh,limestone,scuff),outside*.99);
            soil=mix(soil,vec3(.42,.54,.43),smoothstep(1.18,1.88,border)*.66);
        }

        if(valley){
            // Broad wooded shadows and swathes of coppice on the existing slopes.
            vec2 p=UV*4.;
            float folds=sin(p.x*.083+sin(p.y*.066)*1.8)*cos(p.y*.098-p.x*.044);
            float leaves=texture(strokes,abs(fract((p*vec2(.27,.39)+.17*sin(p.yx*.63))*.5)*2.-1.)).g;
            float patch=smoothstep(-.65,.21,folds+.62*(leaves-.5));
            // Interlocking rounded crowns painted over the actual hills.
            // Keep strokes metres wide so they survive phone downsampling,
            // with one more irregular ripple instead of small noisy dots.
            vec2 q=p*.53+vec2(sin(p.y*.31),cos(p.x*.27))*.51;
            float crown=sin(q.x+sin(q.y*.83)) * cos(q.y+sin(q.x*.92));
            float fleck=sin(q.x*2.9+q.y*1.6)*cos(q.y*2.66-q.x*1.73);
            float canopy=smoothstep(-.42,.64,crown+.24*fleck+.48*(leaves-.5));
            float rim=smoothstep(.34,.64,crown+.18*fleck);
            vec3 copse=mix(vec3(.075,.13,.095),vec3(.32,.39,.19),canopy);
            copse=mix(copse,vec3(.53,.47,.23),rim*.37);
            vec3 meadow_=mix(vec3(.22,.325,.19),vec3(.52,.49,.255),smoothstep(.22,.80,paint));
            float rows=sin(p.x*.63+p.y*.26+1.7*sin(p.y*.11));
            meadow_*=1.+.16*rows*(1.-smoothstep(.30,1.6,fwidth(rows)));
            float outside=smoothstep(.52,.76,border);
            vec3 hill=mix(meadow_,copse,patch);
            hill+=vec3(.13,.064,.014)*smoothstep(-.08,.54,NORMAL.y)*smoothstep(.58,.84,paint);
            soil=mix(soil,hill,outside*.99);
            soil=mix(soil,vec3(.45,.43,.35),smoothstep(.99,1.80,border)*.38);
        }
	}
	if(winter){
		// Follow the plough across the rows, leaving the footpath and puddles clear.
		vec2 p=UV*4.;
		float row=(p.y+.05*p.x+.13*sin(.37*p.x)) * 11.;
		float ridge=sin(row+paint*.8)+.32*sin(2.*row);
		float blade=1.-smoothstep(.34,2.4,fwidth(row));
		float earth=mask.b*(1.-smoothstep(.46,.5,border));
		soil*=1.+earth*blade*(ridge*.185+.38*(paint-.55));
		// Low December sky in broken streaks along the ruts. The already
		// filtered brush texture breaks up the gleam at ground level.
		float rut=mask.a*(1.-smoothstep(.44,.50,border));
		float graze=1.-smoothstep(.08,.69,abs(dot(VIEW,NORMAL)));
		float sheen=rut*graze*smoothstep(.31,.74,paint);
		soil=mix(soil*(1.-.34*rut),vec3(.92,.88,.93),.65*sheen);
		mix_in*=1.-smoothstep(.09,.56,mask.g+.40*(paint-.52));
	}
	ALBEDO=mix(soil,pasture,mix_in)*texture(wash,UV2).rgb*cloud_light;
	ROUGHNESS=1.;
}
"""

func paint_pasture(world):
	var pasture:MeshInstance3D=world.get_node("Pasture")
	var old:=pasture.material_override as StandardMaterial3D
	var mat:=ShaderMaterial.new()
	mat.shader=Shader.new()
	mat.shader.code=PASTURE
	mat.set_shader_parameter("strokes",preload("res://game/art/paddock/sweeps.webp"))
	if old.detail_albedo: mat.set_shader_parameter("wash",old.detail_albedo)
	mat.set_shader_parameter("winter",world.winter)
	mat.set_shader_parameter("green",paddock or verge or orchard or valley or chalk or estate or romney)
	mat.set_shader_parameter("valley",valley)
	mat.set_shader_parameter("chalk",chalk)
	mat.set_shader_parameter("estate",estate)
	mat.set_shader_parameter("romney",romney)
	mat.set_shader_parameter("orchard",orchard)
	mat.set_shader_parameter("humps",not world.mounds.is_empty())
	mat.set_shader_parameter("verge",verge)
	for param in ["mask_area","pasture_mask","turf_low","turf_high"]:
		mat.set_shader_parameter(param,ground.get_shader_parameter(param))
	pasture.material_override=mat

const CODE="""
shader_type spatial;
render_mode skip_vertex_transform,cull_disabled,specular_disabled;
#include "res://game/art/gust.gdshaderinc"
uniform vec3 focus;
uniform vec3 dog;
uniform sampler2D pressure : filter_linear,repeat_disable,hint_default_black;
uniform vec3 pressure_uv;
uniform vec4 area;
uniform vec4 mask_area;
uniform vec3 to_sun;
uniform float tile=21.;
uniform float tall=1.;
uniform vec3 turf_low=vec3(.285,.345,.215);
uniform vec3 turf_high=vec3(.555,.575,.355);
uniform vec3 tip_low=vec3(.50,.565,.345);
uniform vec3 tip_high=vec3(.775,.750,.525);
uniform bool painted=false;
uniform bool green=false;
uniform bool far_=false;
uniform bool soft_tips=false;
uniform bool spring=false;
uniform bool chalk=false;
uniform bool estate=false;
uniform bool romney=false;
uniform bool paddock=false;
varying float merge_tips;
uniform bool stubble=false;
uniform sampler2D pasture_mask : filter_linear, repeat_disable;
uniform sampler2D relief : filter_linear, repeat_disable;
uniform vec4 relief_area;
varying float sunny;
varying float up;
varying float shade;
varying float gleam;
varying float seed;
varying vec3 spot;
varying float cloud_light;
float cloud_shadow(vec2 p){
	vec2 q=p-vec2(.9,.35)*TIME*.9;
	float c=sin(q.x*.052+sin(q.y*.035)*1.6)*cos(q.y*.047+q.x*.019);
	return 1.-.18*smoothstep(-.12,.61,c);
}
float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+vec2(1,1)),f.x),f.y);}
void vertex(){
	vec2 seat=MODEL_MATRIX[3].xz;
	if(green) seat*=tile/(far_?58.:21.);
	vec2 at=seat+tile*floor((focus.xz-seat)/tile+.5);
	float away=distance(at,focus.xz);
	float drift=noise(at*.19+3.);
	float fleck=hash(floor(at*3.));
	float inside=step(area.x,at.x)*step(area.y,at.y)*step(at.x,area.z)*step(at.y,area.w);
	vec2 mask=textureLod(pasture_mask,(at-mask_area.xy)/mask_area.zw,0.).rg;
	sunny=mask.r;
	float reach=far_?smoothstep(5.6,9.4,away+2.*(drift-.5))*(1.-smoothstep(tile*.36,tile*.49,away)):1.-smoothstep(6.4,10.2,away+2.*(drift-.5));
	if(green && !far_) reach=1.-smoothstep(tile*.32,tile*.47,away+.68*(drift-.5));
	if(green && far_) reach=smoothstep(1.6,4.4,away+drift)*(1.-smoothstep(tile*.36,tile*.49,away));
	else if(painted && far_) reach=smoothstep(3.,7.8,away+drift*2.)*(1.-smoothstep(tile*.36,tile*.49,away));
	float grow=inside*reach*mix(.74,1.14,drift)*(1.-smoothstep(.10,.62,mask.g+.4*(fleck-.5)));
	if(romney) grow*=mix(.82,1.16,smoothstep(.24,.84,mask.r+.21*(drift-.5)));
	if(estate){
		float mown=smoothstep(-.2,.6,sin(at.x*.08+at.y*.05)+.45*cos(at.y*.09));
		grow*=mix(.92+.28*drift,.52+.18*drift,mown);
	}
	if(stubble) grow*=.63+.59*fleck+.19*drift;
	// Never let a blade stand right against the lens.
	float lens=distance(at,CAMERA_POSITION_WORLD.xz);
	grow*=smoothstep(.7,1.7,lens);
	// All vertices of a clump share the same root. Ease fine grass into
	// broad patches before the tips are narrower than a phone pixel.
	merge_tips=0.;
	if(paddock || spring){
		// Even the nearest tips shimmer in a fast turn. Keep their
		// silhouette, soften the highlight, and stagger the change by patch.
		merge_tips=(spring?.34:.42)+.28*smoothstep(2.4,7.2,lens+1.6*(drift-.5));
		if(!far_) grow*=1.-smoothstep(5.,8.,lens)*smoothstep(.57,.91,fleck);
	}
	up=UV.y;
	seed=UV.x;
	shade=noise(at*.7)*.55+fleck*.45;
	// Slow waves cross the whole field together, small flutter on top.
	float gust=field_gust(at,TIME);
	gleam=smoothstep(.45,.85,gust);
	vec2 bend=WIND_DIR*(.012+.149*gust)+vec2(sin(TIME*2.1+at.x*1.7),cos(TIME*1.8+at.y*1.5))*.016;
	// Lean whole patches in the prevailing wind. The long arc is visible
	// at phone scale even when individual stems have merged.
	if(painted){
		bend+=vec2(.165+.105*drift,.036*(shade-.5))*(green?.15:1.);
		gleam=smoothstep(.42,.85,gust*.55+shade*.45);
	}
	vec2 press=at-dog.xz;
	float near=1.-smoothstep(.05,.40,length(press));
	if(green){
		vec2 uv=at*pressure_uv.z+pressure_uv.xy;
		vec3 track=textureLod(pressure,uv,0.).rgb;
		vec2 rim=abs(uv-.5);
		near=track.b*(1.-smoothstep(.41,.49,max(rim.x,rim.y)));
		bend+=(track.rg*2.-1.)*near*.135;
	}else{
		bend+=normalize(press+vec2(.001))*near*.12;
	}
	vec3 v=(MODEL_MATRIX*vec4(VERTEX*vec3(1.,tall,1.)*grow,0.)).xyz;
	v.xz+=bend*up*up*grow*tall;
	v.y*=1.-.12*near;
	if(green){
		// Let distant sheep stand clear of the sward and leave room for Tess.
		sunny*=1.-.76*near;
		shade*=1.-.62*near;
		v.y*=(1.-.62*near)*(1.-.27*smoothstep(5.,11.,away));
	}
	v.y-=dot(bend,bend)*.55*up*grow*tall;
	v+=vec3(at.x,textureLod(relief,(at-relief_area.xy+.5)/relief_area.zw,0.).r*inside,at.y);
	spot=v;
	cloud_light=(chalk || romney)?cloud_shadow(at):1.;
	VERTEX=(VIEW_MATRIX*vec4(v,1.)).xyz;
}
void fragment(){
	vec3 turf=mix(turf_low,turf_high,sunny);
	vec3 tip=mix(tip_low,tip_high,clamp(sunny*.65+shade*.45,0.,1.));
	vec3 c=mix(turf*.55,tip,smoothstep(0.,1.,up)*.92+.03);
	// Pale dry seed heads on a few blades.
	c=mix(c,vec3(.86,.79,.60),seed*smoothstep(.55,.85,up)*.7);
	c*=1.+.13*gleam*up;
	// Far tussocks melt into the painted ground.
	if(far_) c=mix(turf*.94,c,.30+.42*up);
	if(painted){
		float light=smoothstep(.01,1.04,sunny+.42*(shade-.5));
		vec3 base=mix(turf_low,turf_high,light);
		vec3 edge=mix(tip_low,tip_high,light);
		edge=mix(edge,spring?vec3(.82,.75,.36):green?vec3(.62,.85,.39):vec3(.93,.80,.34),gleam*.56);
		c=mix(base,edge,smoothstep(.28,.99,up)*(.48+.45*gleam));
		if(green) c=mix(base*.84,edge,smoothstep(.0,.93,up)*(.79+.20*gleam));
		c*=mix(.84,1.,smoothstep(.0,.48,up));
		// Keep broad patches of light but compress the dark-to-bright
		// change within each blade as it crosses a phone pixel.
		if(soft_tips) c=mix(mix(base,edge,.24),c,stubble?.24:.39);
		if(far_) c=mix(base,c,.5);
		if(paddock || spring) c=mix(c,mix(base,edge,.29+.08*gleam),merge_tips);
	}
	if(estate && !far_) c=mix(c,vec3(.81,.72,.40),seed*smoothstep(.64,.94,up)*.24*(1.-.7*merge_tips));
	ALBEDO=c*cloud_light;
	ROUGHNESS=1.;
	vec3 look=normalize(spot-CAMERA_POSITION_WORLD);
	float through=pow(max(dot(look,to_sun),0.),3.);
	EMISSION=(spring?vec3(.85,.77,.38):green?vec3(.60,.78,.42):vec3(.95,.86,.55))*up*up*(.045+.20*through)*(far_?.5:1.)*(stubble?.24:soft_tips?.42:1.)*(1.-merge_tips);
	if(estate) EMISSION+=vec3(.10,.07,.015)*up*up*(.12+.55*gleam)*(1.-merge_tips);
	NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
}
"""
const STEMS="""
shader_type spatial;
render_mode skip_vertex_transform,cull_disabled,specular_disabled;
uniform vec3 dog;
#include "res://game/art/gust.gdshaderinc"
uniform vec3 petal=vec3(1.);
void vertex(){
	vec3 foot=MODEL_MATRIX[3].xyz;
	float gust=field_gust(foot.xz,TIME);
	vec3 v=(MODEL_MATRIX*vec4(VERTEX,0.)).xyz;
	v.xz+=WIND_DIR*(.01+.087*gust)*v.y*v.y;
	// Fold the entire plant down along the sightline, including the far
	// end near Tess. Leave banks on either side standing at full height.
	vec2 sight=dog.xz-CAMERA_POSITION_WORLD.xz;
	vec2 root=foot.xz-CAMERA_POSITION_WORLD.xz;
	float t=dot(root,sight)/max(.01,dot(sight,sight));
	float side=length(root-sight*clamp(t,0.,1.));
	float visible=max(smoothstep(.76,1.6,side),smoothstep(1.,1.36,t));
	v*=smoothstep(.8,1.9,length(root))*visible;
	VERTEX=(VIEW_MATRIX*vec4(foot+v,1.)).xyz;
}
void fragment(){
	vec3 c=COLOR.rgb;
	float bloom=smoothstep(-.02,.10,max(c.r,c.b)-c.g+.0)+step(.8,c.g);
	ALBEDO=mix(c*vec3(.80,.86,.78),c*petal,clamp(bloom,0.,1.));
	ROUGHNESS=1.;
	EMISSION=ALBEDO*.12;
	NORMAL=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);
}
"""

static func clump(broad:bool,painted:=false,meadow:=false,woodland:=false)->ArrayMesh:
	var v:=PackedVector3Array()
	var uv:=PackedVector2Array()
	var indices:=PackedInt32Array()
	for i in (5 if painted else (6 if broad else 7)):
		var a:=i*2.39996
		var d:=Vector3(cos(a),0,sin(a))
		var side:=d.cross(Vector3.UP).rotated(Vector3.UP,.7*(i%3-1))*(.030 if broad else .0095+.0018*(i%3))
		var foot:=d*((.05+.050*i) if broad else (.018+.021*i))-Vector3.UP*.01
		var tall:float=(.29+.035*((i*5)%4)) if broad else (.31+.058*((i*5)%4))
		var arch:float=.05+.028*((i*3)%5)
		if painted:
			side*=1.95 if broad else 2.02
			if meadow:
				side*=.67 if broad else .66
				tall*=.82+.086*((i*3)%5)
			arch*=1.53 if meadow else .73
			foot*=1.18
		var seed_:=1. if i==3 else 0.
		var shoulder:=side*(.55 if meadow else .85)
		var knee:=foot+d*arch*(.23 if meadow else .32)+Vector3.UP*tall*.58
		var tip:=foot+d*arch+Vector3.UP*tall
		if broad:
			for p in [[foot-side,0.],[foot+side,0.],[tip,1.]]:
				indices.append(v.size())
				v.append(p[0]);uv.append(Vector2(seed_*.4,p[1]))
			continue
		# Three triangles share five animated corners, including the bent knee.
		var base:=v.size()
		if woodland and i!=3:
			# One bent edge, one long tapered edge: preserve the five blade
			# silhouettes but avoid an entire interior triangle per blade.
			for j in ([0,1,3,0,3,2] if i%2==0 else [0,1,3,1,2,3]): indices.append(base+j)
			var bend_point:=knee+shoulder*(.63 if i%2==0 else -.63)
			for p in [[foot-side*.77,0.],[foot+side*.77,0.],[tip,1.],[bend_point,.58]]:
				v.append(p[0]);uv.append(Vector2(seed_,p[1]))
			continue
		for j in [0,1,2,0,2,3,3,2,4]: indices.append(base+j)
		for p in [[foot-side,0.],[foot+side,0.],[knee+shoulder,.58],[knee-shoulder,.58],[tip,1.]]:
			v.append(p[0]);uv.append(Vector2(seed_,p[1]))
	var arrays:=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_INDEX]=indices
	arrays[Mesh.ARRAY_TEX_UV]=uv
	var n:=PackedVector3Array()
	n.resize(v.size())
	n.fill(Vector3.UP)
	arrays[Mesh.ARRAY_NORMAL]=n
	var mesh:=ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

func scatter(count:int,tile:float,broad:bool,seed_:int)->MultiMesh:
	var rng:=RandomNumberGenerator.new()
	rng.seed=seed_
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=clump(broad,evening,green,valley)
	mm.instance_count=count
	for i in count:
		var turn:=Basis(Vector3.UP,rng.randf_range(0,TAU)).scaled(Vector3.ONE*rng.randf_range(.78,1.24))
		mm.set_instance_transform(i,Transform3D(turn,Vector3(rng.randf_range(-tile,tile)*.5,0,rng.randf_range(-tile,tile)*.5)))
	mm.custom_aabb=AABB(Vector3(-300,-1,-300),Vector3(600,6,600))
	return mm

func green_study(world,area:Rect2)->Image:
	# A broken path through the grass, shared by the blades and the earth.
	var stain:Image=world.village.stain.duplicate()
	for y in stain.get_height():
		for x in stain.get_width():
			var p:=area.position+area.size*(Vector2(x,y)+Vector2(.5,.5))/Vector2(stain.get_size())
			var grain:float=world.noise.get_noise_2dv(p*16.)
			var lane:float=-1.98+.69*sin(.44*p.y+1.40)+.26*grain
			var wear:=1.-smoothstep(.02,.77,absf(p.x-lane)+.32*grain)
			var col:=stain.get_pixel(x,y)
			col.g=maxf(col.g,wear*smoothstep(-5.,3.,p.y)*(.60+.25*grain))
			stain.set_pixel(x,y,col)
	world.sun.light_color=Color("fff0d9")
	world.sun.light_energy=.88
	world.sun.shadow_opacity=.57
	world.sun.shadow_blur=1.9
	world.air.ambient_light_color=Color("dce5e9")
	world.air.ambient_light_energy=.55
	world.air.fog_light_color=Color("f1e2d0")
	# Keep the painted sky soft without veiling the barn 47 m away.
	world.air.fog_density=.0024
	return stain

# Paint the grass and earth together once at load. Broad pools of light
# survive at phone size without brightening individual moving blade tips.
func dress_verge(world,area:Rect2,curve:Vector3)->Image:
	var stain:Image=world.village.stain.duplicate()
	var spawn:Vector2=world.layout.spawn
	for y in stain.get_height():
		for x in stain.get_width():
			var p:=area.position+area.size*(Vector2(x,y)+Vector2(.5,.5))/Vector2(stain.get_size())
			var q:=p-spawn
			var c:=stain.get_pixel(x,y)
			var grain:float=world.noise.get_noise_2dv(p*12.)
			var band:=sin(.37*q.y-.22*q.x+curve.z+.42*grain)+.44*cos(.46*q.x+.11*q.y)
			c.r=clampf(.58*c.r+.53*smoothstep(-.65,.74,band)-.06,0.,1.)
			var along:=-q.y
			var centre:=curve.x+curve.y*along+.83*sin(along*.36+curve.z)+.28*grain
			var fade:=smoothstep(-7.,-2.,along)*(1.-smoothstep(9.,21.,along))
			var scuff:=1.-smoothstep(.14,.99,absf(q.x-centre)+.30*grain)
			c.g=maxf(c.g,fade*scuff*(.74+.24*grain))
			stain.set_pixel(x,y,c)
	return stain

# Tint the earth and both grass layers from the same height field. Keep
# the broken shade between the hills and the original wear at the gate.
func light_crests(world,area:Rect2)->Image:
	var stain:Image=world.village.stain.duplicate()
	var cell:=area.size/Vector2(stain.get_size())
	for y in stain.get_height():
		for x in stain.get_width():
			var p:=area.position+(Vector2(x,y)+Vector2(.5,.5))*cell
			var crest:=smoothstep(.18,1.36,world.ground_height(p))
			var c:=stain.get_pixel(x,y)
			c.r=lerpf(.16+.72*c.r,.94+.06*c.r,crest)
			stain.set_pixel(x,y,c)
	return stain

func plant(world,quality:int):
	name="Meadow"
	physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var job:String=get_parent().game.sim.level.id
	var sward:String=("valley" if world.weald else "chalk" if world.chalk else "estate" if world.estate else "romney" if world.marsh else SWARDS.get(job,"")) if evening else ""
	orchard=world.orchard and sward=="spring"
	valley=world.weald and sward=="valley"
	chalk=world.chalk and sward=="chalk"
	estate=world.estate and sward=="estate"
	romney=world.marsh and sward=="romney"
	paddock=job=="first_paddock" and evening
	green=not sward.is_empty()
	verge=green and VERGES.has(job)
	multimesh=scatter(COUNT[2],TILE,false,5)
	var s:=Shader.new()
	s.code=CODE
	ground=ShaderMaterial.new()
	ground.shader=s
	var mask:Rect2=world.bounds.grow(3.) if orchard or valley or chalk or estate or romney else world.village.area
	var b:Rect2=world.bounds
	ground.set_shader_parameter("tile",TILE)
	if evening:
		ground.set_shader_parameter("painted",true)
		sparse_field=not paddock
		ground.set_shader_parameter("tall",.48 if sparse_field else .56)
		ground.set_shader_parameter("turf_low",Vector3(.218,.38,.215))
		ground.set_shader_parameter("turf_high",Vector3(.52,.63,.235))
		ground.set_shader_parameter("tip_low",Vector3(.43,.56,.19))
		ground.set_shader_parameter("tip_high",Vector3(.86,.77,.34))
	var stain:Image=preload("res://game/art/paddock/orchard.gd").grass_mask(world,get_parent().game.sim.level,mask) if orchard else preload("res://game/art/paddock/weald.gd").valley_mask(world,get_parent().game.sim.level,mask) if valley else preload("res://game/art/paddock/chalk.gd").chalk_mask(world,get_parent().game.sim.level,mask) if chalk else preload("res://game/art/paddock/estate.gd").estate_mask(world,get_parent().game.sim.level,mask) if estate else preload("res://game/art/paddock/marsh.gd").marsh_mask(world,get_parent().game.sim.level,mask) if romney else world.village.stain
	if green:
		tracks=Tracks.new()
		if paddock: stain=green_study(world,mask)
		elif sward=="downs": stain=light_crests(world,mask)
		elif verge: stain=dress_verge(world,mask,VERGES[job])
		ground.set_shader_parameter("pressure",tracks.texture)
		ground.set_shader_parameter("paddock",paddock)
		ground.set_shader_parameter("soft_tips",not paddock)
		ground.set_shader_parameter("spring",orchard or valley or chalk or estate or romney)
		ground.set_shader_parameter("chalk",chalk)
		ground.set_shader_parameter("estate",estate)
		ground.set_shader_parameter("romney",romney)
		ground.set_shader_parameter("stubble",world.winter)
		ground.set_shader_parameter("green",true)
		ground.set_shader_parameter("tall",.88 if orchard else .83 if valley else .60 if chalk else .84 if estate else .76 if romney else .64 if world.winter else .97 if sward=="morning" else 1.)
		var tones:Array={"morning":MORNING,"evening":EVENING,"marsh":MARSH,"downs":EVENING,"winter":WINTER,"spring":SPRING,"valley":VALLEY,"chalk":CHALK,"estate":ESTATE,"romney":ROMNEY}[sward]
		var keys:=["turf_low","turf_high","tip_low","tip_high"]
		for i in keys.size(): ground.set_shader_parameter(keys[i],tones[i])
	ground.set_shader_parameter("to_sun",world.sun.global_basis.z)
	ground.set_shader_parameter("mask_area",Vector4(mask.position.x,mask.position.y,mask.size.x,mask.size.y))
	ground.set_shader_parameter("pasture_mask",ImageTexture.create_from_image(stain))
	ground.set_shader_parameter("area",Vector4(b.position.x,b.position.y,b.end.x,b.end.y))
	ground.set_shader_parameter("relief",world.relief.texture())
	ground.set_shader_parameter("relief_area",Vector4(world.relief.origin.x,world.relief.origin.y,world.relief.size.x,world.relief.size.y))
	if evening: paint_pasture(world)
	material_override=ground
	distance_=MultiMeshInstance3D.new()
	distance_.name="Tussocks"
	distance_.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	distance_.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	distance_.multimesh=scatter(TUSSOCKS[2],FAR,true,9)
	var thin:=ground.duplicate() as ShaderMaterial
	thin.set_shader_parameter("far_",true)
	thin.set_shader_parameter("tile",FAR)
	distance_.material_override=thin
	add_child(distance_)
	if orchard or valley or chalk or estate or romney: orchard_flowers(world,stain,mask)
	elif not world.winter and (not sparse_field or verge): flowers(world,green or not evening)
	tier(quality)

# Threes and fives along the verges, a few loose drifts out in the open, and
# none between the start, the flock and the gate.
func flowers(world,open:=true):
	var b:Rect2=world.bounds
	var sites:=[]
	# Keep both foxglove banks outside the flock corridor. Offsets from
	# the opening camera also leave a wide, clear gap down the track.
	if verge:
		var start:Vector2=world.layout.spawn
		var side:=1. if VERGES[world.layout.job].x>0. else -1.
		for offset in [Vector2(side*3.9,-2.3),Vector2(-side*4.8,-3.8),Vector2(-6.,-6.),Vector2(5.5,-5.),Vector2(-6.,-10.),Vector2(7.,-6.),Vector2(-7.,-14.),Vector2(11.,-9.),Vector2(-6.,-18.)]:
			sites.append([start+offset,8 if sites.size()<3 else 6])
	for k in (0 if verge else 26):
		var t:=N.spread(k)
		var inset:=1.0+1.9*N.spread(k,.31)
		var p:Vector2=[Vector2(b.position.x+inset,lerpf(b.position.y,b.end.y,t)),Vector2(b.end.x-inset,lerpf(b.position.y,b.end.y,t)),Vector2(lerpf(b.position.x,b.end.x,t),b.end.y-inset)][k%3]
		sites.append([p,5+k%4])
	if paddock:
		sites.push_front([Vector2(4.44,10.8),6])
		sites.push_front([Vector2(-4.18,10.1),6])
		for p in [Vector2(-9.5,3.2),Vector2(10.8,4.6),Vector2(-13.,-7.),Vector2(14.,-6.)]: sites.append([p,6])
	elif open and not verge:
		for p in [Vector2(-5.4,10.6),Vector2(5.9,11.7),Vector2(-9.5,3.2),Vector2(10.8,4.6),Vector2(-13.,-7.),Vector2(14.,-6.)]: sites.append([p,7])
	var beds:={"foxglove":[],"parsley":[]}
	for k in sites.size():
		var kind:String="parsley" if k%3==1 and (not green or k>1) else "foxglove"
		# Spend the saved stems on curved petals. Open the nearest two
		# banks most, without moving any remaining root into the drive.
		var count:int=sites[k][1]
		if verge and kind=="foxglove": count=4 if k<6 else 5
		for i in count:
			var p:Vector2=sites[k][0]+N.sunflower(i,.40,k*1.3)
			if not b.grow(-.35).has_point(p) or world.village.sample(p).g>.2: continue
			var size:float=.62+.42*N.spread(i,k*.23)
			if verge: size*=1.04 if kind=="foxglove" else 1.17
			beds[kind].append(Transform3D(Basis(Vector3.UP,i*2.4+k).scaled(Vector3.ONE*size),Vector3(p.x,world.ground_height(p),p.y)))
	for kind in beds:
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		var shape:String=kind
		if evening and kind=="foxglove": shape="verge_bells" if verge else "bells"
		mm.mesh=preload("res://game/art/wildflowers.gd").new().mesh(shape)
		mm.instance_count=beds[kind].size()
		for i in mm.instance_count: mm.set_instance_transform(i,beds[kind][i])
		var node:=MultiMeshInstance3D.new()
		node.name=kind.capitalize()
		node.multimesh=mm
		node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
		node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m:=ShaderMaterial.new()
		m.shader=Shader.new()
		m.shader.code=STEMS
		m.set_shader_parameter("petal",Vector3(.78,.92,1.28) if kind=="foxglove" and not verge and (green or not evening) else Vector3.ONE)
		node.material_override=m
		add_child(node)
		drifts.append(node)

# Low daisies and clover in the grassy verges, not tall foreground stems.
# One instanced mesh, sampled against the identical soil/grass mask.
func orchard_flowers(world,stain:Image,area:Rect2):
	var b:Rect2=world.bounds
	var spawn_data:Array=get_parent().game.sim.level.dog.p
	var spawn:=Vector2(spawn_data[0],spawn_data[1])
	var sites:Array[Vector2]=[]
	for k in 16:
		var f:=N.spread(k)
		sites.append(Vector2(b.position.x+1.9 if k%2 else b.end.x-1.9,lerpf(b.position.y+2.,b.end.y-2.,f)))
	for k in 8:
		sites.append(spawn+Vector2((-1. if k%2 else 1.)*(2.8+float(k%3)*.9),-1.-float(k/2)*2.8))
	var poses:Array[Transform3D]=[]
	var poppies:Array[Transform3D]=[]
	for k in sites.size():
		for i in (8 if (chalk or estate) and k>=16 else 5):
			var p:=sites[k]+N.sunflower(i,.42,k*1.07)
			if not b.grow(-.7).has_point(p) or world._in_planting_bed(Vector3(p.x,0,p.y)): continue
			var uv:=(p-area.position)/area.size
			var at:=Vector2i((uv*Vector2(stain.get_size())).floor()).clamp(Vector2i.ZERO, stain.get_size()-Vector2i.ONE)
			if stain.get_pixelv(at).g>.19: continue
			var size:=(.99 if estate else .78)+.27*N.spread(i,k*.16)
			var pose:=Transform3D(Basis(Vector3.UP,i*2.4+k).scaled(Vector3.ONE*size),Vector3(p.x,world.ground_height(p),p.y))
			if (chalk and (k%3==1 or k%4==2)) or (estate and k%3==1): poppies.append(pose)
			else: poses.append(pose)
	if chalk:
		flower_drift(poppies,"chalk_poppy","ChalkPoppies")
		flower_drift(poses,"oxeye","ChalkOxeye")
	elif romney:
		flower_drift(poses,"clover","MarshClover")
	elif estate:
		flower_drift(poppies,"oxeye","EstateOxeye")
		flower_drift(poses,"clover","EstateClover")
	else: flower_drift(poses,"bluebell" if valley else "clover","WealdBluebells" if valley else "OrchardDaisies")

func flower_drift(poses:Array[Transform3D],kind:String,label:String):
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=preload("res://game/art/wildflowers.gd").new().mesh(kind)
	mm.instance_count=poses.size()
	for i in poses.size(): mm.set_instance_transform(i,poses[i])
	var node:=MultiMeshInstance3D.new()
	node.name=label
	node.multimesh=mm
	node.physics_interpolation_mode=Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material:=ShaderMaterial.new()
	material.shader=Shader.new()
	material.shader.code=STEMS
	material.set_shader_parameter("petal",Vector3(1.03,.77,.90) if label=="EstateClover" else Vector3.ONE)
	node.material_override=material
	add_child(node)
	drifts.append(node)

func tier(quality:int,relief:=0):
	visible=quality>0
	var sparse=get_parent().game.world.get_node_or_null("tuft") if get_parent() else null
	if sparse and quality>0: sparse.multimesh.visible_instance_count=0
	var cut:float=[1.0,.6,.36][relief]
	# Match the former 82k grass triangles on Balanced outside the opening.
	multimesh.visible_instance_count=int(([0,4700,7450] if sparse_field else COUNT)[quality]*cut)
	distance_.multimesh.visible_instance_count=int(([0,2100,3400] if sparse_field else TUSSOCKS)[quality]*cut)
	for node in drifts:
		node.visible=relief<2 or (green and node.name=="Foxglove")
		if green: node.multimesh.visible_instance_count=mini(node.multimesh.instance_count,12) if relief==2 else -1
	if green and visible:
		# Trade some distant blades for the near flowers, and keep the
		# foreground dense on the two reduced tiers.
		if orchard or valley or chalk or estate or romney:
			# Keep the full field lighter than A1: 4500 x 15 + 1800 x 5
			# near/far triangles on Balanced instead of the old 8200 x 10.
			multimesh.visible_instance_count=int(([0,4000,6400] if valley else [0,3400,5200] if chalk else [0,3900,6100] if estate else [0,3800,5700] if romney else [0,4500,6900])[quality]*cut)
			distance_.multimesh.visible_instance_count=int(([0,1200,2100] if valley else [0,1200,1900] if chalk else [0,1300,2100] if estate else [0,1200,1850] if romney else [0,1800,2800])[quality]*cut)
		elif paddock:
			multimesh.visible_instance_count-=[470,310,195][relief]
			distance_.multimesh.visible_instance_count=int([0,1750,2800][quality]*cut)
		else:
			# Dense foreground on a smaller tile, within the existing detail cuts.
			multimesh.visible_instance_count=int([0,6200,9400][quality]*cut)
			distance_.multimesh.visible_instance_count=int([0,2500,3850][quality]*cut)
		ground.set_shader_parameter("tile",[15.5,13.8,12.][relief])
		distance_.material_override.set_shader_parameter("tile",[31.,27.,23.][relief])

func follow(eye:Vector3,dog:Vector3):
	if not visible: return
	ground.set_shader_parameter("focus",dog.lerp(eye,.04 if green else .57))
	ground.set_shader_parameter("dog",dog)
	for node in drifts: node.material_override.set_shader_parameter("dog",dog)
	if green:
		var offset:=tracks.paint(dog,get_parent().game.flock,get_process_delta_time())
		var uv:=Vector3(-offset.x,-offset.y,Tracks.SCALE)/Tracks.SIZE
		ground.set_shader_parameter("pressure_uv",uv)
		distance_.material_override.set_shader_parameter("pressure_uv",uv)
	var out:=eye-dog
	distance_.material_override.set_shader_parameter("focus",dog.lerp(eye,.57) if evening else dog+out*3.2)
	distance_.material_override.set_shader_parameter("dog",dog)
