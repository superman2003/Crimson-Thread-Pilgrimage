extends RefCounted
const PATH := "res://data/field_contracts.json"
const LIMIT := 3
static var catalog: Array = []
static var dynamic_catalog: Array = []

static func _ensure_loaded() -> void:
	if not catalog.is_empty() and not dynamic_catalog.is_empty():
		return
	var raw: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if raw is Dictionary:
		if catalog.is_empty() and raw.get("contracts") is Array:
			catalog = raw.contracts
		if dynamic_catalog.is_empty() and raw.get("dynamic_wishes") is Array:
			dynamic_catalog = raw.dynamic_wishes

static func contracts() -> Array:
	_ensure_loaded()
	return catalog.duplicate(true)

static func dynamic_wishes() -> Array:
	_ensure_loaded()
	return dynamic_catalog.duplicate(true)

static func all_contracts(include_dynamic: bool = true) -> Array:
	var combined := contracts()
	if include_dynamic:
		combined.append_array(dynamic_wishes())
	return combined

static func dynamic_contract(id: String) -> Dictionary:
	for item in dynamic_wishes():
		if String(item.get("id", "")) == id:
			return item
	return {}

static func flag(id: String, suffix: String) -> String:
	return "field_contract_" + id + "_" + suffix

static func marked(flags: Dictionary, key: String) -> bool:
	return flags.get(key) is bool and flags[key]

## These flags are applied only at the region loader's successful shrine
## arrival boundary, never while an authorization quote is still pending.
static func courier_shatter_on_shrine_arrival(flags: Dictionary) -> Dictionary:
	if not marked(flags, "courier_active"):
		return {}
	var cid := String(flags.get("courier_active_id", ""))
	var contract := dynamic_contract(cid)
	if String(contract.get("kind", "")) != "fragile_courier":
		return {}
	return {
		"courier_active": false,
		"courier_active_id": "",
		flag(cid, "accepted"): false,
		flag(cid, "shattered"): true,
	}


static func known(level: Node, region: String) -> bool:
	return String(level.config.id) == region or level.world_state.data.regions.has(region)

static func dynamic_unlocked(level: Node) -> bool:
	if level == null or not (level.get("story_flags") is Dictionary):
		return false
	var flags: Dictionary = level.story_flags
	if marked(flags, "dynamic_wishes_unlocked") or marked(flags, "courier_active"):
		return true
	for idx in range(1, 7):
		if marked(flags, "boss_down_ch%02d" % idx):
			return true
	for item in dynamic_wishes():
		var cid := String(item.get("id", ""))
		for suf in ["accepted", "claimed", "delivered", "shattered", "hunted"]:
			if marked(flags, flag(cid, suf)):
				return true
		if marked(flags, "grand_hunt_" + cid + "_retreated") or marked(flags, "grand_hunt_" + cid + "_hunted"):
			return true
	return false

static func observed(level: Node, contract: Dictionary, objective: Dictionary) -> bool:
	var obj_kind := String(objective.get("kind", ""))
	if obj_kind == "enemy":
		return marked(level.story_flags, "journal_enemy_" + String(objective.target))
	if obj_kind == "fragile_courier":
		return marked(level.story_flags, flag(String(contract.id), "delivered"))
	if obj_kind == "grand_hunt_retreat":
		var hid := String(objective.get("target", contract.get("id", "")))
		return marked(level.story_flags, "grand_hunt_" + hid + "_retreated") or marked(level.story_flags, flag(String(contract.id), "hunted"))
	if obj_kind == "grand_hunt_slay":
		var hid2 := String(objective.get("target", contract.get("id", "")))
		return marked(level.story_flags, "grand_hunt_" + hid2 + "_hunted") or marked(level.story_flags, flag(String(contract.id), "hunted"))
	var visits: Dictionary = level.visited_rooms if String(level.config.id) == String(contract.region) else level.world_state.get_region(String(contract.region)).visited_rooms
	return marked(visits, String(objective.target))

static func _step_label_for(level: Node, contract: Dictionary, objective: Dictionary, done: bool) -> String:
	if done:
		return "已记录：" + String(objective.label)
	var obj_kind := String(objective.get("kind", ""))
	if obj_kind == "fragile_courier":
		if marked(level.story_flags, flag(String(contract.id), "shattered")):
			return "信物已碎裂：返回钟龛重新接取速递"
		if marked(level.story_flags, "courier_active") and String(level.story_flags.get("courier_active_id", "")) == String(contract.id):
			return "速递护送中：" + String(objective.label)
		return String(objective.label)
	if obj_kind in ["grand_hunt_retreat", "grand_hunt_slay"]:
		return String(objective.label)
	return "巡查尚未记录的公共地点" if obj_kind == "visit" else "击败尚未登记的本区敌人"

