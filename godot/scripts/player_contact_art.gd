extends RefCounted
## Cosmetic call tokens correlate one receiver invocation, including reentrant/same-frame hits.
const POLICY:=preload("res://scripts/combat_visual_policy.gd")
const ATLAS:=preload("res://assets/vfx/player_contact/player_contact.png")
const CALL_META:=&"contact_art_call_serial"
const FLASH_WINDOW:=0.035
const IVORY_CORE:=Color("fffef2")
const CRIMSON_FEATHER:=Color("ff3e55")
const GILDED_GOLD:=Color("ffd66b")
const GILDED_BRONZE:=Color("e69d35")
const SPARK_ANGLES:=[-0.68,-0.26,0.29,0.72]
const SPARK_SPEEDS:=[1.06,1.28,1.18,0.96]
const CLASH_SPARK_ANGLES:=[-2.48,-1.82,-1.04,-0.34,0.36,1.08,1.86,2.52]
const CLASH_SPARK_SPEEDS:=[1.12,0.94,1.26,1.18,1.22,0.98,1.15,1.04]

static var _add_material:CanvasItemMaterial
static var _quad:=PackedVector2Array([Vector2.ZERO,Vector2.ZERO,Vector2.ZERO,Vector2.ZERO])

static func _shared_add_material() -> CanvasItemMaterial:
	if _add_material==null:
		_add_material=CanvasItemMaterial.new()
		_add_material.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	return _add_material

static func _draw_diamond(host:Node2D,x0:float,x1:float,half_w:float,col:Color) -> void:
	var mid:=(x0+x1)*0.5
	_quad[0]=Vector2(x1,0.0)
	_quad[1]=Vector2(mid,half_w)
	_quad[2]=Vector2(x0,0.0)
	_quad[3]=Vector2(mid,-half_w)
	host.draw_colored_polygon(_quad,col)

static func begin_receiver_call(receiver:Node) -> int:
	var serial:=int(receiver.get_meta(CALL_META,0))+1
	receiver.set_meta(CALL_META,serial)
	return serial

static func reduced_for(tree:SceneTree) -> bool:
	var player:=tree.get_first_node_in_group("player")
	if player!=null:
		if player.has_method("_reduced_flash_enabled") and bool(player.call("_reduced_flash_enabled")):
			return true
		if not bool(player.get_meta("accessibility",{}).get("flash_enabled",true)):
			return true
	var a11y:=tree.root.get_node_or_null("AccessibilityState") if tree!=null and tree.root!=null else null
	if a11y!=null and (a11y.get("reduced_flash")==true or a11y.get("flash_enabled")==false):
		return true
	return false

static func clear_player(player:Node) -> void:
	if is_instance_valid(player):
		var blade_arc:=player.get_node_or_null("PlayerBladeArc")
		if blade_arc!=null and blade_arc.has_method("deactivate"):
			blade_arc.deactivate()
	if not player.is_inside_tree():return
	for group in [POLICY.CONTACT_GROUP,POLICY.ACTION_TRACE_GROUP]:
		for node in player.get_tree().get_nodes_in_group(group):
			if int(node.get_meta("contact_player_id",0))==player.get_instance_id():node.visible=false;node.queue_free()
	for node in player.get_tree().get_nodes_in_group(POLICY.SECONDARY_GROUP):
		if node.has_meta("delivered_skill_art") and node.owner_ref.get_ref()==player:node.visible=false;node.queue_free()

static func clear_receiver(receiver:Node) -> void:
	if not receiver.is_inside_tree():return
	for node in receiver.get_tree().get_nodes_in_group(POLICY.CONTACT_GROUP):
		if node.has_meta("delivered_contact_art") and int(node.get_meta("receiver_id",0))==receiver.get_instance_id():node.visible=false;node.queue_free()

static func receiver_hit(receiver:Node2D,direction:int,serial:int) -> Node2D:
	if not receiver.is_inside_tree():return null
	var node:=ReceiverContact.new();node.name="HitSpark";node.owner_ref=weakref(receiver);node.paint=paint_contact;node.read_reduced=reduced_for;node.strike_direction=Vector2(direction,0);node.length=20 if receiver.is_boss else 17
	node.reduced_flash=reduced_for(receiver.get_tree());node.material=null if node.reduced_flash else _shared_add_material()
	node.set_meta("delivered_contact_art",true);node.set_meta("receiver_id",receiver.get_instance_id());node.set_meta("receiver_call",serial)
	if not POLICY.attach_contact(receiver,node):return null
	node.position=Vector2(-24*direction,-30)
	return node

