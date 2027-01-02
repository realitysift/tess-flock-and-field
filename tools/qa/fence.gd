extends SceneTree
## Chase one stray the way a new player does: straight at it, from every spot
## along the fence. Reports how long it hugs a rail and how near home it gets.
## godot --headless -s tools/qa/fence.gd -- level_path [off]
const Flock=preload("res://game/sim/flock.gd")
func _init():
	var a:=OS.get_cmdline_user_args()
	for sense in [false,true]:
		var hug:=0.0
		var corner:=0.0
		var home:=0
		var gain:=0.0
		var runs:=0
		var flips:=0
		var cfg=JSON.parse_string(FileAccess.get_file_as_string(a[0]))
		var b=cfg.bounds
		cfg.erase("breakaway")
		cfg.fence_sense=sense
		for k in 24:
			for lean in [-.5,0.,.5]:
				var sim=Flock.new()
				var t:=k/24.0*4
				var side:=int(t)
				var u:=fmod(t,1.0)*.9+.05
				var p:Vector2=[Vector2(lerpf(b[0],b[2],u),b[3]-1),Vector2(b[2]-1,lerpf(b[1],b[3],u)),Vector2(lerpf(b[0],b[2],u),b[1]+1),Vector2(b[0]+1,lerpf(b[1],b[3],u))][side]
				var c:Dictionary=cfg.duplicate(true)
				c.sheep=[{"id":"a","p":[p.x,p.y],"yaw":0}]
				var inward:Vector2=(-p).normalized().rotated(lean)
				c.dog={"p":[p.x+inward.x*6,p.y+inward.y*6],"yaw":0}
				if not sim.setup(c): continue
				if sim.inside(p): continue
				var s=sim.sheep[0]
				var gate:Vector2=(sim.gaps[-1][0]+sim.gaps[-1][1])*.5
				var d0:float=p.distance_to(gate)
				var was:=Vector2.ZERO
				runs+=1
				for i in 720:
					sim.step((s.p-sim.dog.p).normalized()*.8)
					if sim.occupancy.size()==1: home+=1;break
					var near:=0
					for w in sim.walls: near+=int(s.p.distance_to(Geometry2D.get_closest_point_to_segment(s.p,w[0],w[1]))<.7)
					hug+=float(near>0)/720
					corner+=float(near>1)/720
					if i%15==0:
						if s.v.length()>.5 and was.length()>.5 and s.v.dot(was)<0: flips+=1
						was=s.v
				gain+=d0-s.p.distance_to(gate)
		print("sense ",sense," runs ",runs," home ",home," hugging ",snappedf(hug/runs*100,.1),"% cornered ",snappedf(corner/runs*100,.1),"% nearer gate ",snappedf(gain/runs,.1)," m, doublings back ",snappedf(float(flips)/runs,.1))
	quit()
