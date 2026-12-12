extends Node2D
const Fighter=preload("res://scripts/fighter.gd")
const Corpse=preload("res://scripts/corpse.gd")
const Hud=preload("res://scripts/hud.gd")
const W=1152.0
const H=648.0
const FLOOR=510.0
var arena_end:float=3100
var world:Node2D
var camera:Camera2D
var hero
var foes:Array=[]
var corpses:Array=[]
var hud
var cam:float=0
var shake:float=0
var offset:Vector2=Vector2.ZERO
var stop_time:float=0
var flash:float=0
var contrast:float=0
var sparks:Array=[]
var trails:Array=[]
var ghosts:Array=[]
var sword:Dictionary={}
var callout:String=""
var calltime:float=0
var kills:int=0
var spawned:int=0
var wave_clock:float=0
var elapsed:float=0
var won:bool=false
var audio:Dictionary={}
var voices:Array=[]
var voice_index:int=0
var touch_dir:Vector2=Vector2.ZERO
var key_dir:float=0
var practice:bool=false
var ghost_clock:float=0
func _ready() -> void:
 randomize()
 world=Node2D.new(); add_child(world)
 camera=Camera2D.new(); add_child(camera); camera.position=Vector2(W*.5,H*.5); camera.enabled=true
 var ground=StaticBody2D.new(); ground.collision_layer=1; ground.collision_mask=0
 var shape=CollisionShape2D.new(); var rect=RectangleShape2D.new(); rect.size=Vector2(arena_end+400,110); shape.shape=rect
 shape.position=Vector2(arena_end*.5,FLOOR+55); ground.add_child(shape); world.add_child(ground)
 var canvas=CanvasLayer.new(); add_child(canvas)
 hud=Hud.new(); hud.game=self; canvas.add_child(hud)
 for n in ["swish","move","hit","heavy","parry","land"]:
  audio[n]=load("res://assets/"+n+".wav")
 for i in range(12):
  var a=AudioStreamPlayer.new(); add_child(a); voices.append(a)
 reset()
func reset() -> void:
 if is_instance_valid(hero): hero.queue_free()
 for e in foes:
  if is_instance_valid(e): e.queue_free()
 for c in corpses:
  if is_instance_valid(c): c.queue_free()
 foes.clear(); corpses.clear(); sparks.clear(); trails.clear(); ghosts.clear(); sword.clear()
 hero=Fighter.new(); hero.game=self; hero.player=true; hero.position=Vector2(570,FLOOR-1); world.add_child(hero)
 kills=0; spawned=0; elapsed=0; wave_clock=0; won=false; stop_time=0; flash=0; contrast=0; shake=0; cam=0; callout=""; touch_dir=Vector2.ZERO
 for x in [160,300,420,785,940]: spawn(float(x),false)
func spawn(x:float,armed:bool=false) -> void:
 var e=Fighter.new(); e.game=self; e.armed=armed; e.hp=7 if armed else 2; e.position=Vector2(clampf(x,45,arena_end-45),FLOOR-2); e.face=1 if x<hero.position.x else -1; e.entry_delay=randf_range(.10,.45)
 world.add_child(e); foes.append(e); spawned+=1
func sound(n:String,pitch:float=1) -> void:
 if not audio.has(n): return
 var a:AudioStreamPlayer=voices[voice_index%voices.size()]; voice_index+=1
 a.stream=audio[n]; a.pitch_scale=pitch; a.volume_db=-8 if n=="swish" else -5; a.play()
func up_held() -> bool: return touch_dir.y<-.35 or Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)
func down_held() -> bool: return touch_dir.y>.35 or Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)
func direction() -> float:
 var d=float(Input.is_physical_key_pressed(KEY_RIGHT) or Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_LEFT) or Input.is_physical_key_pressed(KEY_A))
 return d if d!=0 else touch_dir.x
func issue(c:String) -> void:
 if c=="R": reset(); return
 if c=="MODE": practice=not practice; reset(); return
 if is_instance_valid(hero) and not hero.dead and not won: hero.command(c)
func _input(event:InputEvent) -> void:
 if event is InputEventKey and event.pressed and not event.echo:
  var map={KEY_J:"A",KEY_K:"B",KEY_L:"S",KEY_SHIFT:"D",KEY_I:"P",KEY_U:"T",KEY_O:"G",KEY_F:"F",KEY_SPACE:"J",KEY_R:"R",KEY_TAB:"MODE"}
  if map.has(event.physical_keycode): issue(map[event.physical_keycode])
func trail(a:Vector2,b:Vector2,c:Vector2,d:Vector2,n:String) -> void:
 if b.distance_to(d)<1.5: return
 trails.append({"a":a,"b":b,"c":c,"d":d,"life":.14 if n in ["finish","dashcut","slam"] else .095,"max":.14 if n in ["finish","dashcut","slam"] else .095})
func segment_dist(p:Vector2,a:Vector2,b:Vector2) -> float:
 if a.distance_squared_to(b)<.001: return p.distance_to(a)
 return p.distance_to(Geometry2D.get_closest_point_to_segment(p,a,b))
