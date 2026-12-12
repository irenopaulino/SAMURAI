extends Control
var game
var touches:Dictionary={}
var joy_id:int=-1
var joy_center=Vector2(113,550)
var joy=Vector2.ZERO
var buttons={
 "A":[Vector2(1030,548),44,"CORTE","J"],
 "B":[Vector2(930,568),39,"CORPO","K"],
 "S":[Vector2(1083,452),37,"FORTE","L"],
 "D":[Vector2(822,568),39,"DASH","SHIFT"],
 "P":[Vector2(980,452),37,"DEFESA","I"],
 "J":[Vector2(875,452),34,"PULO","ESP"],
 "T":[Vector2(755,452),31,"ESPADA","U"],
 "G":[Vector2(710,550),31,"AGARRAR","O"],
 "F":[Vector2(650,452),31,"FINAL","F"]
}
func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE
func _input(e:InputEvent) -> void:
 if e is InputEventScreenTouch:
  if e.pressed: touch_down(e.index,e.position)
  else: touch_up(e.index)
 elif e is InputEventScreenDrag and e.index==joy_id: set_joy(e.position)
 elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and not OS.has_feature("mobile"):
  if e.pressed: touch_down(-2,e.position)
  else: touch_up(-2)
 elif e is InputEventMouseMotion and joy_id==-2: set_joy(e.position)
func touch_down(i:int,p:Vector2) -> void:
 if Rect2(1000,12,140,34).has_point(p): game.issue("R"); return
 if Rect2(810,12,175,34).has_point(p): game.issue("MODE"); return
 if p.x<310 and p.y>395 and joy_id==-1:
  joy_id=i; joy_center=Vector2(clampf(p.x,75,220),clampf(p.y,480,575)); set_joy(p); return
 for id in buttons:
  var b=buttons[id]
  if p.distance_to(b[0])<=float(b[1])+9:
   touches[i]=id; game.issue(id); return
func touch_up(i:int) -> void:
 if i==joy_id:
  joy_id=-1; joy=Vector2.ZERO; game.touch_dir=Vector2.ZERO; joy_center=Vector2(113,550)
 touches.erase(i)
func set_joy(p:Vector2) -> void:
 joy=(p-joy_center).limit_length(58); game.touch_dir=joy/58
func txt(p:Vector2,s:String,size:int,c:Color=Color("fff2df")) -> void:
 draw_string(ThemeDB.fallback_font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)
func centered(p:Vector2,s:String,size:int,c:Color) -> void:
 var w=ThemeDB.fallback_font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
 txt(p-Vector2(w*.5,0),s,size,c)
func _draw() -> void:
 if not is_instance_valid(game.hero): return
 if game.flash>0:
  draw_rect(Rect2(0,0,1152,648),Color(1,1,.76,minf(.22,game.flash*1.6)))
 txt(Vector2(26,34),"RONIN / COMBAT LAB",21)
 for i in range(12):
  draw_rect(Rect2(27+i*17,48,14,8),Color("eaff93") if i<game.hero.hp else Color(.15,.06,.10,.55))
 txt(Vector2(26,82),"ESPADA" if game.hero.armed else "DESARMADO  •  aproxime-se da lâmina",14)
 txt(Vector2(420,34),"%02d / 16  •  %05.1fs"%[game.kills,game.elapsed],21)
 txt(Vector2(820,34),"TREINO: "+("ON" if game.practice else "OFF"),15)
 txt(Vector2(1012,34),"REINICIAR [R]",15)
 if game.hero.combo>1: txt(Vector2(26,118),"%dx SEQUÊNCIA"%game.hero.combo,26,Color("eaff93"))
 if game.hero.parried: centered(Vector2(576,105),"PARRY!  DEFESA NOVAMENTE PARA CONTRA-ATACAR",20,Color("eaff93"))
 if game.won or game.hero.dead:
  draw_rect(Rect2(0,170,1152,160),Color(.07,.04,.08,.82))
  centered(Vector2(576,230),"ARENA CONCLUÍDA" if game.won else "DERROTA",40,Color.WHITE)
  centered(Vector2(576,273),"Toque REINICIAR ou R",22,Color.WHITE)
 elif game.spawned>=16: centered(Vector2(576,75),"DUELO FINAL",18,Color("eaff93"))
 var white=Color(1,1,1,.55); var dark=Color(.06,.04,.09,.64)
 draw_circle(joy_center,66,dark); draw_arc(joy_center,66,0,TAU,48,white,2,true)
 draw_circle(joy_center+joy,26,Color(.95,.94,.86,.50))
 for id in buttons:
  var b=buttons[id]; var p:Vector2=b[0]; var r:float=b[1]
  var held=touches.values().has(id)
  draw_circle(p,r,Color(.5,.6,.16,.85) if held else dark)
  draw_arc(p,r,0,TAU,40,white,1.5,true)
  centered(p+Vector2(0,3),b[2],12,Color.WHITE)
  centered(p+Vector2(0,18),b[3],10,Color(1,1,1,.55))