static func _guidance_for(level: Node, contract: Dictionary, claimed: bool, complete: bool) -> String:
	if claimed:
		return "巡礼印已收入行囊，可用于工匠改制。"
	if complete:
		return "回钟龛构筑页确认登记，领取巡礼印。"
	var ckind := String(contract.get("kind", ""))
	if ckind == "fragile_courier":
		if marked(level.story_flags, flag(String(contract.id), "shattered")):
			return "易碎信物已受损碎裂；请在钟龛重新接取后无伤徒步重送。"
		return "接单后激活易碎速递状态；严禁受击扣血或跨区钟路传送。"
	if ckind == "grand_hunt":
		if marked(level.story_flags, "grand_hunt_" + String(contract.id) + "_retreated"):
			return "猎物已半血遁逃；沿地面绯红血丝追入巢穴讨伐二阶段狂暴猎物。"
		return "前往遭遇房重创精英猎物，迫使其半血撤离并追踪绯红血丝。"
	return "沿本区已知道路继续探索；此前已完成的记录也认可。"

static func _build_entry(level: Node, contract: Dictionary) -> Dictionary:
	var accepted := marked(level.story_flags, flag(String(contract.id), "accepted"))
	var claimed := marked(level.story_flags, flag(String(contract.id), "claimed"))
	var steps: Array = []
	for objective in contract.objectives:
		var done := observed(level, contract, objective)
		steps.append({"label": _step_label_for(level, contract, objective, done), "complete": done})
	var complete := steps.all(func(step): return step.complete)
	var row := {
		"id": "contract_" + String(contract.id),
		"contract_id": contract.id,
		"kind": String(contract.get("kind", "standard")),
		"title": contract.title,
		"description": contract.description,
		"record_kind": "quest",
		"status": "complete" if claimed else "active",
		"reward_claimed": claimed,
		"steps": steps,
		"guidance": _guidance_for(level, contract, claimed, complete),
		"accepted": accepted,
		"claimed": claimed,
		"ready": complete,
		"reward_name": contract.reward_name,
		"reward_currency": int(contract.get("reward_currency", 0)),
		"region": contract.region,
	}
	return row

static func dynamic_entries(level: Node, accepted_only: bool = false) -> Array:
	var result: Array = []
	for contract in dynamic_wishes():
		if not known(level, String(contract.region)):
			continue
		var accepted := marked(level.story_flags, flag(String(contract.id), "accepted"))
		if accepted_only and not accepted:
			continue
		result.append(_build_entry(level, contract))
	return result

static func entries(level: Node, accepted_only: bool = false) -> Array:
	var result: Array = []
	var source := all_contracts(dynamic_unlocked(level))
	for contract in source:
		if not known(level, String(contract.region)):
			continue
		var accepted := marked(level.story_flags, flag(String(contract.id), "accepted"))
		if accepted_only and not accepted:
			continue
		result.append(_build_entry(level, contract))
	return result

static func regions(rows: Array) -> Array[Dictionary]:
	var seen: Dictionary = {}
	var result: Array[Dictionary] = []
	for row in rows:
		var id := String(row.get("region", ""))
		if id.is_empty() or seen.has(id):
			continue
		seen[id] = true
		result.append({"id": id, "name": String(row.get("title", "")).get_slice("·", 0)})
	return result

static func browse(rows: Array, query: String, mode: int = 0, region: String = "") -> Array:
	var result: Array = []
	var tokens := query.left(80).to_lower().replace("　", " ").replace("\t", " ").replace("\n", " ").split(" ", false)
	for row in rows:
		if not region.is_empty() and row.get("region") != region:
			continue
		var accepted := marked(row, "accepted")
		var claimed := marked(row, "claimed")
		var ready := marked(row, "ready")
		if mode == 1 and (accepted or claimed):
			continue
		if mode == 2 and (not accepted or claimed):
			continue
		if mode == 3 and not claimed:
			continue
		if mode == 4 and (not accepted or not ready or claimed):
			continue
		var text := (String(row.get("title", "")) + "\n" + String(row.get("description", ""))).to_lower()
		for step in row.get("steps", []):
			text += "\n" + String(step.get("label", "")).to_lower()
		var matches := true
		for token in tokens:
			if not text.contains(token):
				matches = false
				break
		if matches:
			result.append(row.duplicate(true))
	return result