func sweep(att,a:Vector2,b:Vector2,pa:Vector2,pb:Vector2,m:Array) -> void:
 var targets:Array=foes.duplicate() if att.player else [hero]
 var kind:String=m[4]
 var thick=18.0 if kind in ["blade","backblade"] else 15.0
 for e in targets:
  if not is_instance_valid(e) or e.dead or att.hit_ids.has(e.get_instance_id()): continue
  var hit=false; var at=Vector2.ZERO
  # Collision follows the rendered target's head, torso, and limbs, and the swept attacking segment.
  var samples:Array=[]
  for j in [0,1,2,7,9]: samples.append(e.point(j))
  samples.append(e.point(0).lerp(e.point(1),.5))
  for p in samples:
   if minf(minf(segment_dist(p,a,b),segment_dist(p,pa,pb)),minf(segment_dist(p,pa,a),segment_dist(p,pb,b)))<thick:
    hit=true; at=p; break
   for k in range(1,5):
    var q=k/5.0
    if segment_dist(p,pa.lerp(a,q),pb.lerp(b,q))<thick:
     hit=true; at=p; break
   if hit: break
  if not hit: continue
  att.hit_ids.append(e.get_instance_id())
  var side=att.face
  if kind=="backblade": side=-side
  if kind=="grab":
   e.position.x=att.position.x+att.face*46
   e.hurt(int(m[5]),Vector2(float(m[6])*att.face,float(m[7])),att,float(m[9]),at)
  else:
   e.hurt(int(m[5]),Vector2(float(m[6])*side,float(m[7])),att,float(m[9]),at)
  if kind=="grab": break
func impact(at:Vector2,power:int,side:int,parry:bool,stop:float) -> void:
 stop_time=maxf(stop_time,stop)
 shake=maxf(shake,4.0+power*3.2)
 flash=maxf(flash,.11 if power>=3 or parry else .045)
 if power>=7 or parry: contrast=.055
 sound("parry" if parry else ("heavy" if power>=3 else "hit"),randf_range(.86,1.15))
 for i in range(12+power*5):
  var theta=randf_range(-1.65,1.65)
  var vel=Vector2(cos(theta)*side,sin(theta))*randf_range(80,420+power*60)
  var life=randf_range(.12,.42)
  var col=Color("f8ffad") if i%3==0 or parry else Color("17131a")
  sparks.append({"p":at,"v":vel,"life":life,"max":life,"c":col,"size":randf_range(2,7)})
 trails.append({"a":at-Vector2(75,16)*side,"b":at+Vector2(90,12)*side,"c":at-Vector2(70,10)*side,"d":at+Vector2(90,18)*side,"life":.10,"max":.10})
func on_death(e,impulse:Vector2) -> void:
 if e.player:
  callout="DERROTA • REINICIAR"; return
 kills+=1
 var c=Corpse.new(); c.ink=e.ink; c.position=e.position+Vector2(0,-48)
 for j in range(11): c.body_pose.append(e.point(j)-c.position)
 world.add_child(c); c.linear_velocity=impulse*.65; c.angular_velocity=randf_range(-9,9); corpses.append(c)
 e.hide(); e.queue_free()
 if corpses.size()>28:
  var old=corpses.pop_front(); if_valid_free(old)
func if_valid_free(n) -> void:
 if is_instance_valid(n): n.queue_free()
func throw_sword(e) -> void:
 if not e.armed: return
 e.armed=false
 var vertical=absf(direction())<.18 or up_held()
 sword={"p":e.point(4),"v":Vector2(12*e.face,-910) if vertical else Vector2(920*e.face,-150),"angle":-1.57 if vertical else 0.0,"age":0.0,"return":false,"hits":[]}
 sound("swish",1.3)
func recall_sword() -> void:
 if not sword.is_empty() and hero.point(4).distance_to(sword.p)<115: sword["return"]=true
func tick_sword(dt:float) -> void:
 if sword.is_empty(): return
 var prev:Vector2=sword.p
 sword.age+=dt
 if sword["return"]:
  var target:Vector2=hero.point(4)
  sword.v=(target-sword.p).normalized()*1450
  if prev.distance_to(target)<28:
   hero.armed=true; sword.clear(); sound("move",1.35); return
 else:
  sword.v.y+=1250*dt
  if sword.p.y>=FLOOR-8 and sword.v.y>0:
   sword.p.y=FLOOR-8; sword.v=Vector2.ZERO
  if sword.age>.48 and minf(hero.point(4).distance_to(sword.p),hero.position.distance_to(sword.p))<45:
   hero.armed=true; sword.clear(); sound("move",1.35); return
 sword.p+=sword.v*dt
 sword.p.x=clampf(sword.p.x,20,arena_end-20)
 if sword.v.length()>5: sword.angle+=dt*15.0
 var axis=Vector2.from_angle(sword.angle)*43
 for e in foes:
  if not is_instance_valid(e) or e.dead or sword.hits.has(e.get_instance_id()) or sword.v.length()<120: continue
  var center:Vector2=e.point(1)
  if minf(segment_dist(center,prev,sword.p),segment_dist(center,sword.p-axis,sword.p+axis))<24:
   sword.hits.append(e.get_instance_id()); e.hurt(2,Vector2(signf(sword.v.x)*480,-150),hero,.045,center)