static func refine_receiver(receiver:Node2D,serial:int,point:Vector2,direction:Vector2,_animation:StringName,_preferences:Dictionary) -> Node2D:
	if not is_instance_valid(receiver) or not receiver.is_inside_tree():return null
	for node in receiver.get_tree().get_nodes_in_group(POLICY.CONTACT_GROUP):
		if node.has_meta("delivered_contact_art") and not node.is_queued_for_deletion() and int(node.get_meta("receiver_id",0))==receiver.get_instance_id() and int(node.get_meta("receiver_call",-1))==serial:
			node.global_position=point;node.strike_direction=direction.normalized() if not direction.is_zero_approx() else Vector2.RIGHT
			node.refined=true
			return node
	# A rejected/cancelled/budget-dropped receiver event must not become a new mark.
	return null

static func frame_index(age:float,lifetime:float,reduced:bool) -> int:
	return 3 if reduced else mini(5,int(maxf(0,age)*6/maxf(.001,lifetime)))

static func paint_contact(host:Node2D,age:float,lifetime:float,direction:Vector2,length:float,reduced:bool) -> void:
	var life:=maxf(.001,lifetime)
	var t:=clampf(age/life,0.0,1.0)
	var safe_dir:=direction.normalized() if (direction.is_finite() and not direction.is_zero_approx()) else Vector2.RIGHT
	var angle:=safe_dir.angle()
	if reduced:
		if host.material!=null:
			host.material=null
		var low_alpha:float=.46*clampf(1.0-t,0.0,1.0)
		var low_size:=length*2.0
		host.draw_set_transform(Vector2.ZERO,angle)
		host.draw_texture_rect_region(ATLAS,Rect2(-low_size*0.5,-low_size*0.5,low_size,low_size),Rect2(3.0*192.0,384.0,192.0,192.0),Color(1.0,1.0,1.0,low_alpha))
		host.draw_set_transform(Vector2.ZERO)
		return

	var add_mat:=_shared_add_material()
	if host.material!=add_mat:
		host.material=add_mat

	# 1. Elastic elliptical impact air-shockwave ring (0..75% lifetime: 8px -> length * 2.4, width 2.2 -> 0.5).
	if t<0.75:
		var wt:=t/0.75
		var ease_w:=1.0-pow(1.0-wt,2.6)
		var ring_r:=lerpf(8.0,length*2.4,ease_w)
		var ring_w:=lerpf(2.2,0.5,wt)
		var ring_a:=0.34*pow(1.0-wt,1.85)
		host.draw_set_transform(Vector2.ZERO,angle,Vector2(0.74,1.12))
		host.draw_arc(Vector2.ZERO,ring_r,0.0,TAU,32,Color(1.0,0.72,0.76,ring_a),ring_w,false)

	# 2. Enlarged & brightened hand-drawn starburst (Row 2 y=384, size = length * 2.8: 48px mob / 56px boss).
	var burst_size:=length*2.8
	var burst_alpha:=0.92*clampf(1.0-t*0.88,0.0,1.0)
	host.draw_set_transform(Vector2.ZERO,angle,Vector2.ONE)
	host.draw_texture_rect_region(
		ATLAS,
		Rect2(-burst_size*0.5,-burst_size*0.5,burst_size,burst_size),
		Rect2(frame_index(age,life,false)*192.0,384.0,192.0,192.0),
		Color(1.12,1.04,1.02,burst_alpha)
	)

	# 3. Four analytic flying needle sparks shooting outward and tapering to a point.
	var spark_fade:=(1.0-t)*(1.0-t)
	if spark_fade>0.01:
		var sp:=1.0-pow(1.0-t,2.2)
		for i in range(4):
			var s_angle:float=angle+float(SPARK_ANGLES[i])
			var s_speed:float=float(SPARK_SPEEDS[i])
			var dist:=lerpf(length*0.32,length*2.65*s_speed,sp)
			var s_len:=length*lerpf(0.86,0.18,t)
			var s_w:=lerpf(1.65,0.42,t)
			host.draw_set_transform(Vector2.ZERO,s_angle,Vector2.ONE)
			_draw_diamond(host,dist-s_len*0.55,dist+s_len*0.45,s_w*1.45,Color(CRIMSON_FEATHER.r,CRIMSON_FEATHER.g,CRIMSON_FEATHER.b,0.72*spark_fade))
			_draw_diamond(host,dist-s_len*0.35,dist+s_len*0.55,s_w*0.82,Color(IVORY_CORE.r,IVORY_CORE.g,IVORY_CORE.b,0.92*spark_fade))

	# 4. 0..35ms wall-clock razor cross flash-split: main lance (length * 3.6) + perpendicular cross glint (length * 1.75) + diagonal X-glint.
	if age<FLASH_WINDOW:
		var ft:=clampf(1.0-age/FLASH_WINDOW,0.0,1.0)
		var main_span:=length*3.6*(0.82+0.18*ft)
		var cross_span:=length*1.75*(0.78+0.22*ft)
		var diag_span:=length*1.35*ft
		host.draw_set_transform(Vector2.ZERO,angle,Vector2.ONE)
		_draw_diamond(host,-main_span*0.44,main_span*0.56,maxf(3.0,length*0.27)*ft,Color(CRIMSON_FEATHER.r,CRIMSON_FEATHER.g,CRIMSON_FEATHER.b,0.92*ft))
		_draw_diamond(host,-main_span*0.40,main_span*0.60,maxf(1.35,length*0.11)*ft,Color(IVORY_CORE.r,IVORY_CORE.g,IVORY_CORE.b,0.98*ft))
		host.draw_set_transform(Vector2.ZERO,angle+PI*0.5,Vector2.ONE)
		_draw_diamond(host,-cross_span*0.5,cross_span*0.5,maxf(2.1,length*0.17)*ft,Color(CRIMSON_FEATHER.r,CRIMSON_FEATHER.g,CRIMSON_FEATHER.b,0.84*ft))
		_draw_diamond(host,-cross_span*0.46,cross_span*0.46,maxf(1.0,length*0.08)*ft,Color(IVORY_CORE.r,IVORY_CORE.g,IVORY_CORE.b,0.95*ft))
		for diag_sign in [-1.0,1.0]:
			host.draw_set_transform(Vector2.ZERO,angle+diag_sign*PI*0.25,Vector2.ONE)
			_draw_diamond(host,-diag_span*0.5,diag_span*0.5,maxf(0.85,length*0.06)*ft,Color(IVORY_CORE.r,IVORY_CORE.g,IVORY_CORE.b,0.74*ft))

	host.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

