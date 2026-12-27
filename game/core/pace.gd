extends RefCounted
## Stars are for pace. Bringing every sheep home is always one star. Nothing
## is lost by barking, nipping, running or taking your time.
##
## Seconds for three stars, then for two. Set from game/sim/chase.gd, where a
## computer wins each job flat out: about 2.2 times its time plus 20 seconds,
## and 4 times plus 40. Change a pair here to make one job easier or harder.
const GOALS={
	# Crazy Fields
	"the_humps":[120,230],
	"mud_slide":[108,200],
	"first_paddock":[35,70],
	"market_garden":[115,210],
	"meadow_gate":[140,260],
	"hedge_bend":[130,240],
	"orchard_edge":[250,460],
	"long_meadow":[190,350],
	"orchard_rows":[250,460],
	"the_turning_gate":[270,490],
	"orchard_sweep":[410,750],
	"valley_gathering":[145,270],
	"streamside_drive":[150,280],
	"hill_and_hollow":[215,400],
	"downland_drive":[130,240],
	"chalk_ridge":[190,350],
	"three_gate_trial":[305,560],
	"woodland_margin":[305,560],
	"estate_roundup":[365,670],
	"golden_hill":[455,830],
	"marsh_patrol":[380,700],
	"ditchside_gathering":[530,960],
	"tess_grand_trial":[495,910],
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
