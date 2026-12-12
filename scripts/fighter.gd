extends CharacterBody2D
const Data = preload("res://scripts/moves.gd")
var game
var player:bool=false
var armed:bool=true
var hp:int=4
var face:int=1
var attack:String=""
var age:float=0.0
var stun:float=0.0
var invul:float=0.0
var cooldown:float=0.0
var buffer:String=""
var buffer_time:float=0.0
var combo:int=0
var combo_time:float=0.0
var parried:bool=false
var pose:Array=[]
var start_pose:Array=[]
var hit_ids:Array=[]
var old_a:Vector2
var old_b:Vector2
var have_old:bool=false
var tossed:bool=false
var gait:float=0.0
var dead:bool=false
var spin:float=0.0
var entry_delay:float=0.0
var ink:Color=Color("111015")
func _ready() -> void:
 collision_layer=2
 collision_mask=1
 var s=CollisionShape2D.new()
 var r=RectangleShape2D.new()
 r.size=Vector2(28,96)
 s.shape=r
 s.position=Vector2(0,-48)
 add_child(s)
 floor_snap_length=8
 pose=Data.pose("idle")
 if player:
  hp=12
  ink=Color("15194b")
 else:
  ink=Color("100e10")
func command(c:String) -> void:
 if dead: return
 buffer=c
 buffer_time=.27
func choose(c:String,dir:float) -> String:
 match c:
  "A":
   if not armed:
    return "punch" if combo%2==0 else "elbow"
   if not is_on_floor(): return "aircut"
   if absf(dir)>.2 and int(signf(dir))!=face: return "reverse"
   return ["cut","thrust","overhead"][combo%3]
  "B":
   if not is_on_floor(): return "airkick"
   return "kick" if combo%2==0 else "knee"
  "S":
   if not armed: return "grab"
   if not is_on_floor(): return "slam"
   return "upper" if game.up_held() else ("reverse" if game.down_held() else "overhead")
  "D":
   if game.down_held(): return "roll"
   if not is_on_floor(): return "flip"
   return "dashcut" if armed else "roll"
  "P": return "counter" if parried and armed else "parry"
  "T": return "toss" if armed else "catch"
  "G": return "grab"
  "F": return "finish" if armed else "grab"
  "J": return "flip"
 return c
func begin(n:String,dir:float=0.0) -> void:
 if not Data.MOVES.has(n): return
 if absf(dir)>.2 and n!="reverse": face=int(signf(dir))
 start_pose=pose.duplicate()
 attack=n
 age=0
 spin=0
 hit_ids.clear()
 have_old=false
 tossed=false
 if n=="counter": parried=false
 if n in ["roll","flip","dashcut","counter","finish"]: invul=maxf(invul,.23)
 if n in ["flip","airkick"] and is_on_floor(): velocity.y=-630
 if n=="upper" and player and is_on_floor(): velocity.y=-190
 if n=="slam" and not is_on_floor(): velocity.y=900
 if n in ["cut","thrust","overhead","reverse","punch","elbow","kick","knee","upper","aircut","dashcut"]:
  combo+=1
  combo_time=.65
 game.sound("swish" if n not in ["punch","elbow","kick","knee","grab","roll","flip","parry","catch"] else "move",randf_range(.88,1.15))
func point(i:int) -> Vector2:
 var v:Vector2=pose[i]
 var p=Vector2(v.x*face,v.y)
 if spin!=0.0:
  var pivot=Vector2(0,-22 if attack=="roll" else -45)
  p=pivot+(p-pivot).rotated(spin)
 return position+p
func blade() -> Array:
 var hand=point(4)
 var a=deg_to_rad(float(pose[11]))
 return [hand,hand+Vector2(cos(a)*face,sin(a)).rotated(spin)*85.0]
func contact_segment(kind:String) -> Array:
 if kind in ["blade","backblade"]: return blade()
 if kind=="foot": return [point(7),point(8)]
 if kind=="knee": return [point(0),point(7)]
 if kind=="grab": return [point(4),point(6)]
 return [point(3),point(4)]
func hurt(amount:int,impulse:Vector2,source,stop:float,at:Vector2) -> bool:
 if dead or invul>0: return false
 if attack=="parry" and age>=.02 and age<=.20:
  parried=true
  invul=.28
  if is_instance_valid(source):
   source.stun=.36
   source.attack=""
   source.velocity.x=-source.face*280
  game.impact(at,1,source.face if is_instance_valid(source) else face,true,.09)
  if player: game.callout="PARRY • toque DEFESA novamente"
  return false
 hp-=amount
 velocity=impulse
 attack=""
 spin=0
 buffer=""
 stun=.28 if amount<3 else .43
 game.impact(at,amount,int(signf(impulse.x)),false,stop)
 if hp<=0:
  dead=true
  game.on_death(self,impulse)
 else:
  pose=Data.pose("hurt")
 return true