func _physics_process(dt:float) -> void:
 if not is_instance_valid(hero): return
 flash=maxf(0,flash-dt); contrast=maxf(0,contrast-dt); shake=move_toward(shake,0,95*dt)
 offset=Vector2(randf_range(-shake,shake),randf_range(-shake,shake))
 cam=lerpf(cam,clampf(hero.position.x-W*.48,0,arena_end-W),1-exp(-dt*9))
 camera.position=Vector2(cam+W*.5,H*.5)-offset
 camera.force_update_scroll()
 if stop_time>0:
  stop_time=maxf(0,stop_time-dt)
  for c in corpses:
   if is_instance_valid(c): c.freeze=true
  queue_redraw(); hud.queue_redraw(); return
 for c in corpses:
  if is_instance_valid(c) and c.freeze: c.freeze=false
 if not hero.dead and not won:
  elapsed+=dt; hero.tick(dt,direction())
  foes=foes.filter(func(e): return is_instance_valid(e) and not e.dead)
  for e in foes:
   var diff:float=hero.position.x-e.position.x
   e.entry_delay=maxf(0,e.entry_delay-dt)
   var d:float=0
   if absf(diff)>62 and e.entry_delay<=0: d=signf(diff)
   if absf(diff)<94 and e.cooldown<=0 and e.attack=="" and e.stun<=0 and e.entry_delay<=0:
    e.face=int(signf(diff)) if absf(diff)>1 else e.face
    if not practice: e.begin("enemyblade" if e.armed else "enemy")
   e.tick(dt,d)
  tick_sword(dt)
  ghost_clock-=dt
  if hero.attack in ["dashcut","flip","aircut","airkick","finish"] and ghost_clock<=0:
   ghost_clock=.026
   var joints:Array=[]
   for j in range(11): joints.append(hero.point(j))
   ghosts.append({"p":joints,"life":.14})
  wave_clock+=dt
  if wave_clock>.58 and foes.size()<4 and spawned<15:
   wave_clock=0
   var side=1 if spawned%2==0 else -1
   spawn(hero.position.x+side*randf_range(450,640),false)
  if spawned==15 and foes.is_empty():
   spawn(hero.position.x+350,true); callout="DUELO FINAL"
  if spawned>=16 and foes.is_empty(): won=true; callout="ARENA CONCLUÍDA"
 for i in range(sparks.size()-1,-1,-1):
  var s=sparks[i]; s.life-=dt; s.p+=s.v*dt; s.v.y+=600*dt
  if s.life<=0: sparks.remove_at(i)
 for i in range(trails.size()-1,-1,-1):
  trails[i].life-=dt
  if trails[i].life<=0: trails.remove_at(i)
 for i in range(ghosts.size()-1,-1,-1):
  ghosts[i].life-=dt
  if ghosts[i].life<=0: ghosts.remove_at(i)
 queue_redraw(); hud.queue_redraw()
func _draw() -> void:
 draw_rect(Rect2(-200,-200,arena_end+400,H+400),Color("10a9bd") if contrast>0 else Color("ff4b3d"))
 draw_rect(Rect2(-100,FLOOR,arena_end+200,H-FLOOR+50),Color("140f16"))
 draw_line(Vector2(0,FLOOR),Vector2(arena_end,FLOOR),Color("3a2024"),3)
 for g in ghosts:
  var c=Color(.07,.08,.32,g.life/.14*.28)
  for pair in [[0,1],[1,2],[1,3],[3,4],[1,5],[5,6],[0,7],[7,8],[0,9],[9,10]]:
   draw_line(g.p[pair[0]],g.p[pair[1]],c,11,true)
  draw_circle(g.p[2],12,c)
 for t in trails:
  var opacity=clampf(t.life/t.max,0,1)
  var col=Color(.57,1,.04,opacity*.65)
  # Avoid degenerate/self-intersecting polygon triangulation: use individual triangles.
  if absf((t.b-t.a).cross(t.d-t.a))>1:
   draw_colored_polygon(PackedVector2Array([t.a,t.b,t.d]),col)
  if absf((t.d-t.a).cross(t.c-t.a))>1:
   draw_colored_polygon(PackedVector2Array([t.a,t.d,t.c]),col)
  draw_line(t.b,t.d,Color(1,1,.64,opacity),2,true)
 for s in sparks:
  var col:Color=s.c; col.a=clampf(s.life/s.max,0,1)
  draw_line(s.p,s.p-s.v.normalized()*s.size*2.5,col,s.size*.55,true)
 if not sword.is_empty():
  var axis=Vector2.from_angle(sword.angle)*43
  draw_line(sword.p-axis,sword.p+axis,Color("18131e"),5,true)
  draw_line(sword.p-axis*.6,sword.p+axis,Color("fff5c5"),2,true)