static func spawn_blade_clash(host:Node2D,world_point:Vector2,direction:Vector2) -> Node2D:
	if not is_instance_valid(host) or not host.is_inside_tree() or host.is_queued_for_deletion():return null
	var node:=BladeClashSpark.new()
	node.name="BladeClashSpark"
	node.owner_ref=weakref(host)
	node.paint=paint_blade_clash
	node.read_reduced=reduced_for
	node.strike_direction=direction.normalized() if (direction.is_finite() and not direction.is_zero_approx()) else Vector2.RIGHT
	node.length=24.0
	node.reduced_flash=reduced_for(host.get_tree())
	node.material=null if node.reduced_flash else _shared_add_material()
	node.top_level=true
	node.set_meta("blade_clash_spark",true)
	node.set_meta("contact_player_id",host.get_instance_id())
	if not POLICY.attach_contact(host,node):return null
	node.global_position=world_point
	return node

static func paint_blade_clash(host:Node2D,age:float,lifetime:float,direction:Vector2,length:float,reduced:bool) -> void:
	var life:=maxf(.001,lifetime)
	var t:=clampf(age/life,0.0,1.0)
	var safe_dir:=direction.normalized() if (direction.is_finite() and not direction.is_zero_approx()) else Vector2.RIGHT
	var angle:=safe_dir.angle()
	if reduced:
		if host.material!=null:host.material=null
		var low_alpha:float=.44*clampf(1.0-t,0.0,1.0)
		var low_size:=length*2.2
		host.draw_set_transform(Vector2.ZERO,angle)
		host.draw_texture_rect_region(ATLAS,Rect2(-low_size*0.5,-low_size*0.5,low_size,low_size),Rect2(3.0*192.0,384.0,192.0,192.0),Color(GILDED_GOLD.r,GILDED_GOLD.g,GILDED_GOLD.b,low_alpha))
		host.draw_set_transform(Vector2.ZERO)
		return
	var add_mat:=_shared_add_material()
	if host.material!=add_mat:host.material=add_mat
	# 1. Twin gilded shockwave rings.
	if t<0.85:
		var wt:=t/0.85
		var ease_w:=1.0-pow(1.0-wt,2.5)
		var ring_r:=lerpf(10.0,length*3.1,ease_w)
		var ring_a:=0.52*pow(1.0-wt,1.65)
		host.draw_set_transform(Vector2.ZERO,angle,Vector2(0.84,1.16))
		host.draw_arc(Vector2.ZERO,ring_r,0.0,TAU,36,Color(GILDED_GOLD.r,GILDED_GOLD.g,GILDED_GOLD.b,ring_a),lerpf(2.8,0.6,wt),false)
		host.draw_arc(Vector2.ZERO,ring_r*0.72,0.0,TAU,28,Color(IVORY_CORE.r,IVORY_CORE.g,IVORY_CORE.b,ring_a*0.78),lerpf(1.6,0.4,wt),false)
	# 2. Gilded hand-drawn starburst core.
	var burst_size:=length*3.15
	var burst_alpha:=0.96*clampf(1.0-t*0.86,0.0,1.0)
	host.draw_set_transform(Vector2.ZERO,angle,Vector2.ONE)
	host.draw_texture_rect_region(ATLAS,Rect2(-burst_size*0.5,-burst_size*0.5,burst_size,burst_size),Rect2(frame_index(age,life,false)*192.0,384.0,192.0,192.0),Color(1.16,1.06,0.82,burst_alpha))
	# 3. Eight outward-flying ivory/gilded metal sparks.
	var spark_fade:=(1.0-t)*(1.0-t)
	if spark_fade>0.01:
		var sp:=1.0-pow(1.0-t,2.3)
		for i in range(CLASH_SPARK_ANGLES.size()):
			var s_angle:float=angle+float(CLASH_SPARK_ANGLES[i])
			var s_speed:float=float(CLASH_SPARK_SPEEDS[i])
			var dist:=lerpf(length*0.28,length*3.05*s_speed,sp)
			var s_len:=length*lerpf(0.95,0.22,t)
			var s_w:=lerpf(1.9,0.45,t)
			host.draw_set_transform(Vector2.ZERO,s_angle,Vector2.ONE)
			_draw_diamond(host,dist-s_len*0.55,dist+s_len*0.48,s_w*1.5,Color(GILDED_BRONZE.r,GILDED_BRONZE.g,GILDED_BRONZE.b,0.82*spark_fade))
			_draw_diamond(host,dist-s_len*0.35,dist+s_len*0.58,s_w*0.85,Color(IVORY_CORE.r,IVORY_CORE.g,IVORY_CORE.b,0.96*spark_fade))
	# 4. Twin-cross (orthogonal + 45 deg diagonal X) ivory/gilded clash flash!
	if age<0.075:
		var ft:=clampf(1.0-age/0.075,0.0,1.0)
		var main_span:=length*4.2*(0.78+0.22*ft)
		var perp_span:=length*2.6*(0.74+0.26*ft)
		var x_span:=length*3.0*(0.75+0.25*ft)
		host.draw_set_transform(Vector2.ZERO,angle,Vector2.ONE)
		_draw_diamond(host,-main_span*0.5,main_span*0.5,maxf(3.4,length*0.28)*ft,Color(GILDED_GOLD.r,GILDED_GOLD.g,GILDED_GOLD.b,0.92*ft))
		_draw_diamond(host,-main_span*0.46,main_span*0.46,maxf(1.5,length*0.12)*ft,Color(IVORY_CORE.r,IVORY_CORE.g,IVORY_CORE.b,0.98*ft))
		host.draw_set_transform(Vector2.ZERO,angle+PI*0.5,Vector2.ONE)
		_draw_diamond(host,-perp_span*0.5,perp_span*0.5,maxf(2.6,length*0.20)*ft,Color(GILDED_GOLD.r,GILDED_GOLD.g,GILDED_GOLD.b,0.86*ft))
		_draw_diamond(host,-perp_span*0.46,perp_span*0.46,maxf(1.2,length*0.09)*ft,Color(IVORY_CORE.r,IVORY_CORE.g,IVORY_CORE.b,0.96*ft))
		for diag_sign in [-1.0,1.0]:
			host.draw_set_transform(Vector2.ZERO,angle+diag_sign*PI*0.25,Vector2.ONE)
			_draw_diamond(host,-x_span*0.5,x_span*0.5,maxf(2.2,length*0.16)*ft,Color(GILDED_BRONZE.r,GILDED_BRONZE.g,GILDED_BRONZE.b,0.84*ft))
			_draw_diamond(host,-x_span*0.45,x_span*0.45,maxf(1.0,length*0.08)*ft,Color(IVORY_CORE.r,IVORY_CORE.g,IVORY_CORE.b,0.95*ft))
	host.draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE)

