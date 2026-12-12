extends RigidBody2D
var ink:Color
var body_pose:Array=[]
func _ready() -> void:
 collision_layer=4
 collision_mask=1
 mass=1.2
 gravity_scale=1.25
 linear_damp=.3
 angular_damp=.65
 var c=CollisionShape2D.new()
 var s=CapsuleShape2D.new()
 s.radius=13
 s.height=76
 c.shape=s
 add_child(c)
func _draw() -> void:
 if body_pose.size()<11: return
 for pair in [[0,9],[9,10],[1,5],[5,6],[0,1],[1,2],[0,7],[7,8],[1,3],[3,4]]:
  draw_line(body_pose[pair[0]],body_pose[pair[1]],ink,9,true)
 draw_circle(body_pose[2],12,ink)
