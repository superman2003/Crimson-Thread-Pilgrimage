extends RefCounted
const LIMIT := 10
const SEALED_STRAND_ITEM := "sealed_resin_strand"
const SEAL_STRAND_COST := 120
const UNSEAL_STRAND_REFUND := 100
static var _recipes_cache: Array = []

static func recipes() -> Array:
    if _recipes_cache.is_empty():
        var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/material_exchange.json"))
        if parsed is Dictionary and parsed.get("recipes") is Array:
            _recipes_cache = parsed.recipes
    return _recipes_cache.duplicate(true)

static func entries(level: Node) -> Array:
    var rows: Array=[]
    for recipe in recipes():
        if recipe.region!=level.config.id:continue
        if not preload("res://scripts/field_contracts.gd").known(level,String(recipe.target_region)):continue
        rows.append(recipe)
    return rows

static func counter(value: Variant,maximum: int=999999) -> bool:
    return typeof(value) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(value)) and float(value)>=0 and float(value)==floor(float(value)) and float(value)<=maximum

static func quote(level: Node,id: String,batches: Variant) -> Dictionary:
    if not preload("res://scripts/field_transaction.gd").ready(level):return {"ok":false,"reason":"在本区真实钟龛旁打开兑换簿。"}
    if not counter(batches,LIMIT) or int(batches)<1:return {"ok":false,"reason":"一次兑换一至十份，数量须为整数。"}
    var recipe: Dictionary={}
    for row in entries(level):
        if row.id==id:recipe=row;break
    if recipe.is_empty():return {"ok":false,"reason":"当前地区尚无这条已知道路的兑换。"}
    var counts: Dictionary=level.inventory_counts.duplicate(true)
    var proof: Variant=counts.get(recipe.requires_item,0)
    if not counter(proof) or int(proof)<1:return {"ok":false,"reason":"先完成本区契约，出示巡礼印（不消耗）。"}
    for item in [recipe.input,recipe.output]:
        if not counter(counts.get(item,0)):return {"ok":false,"reason":"材料库存无效，未兑换。"}
    var spent:=int(recipe.input_amount)*int(batches);var gained:=int(recipe.output_amount)*int(batches);var cost:=int(recipe.currency)*int(batches)
    if int(counts.get(recipe.input,0))<spent:return {"ok":false,"reason":"本区材料不足。"}
    if not counter(level.currency_count,9999999) or int(level.currency_count)<cost:return {"ok":false,"reason":"松脂不足。"}
    if int(counts.get(recipe.output,0))+gained>999999:return {"ok":false,"reason":"目标材料超过保存上限。"}
    counts[recipe.input]=int(counts.get(recipe.input,0))-spent;counts[recipe.output]=int(counts.get(recipe.output,0))+gained
    var summary:="交出%s × %d、松脂 %d，换取%s × %d。巡礼印保留。" % [level._item_display_name(String(recipe.input)),spent,cost,level._item_display_name(String(recipe.output)),gained]
    return {"ok":true,"counts":counts,"money":int(level.currency_count)-cost,"summary":summary,
        "fingerprint":var_to_str([recipe,int(batches),level.config.id,level.inventory_counts,level.currency_count,level.story_flags,level.build_system.serialize()]).sha256_text()}

static func maximum(level: Node,id: String) -> Dictionary:
    # The canonical quote owns proof, capacity, stock, bell and region rules.
    # Ten is the hard per-operation bound; no preview performs a transaction.
    var first:=quote(level,id,1)
    if not first.ok:return {"ok":false,"maximum":0,"reason":first.reason}
    for batches in range(LIMIT,0,-1):
        var candidate:=quote(level,id,batches)
        if candidate.ok:return {"ok":true,"maximum":batches,"reason":"当前最多可兑换%d份。" % batches}
    return {"ok":false,"maximum":0,"reason":"当前无可兑换的份数。"}

static func perform(level: Node,id: String,batches: Variant,fingerprint: String) -> Dictionary:
    var candidate:=quote(level,id,batches)
    if not candidate.ok:return candidate
    if fingerprint!=candidate.fingerprint:return {"ok":false,"reason":"地区、库存或构筑已改变，请重新核对报价。"}
    var result:=preload("res://scripts/field_transaction.gd").commit(level,candidate.counts,level.story_flags.duplicate(true),int(candidate.money))
    if result.ok:result.reason=candidate.summary+" 已写入归途记录。"
    return result