func tick(dt:float,dir:float) -> void:
 if dead: return
 invul=maxf(0,invul-dt)
 stun=maxf(0,stun-dt)
 cooldown=maxf(0,cooldown-dt)
 combo_time-=dt
 if combo_time<=0: combo=0
 buffer_time-=dt
 if buffer_time<=0: buffer=""
 if not is_on_floor(): velocity.y=minf(1100,velocity.y+1850*dt)
 else: velocity.y=maxf(0,velocity.y)
 if stun>0:
  velocity.x=move_toward(velocity.x,0,900*dt)
  move_and_slide()
  queue_redraw()
  return
 if player and buffer!="":
  var can_cancel=attack==""
  if not can_cancel:
   var active:Array=Data.MOVES[attack]
   can_cancel=age>=float(active[2]) and age>=float(active[0])*.58
  if can_cancel:
   var next=choose(buffer,dir)
   buffer=""
   if next=="catch": game.recall_sword()
   begin(next,dir)
 if attack!="":
  var m:Array=Data.MOVES[attack]
  age+=dt
  var names:Array=m[3]
  var p1=Data.pose(names[0]); var p2=Data.pose(names[1]); var p3=Data.pose(names[2])
  var a0=float(m[1]); var a1=float(m[2]); var end=float(m[0]); var center=lerpf(a0,a1,.48)
  if age<a0:
   pose=Data.mix(start_pose,p1,clampf(age/maxf(a0,.001),0,1))
  elif age<center:
   pose=Data.mix(p1,p2,clampf((age-a0)/maxf(center-a0,.001),0,1))
  elif age<a1:
   pose=Data.mix(p2,p3,clampf((age-center)/maxf(a1-center,.001)*.38,0,1))
  else:
   pose=Data.mix(p2,p3,clampf(.38+.62*(age-a1)/maxf(end-a1,.001),0,1))
  if attack in ["flip","roll"]:
   spin=TAU*face*smoothstep(0.0,1.0,clampf(age/end,0,1))
  var active_now=age>=a0 and age<=a1
  var speed=float(m[8])
  if attack=="roll": velocity.x=face*speed
  elif age<a1: velocity.x=face*speed*(1.0 if active_now else .45)
  else: velocity.x=move_toward(velocity.x,0,2900*dt)
  if attack=="flip" and age<.27: velocity.x=face*speed
  var kind:String=m[4]
  if kind=="toss" and active_now and not tossed:
   tossed=true
   game.throw_sword(self)
  if kind not in ["none","parry","toss"]:
   var seg=contact_segment(kind)
   if active_now and (armed or kind not in ["blade","backblade"]):
    if kind in ["blade","backblade"] and have_old: game.trail(old_a,old_b,seg[0],seg[1],attack)
    game.sweep(self,seg[0],seg[1],old_a if have_old else seg[0],old_b if have_old else seg[1],m)
   old_a=seg[0]; old_b=seg[1]; have_old=true
  if age>=end:
   attack=""
   spin=0
   cooldown=.13 if not player else 0
 else:
  if absf(dir)>.1:
   face=int(signf(dir))
  var max_speed=325.0 if player else 225.0
  velocity.x=move_toward(velocity.x,dir*max_speed,2500*dt)
  gait+=dt*(9.5 if player else 7.5)
  if not is_on_floor(): pose=Data.pose("air")
  elif absf(velocity.x)>25:
   pose=Data.pose("run")
   var s=sin(gait*2.0)
   pose[7]=Vector2(29*s,-23-12*maxf(0,-s))
   pose[8]=Vector2(45*s,-19*maxf(0,-s))
   pose[9]=Vector2(-29*s,-23-12*maxf(0,s))
   pose[10]=Vector2(-45*s,-19*maxf(0,s))
   pose[0].y-=absf(s)*3
  else:
   pose=Data.pose("idle")
   pose[1].y+=sin(gait)*1.6
   pose[2].y+=sin(gait)*1.6
 var was_airborne=not is_on_floor()
 var impact_speed=velocity.y
 move_and_slide()
 if player and was_airborne and is_on_floor() and impact_speed>420:
  game.sound("land",.95)
  game.shake=maxf(game.shake,5.0)
 position.x=clampf(position.x,35,game.arena_end-35)
 queue_redraw()
func _draw() -> void:
 if dead or pose.is_empty(): return
 var p:Array=[]
 for i in range(11):
  p.append(point(i)-position)
 var c=ink
 if invul>0 and attack=="parry": c=Color("5cf2fa")
 draw_line(p[0],p[9],c,9,true); draw_line(p[9],p[10],c,8,true)
 draw_line(p[1],p[5],c,8,true); draw_line(p[5],p[6],c,8,true)
 draw_line(p[0],p[1],c,12,true); draw_line(p[1],p[2],c,9,true)
 draw_line(p[0],p[7],c,10,true); draw_line(p[7],p[8],c,9,true)
 draw_line(p[1],p[3],c,9,true); draw_line(p[3],p[4],c,8,true)
 for i in [0,1,3,4,5,6,7,9]: draw_circle(p[i],4,c)
 draw_circle(p[2],12,c)
 if armed:
  var b=blade(); var tip:Vector2=b[1]-position; var hand:Vector2=b[0]-position
  var d=(tip-hand).normalized()
  draw_line(hand-d*10,hand+d*7,Color("241c23"),6,true)
  draw_line(hand+d*6,tip,Color("141219"),5,true)
  draw_line(hand+d*8,tip,Color("f5efd9"),2,true)
  draw_line(hand+d*4-d.orthogonal()*8,hand+d*4+d.orthogonal()*8,Color("201a1c"),4,true)