static func quote(level: Node, id: String, action: String) -> Dictionary:
	if not preload("res://scripts/field_transaction.gd").ready(level):
		return {"ok": false, "reason": "请在钟龛旁打开构筑页。"}
	var canonical: Dictionary = {}
	for contract in all_contracts(true):
		if contract.id == id and known(level, String(contract.region)):
			canonical = contract
			break
	if canonical.is_empty():
		return {"ok": false, "reason": "该契约尚不可见。"}
	var accepted := marked(level.story_flags, flag(id, "accepted"))
	var claimed := marked(level.story_flags, flag(id, "claimed"))
	var flags: Dictionary = level.story_flags.duplicate(true)
	var counts: Dictionary = level.inventory_counts.duplicate(true)
	var next_currency := int(level.currency_count)
	var ckind := String(canonical.get("kind", ""))
	var summary := ""
	if action == "accept":
		var active := 0
		for contract in all_contracts(true):
			if marked(flags, flag(String(contract.id), "accepted")) and not marked(flags, flag(String(contract.id), "claimed")):
				active += 1
		if accepted or claimed or active >= LIMIT:
			return {"ok": false, "reason": "已接取/结算，或三份进行中契约已满。"}
		if ckind == "fragile_courier" and marked(flags, "courier_active") and String(flags.get("courier_active_id", "")) != id:
			return {"ok": false, "reason": "已有另一份易碎信物正在护送中。"}
		flags[flag(id, "accepted")] = true
		if ckind == "fragile_courier":
			flags[flag(id, "shattered")] = false
			flags[flag(id, "delivered")] = false
			flags["courier_active"] = true
			flags["courier_active_id"] = id
			flags["dynamic_wishes_unlocked"] = true
			summary = "接取易碎速递「%s」：请无伤徒步送抵终点，受击或跨区快速传送将令信物碎裂。" % String(canonical.title)
		elif ckind == "grand_hunt":
			flags["dynamic_wishes_unlocked"] = true
			summary = "接取跨房大狩猎「%s」：重创猎物至半血后循绯红血丝追入巢穴讨伐。" % String(canonical.title)
		else:
			summary = "接取「%s」。此前真实探索记录也可登记；最多同时三份。" % String(canonical.title)
	elif action == "cancel":
		if not accepted or claimed:
			return {"ok": false, "reason": "只有尚未领取回礼的契约可以取消。"}
		flags[flag(id, "accepted")] = false
		if ckind == "fragile_courier" and String(flags.get("courier_active_id", "")) == id:
			flags["courier_active"] = false
			flags["courier_active_id"] = ""
		summary = "取消「%s」；探索记录不会被清除，可日后重新接取。" % String(canonical.title)
	elif action == "claim":
		if not accepted or claimed:
			return {"ok": false, "reason": "先接取契约；已结算的契约不可重复领取。"}
		for objective in canonical.objectives:
			if not observed(level, canonical, objective):
				return {"ok": false, "reason": "这份契约还有未完成的记录。"}
		var old: Variant = counts.get(canonical.reward_item, 0)
		if typeof(old) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(old)) or float(old) < 0.0 or float(old) != floor(float(old)) or float(old) > 999998.0:
			return {"ok": false, "reason": "巡礼印计数无效，未结算。"}
		counts[canonical.reward_item] = int(old) + int(canonical.reward_amount)
		var bonus_currency := maxi(0, int(canonical.get("reward_currency", 0)))
		if bonus_currency > 0 and not marked(flags, flag(id, "bounty_paid")):
			next_currency += bonus_currency
			flags[flag(id, "bounty_paid")] = true
		flags[flag(id, "claimed")] = true
		summary = "登记「%s」，收入%s × %d。不补生命、绯线或战具。" % [String(canonical.title), String(canonical.reward_name), int(canonical.reward_amount)]
	else:
		return {"ok": false, "reason": "无效契约操作。"}
	return {
		"ok": true,
		"counts": counts,
		"flags": flags,
		"currency": next_currency,
		"summary": summary,
		"fingerprint": var_to_str([id, action, canonical, level.inventory_counts, level.story_flags, level.currency_count, level.build_system.serialize()]).sha256_text(),
	}

static func perform(level: Node, id: String, action: String, fingerprint: String) -> Dictionary:
	var candidate := quote(level, id, action)
	if not candidate.ok:
		return candidate
	if fingerprint != candidate.fingerprint:
		return {"ok": false, "reason": "契约、库存或构筑已变化，请重新核对。"}
	var committed: Dictionary = preload("res://scripts/field_transaction.gd").commit(level, candidate.counts, candidate.flags, int(candidate.get("currency", level.currency_count)))
	if bool(committed.get("ok", false)) and ResourceLoader.exists("res://scripts/optional_challenges.gd", "Script"):
		var dyn_script: Variant = load("res://scripts/optional_challenges.gd")
		if dyn_script != null and dyn_script.has_method("sync_dynamic_wishes"):
			dyn_script.sync_dynamic_wishes(level)
	return committed