static func supported_slash(player:Node) -> bool:
	return String(player.active_skill.get("id","")) in ["cleave","crosscut"] or String(player.active_skill.get("kind","")) == "crosscut" or (player.active_skill.is_empty() and player.current_attack==&"attack_2" and player._crest()=="bell")

static func skill_slash(player:Node2D) -> Node2D:
	if player.attack_timer<=0 or player.hp<=0 or not supported_slash(player):return null
	var skill_id := String(player.active_skill.get("id",""))
	var skill_kind := String(player.active_skill.get("kind",""))
	var is_crosscut: bool = not player.active_skill.is_empty() and (skill_id=="crosscut" or skill_kind=="crosscut")
	var raw_bell_spent: Variant = player.get("attack_bell_pressure_spent")
	var bell_pressure_spent: int = int(raw_bell_spent) if raw_bell_spent != null and player.active_skill.is_empty() and player.current_attack==&"attack_2" else 0
	var is_empowered: bool = (not player.active_skill.is_empty() and bool(player.active_skill.get("empowered",false))) or bell_pressure_spent>0
	var scale_mult:=1.0
	if skill_id=="cleave" and is_empowered:
		scale_mult=clampf(float(player.attack_range)/115.0,1.15,1.22)
	elif bell_pressure_spent>0:
		scale_mult=lerpf(1.12,1.22,clampf(float(bell_pressure_spent)/2.0,0.5,1.0))
	elif is_crosscut and is_empowered:
		scale_mult=1.15
	var node:=SkillSlash.new();node.name="SkillSlashVfx";node.owner_ref=weakref(player);node.direction=player.current_attack_direction;node.position=player._attack_center_offset();node.z_index=60;node.add_material=_shared_add_material()
	node.reduced=not bool(player.get_meta("accessibility",{}).get("flash_enabled",true))
	if player.has_method("_reduced_flash_enabled") and bool(player.call("_reduced_flash_enabled")):
		node.reduced=true
	node.empowered=is_empowered;node.mirror_rear=is_crosscut;node.slash_scale=scale_mult
	node.set_meta("delivered_skill_art",true)
	var sprite:=Sprite2D.new();sprite.name="DeliveredSlashCel";sprite.texture=ATLAS;sprite.region_enabled=true;sprite.scale=Vector2.ONE*(132.0/192.0)*scale_mult;sprite.show_behind_parent=true
	if is_crosscut:
		sprite.position=Vector2(24.0,0.0)
	node.art=sprite;node.add_child(sprite);node.update_frame()
	# Controller plus drawable retain the original two-unit secondary cost.
	return node if POLICY.attach_secondary(player,node,&"state",player) else null

