extends RefCounted
## Stars are for pace. Bringing every sheep home is always one star. Nothing
## is lost by barking, nipping, running or taking your time.
##
## Seconds for three stars, then for two. Set from game/sim/chase.gd, where a
## computer wins each job flat out: about 1.8 times its time plus 15 seconds,
## and 3 times plus 30. Change a pair here to make one job easier or harder.
const GOALS={
	# Crazy Fields
	"the_humps":[120,230],
	"mud_slide":[108,200],
	# Trials
	"the_breakaway":[65,115],
	"first_paddock":[35,70],
	"market_garden":[50,85],
	"meadow_gate":[65,110],
	"hedge_bend":[65,115],
	"orchard_edge":[60,105],
	"long_meadow":[110,190],
	"orchard_rows":[100,170],
	"the_turning_gate":[105,175],
	"orchard_sweep":[110,190],
	"valley_gathering":[80,140],
	"streamside_drive":[80,140],
	"hill_and_hollow":[110,190],
	"downland_drive":[80,135],
	"chalk_ridge":[105,180],
	"three_gate_trial":[80,140],
	"woodland_margin":[95,160],
	"estate_roundup":[125,215],
	"golden_hill":[70,120],
	"marsh_patrol":[110,185],
	"ditchside_gathering":[85,150],
	"tess_grand_trial":[90,160],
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
