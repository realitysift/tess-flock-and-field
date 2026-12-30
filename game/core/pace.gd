extends RefCounted
## Stars are for pace. Bringing every sheep home is always one star. Nothing
## is lost by barking, nipping, running or taking your time.
##
## Seconds for three stars, then for two. From Mereworth on, use the chase
## time in seconds × 1.4 + 10 and × 2.5 + 20, rounded to five seconds.
const GOALS={
	# Crazy Fields
	"the_humps":[120,230],
	"mud_slide":[108,200],
	# Trials
	"the_breakaway":[65,115],
	"first_paddock":[35,70],
	"market_garden":[50,85],
	"meadow_gate":[65,110],
	"hedge_bend":[55,100],
	"orchard_edge":[45,85],
	"long_meadow":[80,140],
	"orchard_rows":[90,160],
	"the_turning_gate":[95,170],
	"orchard_sweep":[90,165],
	"valley_gathering":[90,160],
	"streamside_drive":[100,180],
	"hill_and_hollow":[120,220],
	"downland_drive":[110,200],
	"chalk_ridge":[110,195],
	"three_gate_trial":[120,215],
	"woodland_margin":[110,200],
	"estate_roundup":[125,230],
	"golden_hill":[120,215],
	"marsh_patrol":[130,230],
	"ditchside_gathering":[150,270],
	"tess_grand_trial":[220,400],
}

static func stars(id:String,ticks:int)->int:
	var goals:Array=GOALS.get(id,[])
	if goals.is_empty(): return 3
	return 1+int(ticks<=goals[0]*60)+int(ticks<=goals[1]*60)

# For the screen: what is on offer now, and how much of its time is left.
static func read(id:String,ticks:int)->Dictionary:
	var goals:Array=GOALS.get(id,[])
	var offer:=stars(id,ticks)
	var left:=1.0
	if not goals.is_empty() and offer==3: left=1.0-ticks/(goals[0]*60.0)
	elif not goals.is_empty() and offer==2: left=1.0-(ticks-goals[0]*60.0)/((goals[1]-goals[0])*60.0)
	return {"goals":goals,"stars":offer,"left":left}