class ReceiverContact extends Node2D:
	var owner_ref:WeakRef
	var strike_direction:=Vector2.RIGHT
	var length:=17.0
	var reduced_flash:=false
	var refined:=false
	var age:=0.0
	var sampled:=false
	var paint:Callable
	var read_reduced:Callable
	func _process(delta:float) -> void:
		if is_queued_for_deletion():return
		var receiver:Node=owner_ref.get_ref()
		if not is_instance_valid(receiver) or receiver.is_queued_for_deletion():visible=false;queue_free();return
		if receiver.combat_visuals_paused:return
		var wall_dt:=maxf(0.0,delta)/maxf(Engine.time_scale,0.001) if is_finite(delta) else 0.0
		if sampled:age+=wall_dt
		else:sampled=true
		if age>=.16:visible=false;queue_free();return
		reduced_flash=bool(read_reduced.call(get_tree()));queue_redraw()
	func _draw() -> void:paint.call(self,age,.16,strike_direction,length,reduced_flash)

class BladeClashSpark extends Node2D:
	var owner_ref:WeakRef
	var strike_direction:=Vector2.RIGHT
	var length:=24.0
	var reduced_flash:=false
	var age:=0.0
	var sampled:=false
	var paint:Callable
	var read_reduced:Callable
	func _process(delta:float) -> void:
		if is_queued_for_deletion():return
		var host:Node=owner_ref.get_ref()
		if not is_instance_valid(host) or host.is_queued_for_deletion():visible=false;queue_free();return
		if host.get("ui_input_locked")==true or host.get("combat_visuals_paused")==true:return
		var wall_dt:=maxf(0.0,delta)/maxf(Engine.time_scale,0.001) if is_finite(delta) else 0.0
		if sampled:age+=wall_dt
		else:sampled=true
		if age>=.20:visible=false;queue_free();return
		reduced_flash=bool(read_reduced.call(get_tree()));queue_redraw()
	func _draw() -> void:paint.call(self,age,.20,strike_direction,length,reduced_flash)