static func quote_seal_strand(level: Node,batches: Variant=1) -> Dictionary:
    if not preload("res://scripts/field_transaction.gd").ready_shrine_or_artisan(level):return {"ok":false,"reason":"请在钟龛或工坊工匠旁封存松脂串。"}
    if not counter(batches,LIMIT) or int(batches)<1:return {"ok":false,"reason":"一次封存一至十串，数量须为整数。"}
    var counts: Dictionary=level.inventory_counts.duplicate(true)
    if not counter(counts.get(SEALED_STRAND_ITEM,0)):return {"ok":false,"reason":"串珠库存无效，未封存。"}
    var count_batches:=int(batches)
    var cost:=SEAL_STRAND_COST*count_batches
    if not counter(level.currency_count,9999999) or int(level.currency_count)<cost:return {"ok":false,"reason":"散装碎钱不足：每串需 120 枚碎钱。"}
    if int(counts.get(SEALED_STRAND_ITEM,0))+count_batches>999999:return {"ok":false,"reason":"封蜡松脂串超过保存上限。"}
    counts[SEALED_STRAND_ITEM]=int(counts.get(SEALED_STRAND_ITEM,0))+count_batches
    var summary:="交出碎钱 %d，封存为%s × %d（力竭倒下绝不掉落）。" % [cost,level._item_display_name(SEALED_STRAND_ITEM),count_batches]
    return {"ok":true,"counts":counts,"money":int(level.currency_count)-cost,"summary":summary,
        "fingerprint":var_to_str(["seal_strand",count_batches,level.config.id,level.inventory_counts,level.currency_count,level.story_flags,level.build_system.serialize()]).sha256_text()}

static func perform_seal_strand(level: Node,batches: Variant,fingerprint: String) -> Dictionary:
    var candidate:=quote_seal_strand(level,batches)
    if not candidate.ok:return candidate
    if fingerprint!=candidate.fingerprint:return {"ok":false,"reason":"地区、库存或构筑已改变，请重新核对报价。"}
    var result:=preload("res://scripts/field_transaction.gd").commit_shrine_or_artisan(level,candidate.counts,level.story_flags.duplicate(true),int(candidate.money))
    if result.ok:result.reason=candidate.summary+" 已写入归途记录。"
    return result

static func quote_unseal_strand(level: Node,batches: Variant=1) -> Dictionary:
    if not preload("res://scripts/field_transaction.gd").ready_shrine_or_artisan(level):return {"ok":false,"reason":"请在钟龛或工坊工匠旁拆封松脂串。"}
    if not counter(batches,LIMIT) or int(batches)<1:return {"ok":false,"reason":"一次拆封一至十串，数量须为整数。"}
    var counts: Dictionary=level.inventory_counts.duplicate(true)
    var held: Variant=counts.get(SEALED_STRAND_ITEM,0)
    if not counter(held) or int(held)<int(batches):return {"ok":false,"reason":"封蜡松脂串数量不足。"}
    var count_batches:=int(batches)
    var refund:=UNSEAL_STRAND_REFUND*count_batches
    if not counter(level.currency_count,9999999) or int(level.currency_count)+refund>9999999:return {"ok":false,"reason":"拆封后碎钱超过携带上限。"}
    counts[SEALED_STRAND_ITEM]=int(held)-count_batches
    var summary:="拆封%s × %d，取回碎钱 %d。" % [level._item_display_name(SEALED_STRAND_ITEM),count_batches,refund]
    return {"ok":true,"counts":counts,"money":int(level.currency_count)+refund,"summary":summary,
        "fingerprint":var_to_str(["unseal_strand",count_batches,level.config.id,level.inventory_counts,level.currency_count,level.story_flags,level.build_system.serialize()]).sha256_text()}

static func perform_unseal_strand(level: Node,batches: Variant,fingerprint: String) -> Dictionary:
    var candidate:=quote_unseal_strand(level,batches)
    if not candidate.ok:return candidate
    if fingerprint!=candidate.fingerprint:return {"ok":false,"reason":"地区、库存或构筑已改变，请重新核对报价。"}
    var result:=preload("res://scripts/field_transaction.gd").commit_shrine_or_artisan(level,candidate.counts,level.story_flags.duplicate(true),int(candidate.money))
    if result.ok:result.reason=candidate.summary+" 已写入归途记录。"
    return result