class SkillSlash extends Node2D:
	var owner_ref:WeakRef
	var direction:=Vector2.RIGHT
	var art:Sprite2D
	var add_material:Material
	var reduced:=false
	var empowered:=false
	var mirror_rear:=false
	var slash_scale:=1.0
	var age:=0.0
	var sampled:=false
	func update_frame() -> void:
		var cel:=3 if reduced else mini(5,int(age*6/.22))
		var fade:=clampf((.22-age)/.05,0,1)
		var alpha:=(.35 if reduced else .8)*fade
		art.region_rect=Rect2(cel*192,0,192,192)
		art.modulate=Color(1.0,0.86,0.62,alpha) if empowered else Color(1,1,1,alpha)
		rotation=direction.angle()
		var target_mat:Material=null if reduced else add_material
		if material!=target_mat:
			material=target_mat
		queue_redraw()
	func _draw() -> void:
		if art==null:
			return
		var size:=132.0*slash_scale
		if reduced:
			if mirror_rear:
				draw_set_transform(Vector2(-24.0,0.0),0.0,Vector2(-1.0,-1.0))
				draw_texture_rect_region(ATLAS,Rect2(-size*0.5,-size*0.5,size,size),art.region_rect,art.modulate)
				draw_set_transform(Vector2.ZERO)
			return
		var cel:=mini(5,int(age*6/.22))
		var fade:=clampf((.22-age)/.05,0,1)
		if fade<=0.001:
			return
		var src:=Rect2(cel*192.0,0.0,192.0,192.0)
		var core_col:=Color(1.0,0.92,0.76,0.44*fade) if empowered else Color(1.0,0.95,0.88,0.44*fade)
		var front_pos:=Vector2(24.0,0.0) if mirror_rear else Vector2.ZERO
		draw_texture_rect_region(ATLAS,Rect2(front_pos.x-size*0.5,front_pos.y-size*0.5,size,size),src,core_col)
		if mirror_rear:
			draw_set_transform(Vector2(-24.0,0.0),0.0,Vector2(-1.0,-1.0))
			draw_texture_rect_region(ATLAS,Rect2(-size*0.5,-size*0.5,size,size),src,art.modulate)
			draw_texture_rect_region(ATLAS,Rect2(-size*0.5,-size*0.5,size,size),src,core_col)
			draw_set_transform(Vector2.ZERO)
	func _process(delta:float) -> void:
		var player:Node=owner_ref.get_ref()
		if not is_instance_valid(player) or player.is_queued_for_deletion() or player.hp<=0 or player.hurt_timer>0 or player.ui_input_locked or player.attack_timer<=0:visible=false;queue_free();return
		var wall_dt:=maxf(0.0,delta)/maxf(Engine.time_scale,0.001) if is_finite(delta) else 0.0
		if sampled:age+=wall_dt
		else:sampled=true
		if age>=.22:visible=false;queue_free();return
		reduced=not bool(player.get_meta("accessibility",{}).get("flash_enabled",true))
		if player.has_method("_reduced_flash_enabled") and bool(player.call("_reduced_flash_enabled")):
			reduced=true
		update_frame()
