## 2026-12-04：背包剩余 19 件三段长文物品首屏短句收口（#728 C3）

- 核对 `godot/data/item_lore.json` 全量 32 件三段长文物品，扣除 `item_lore.function` 已覆盖的 6 件与既有摘要已覆盖的 `currency` 及 6 份证词后，在 `godot/data/item_use_summaries.json` 补齐剩余全部 19 件物品（6 枚 `silent_mark_*` 失声印记及 `moss_chitin`、`crown_splinter`、`pollen_filter`、`burned_banner_ash`、`final_charm_crimson_loop`、`contract_original_fragment`、`salt_page_1_3`、`living_cover_vein`、`greenhouse_song_page`、`worker_badge`、`silent_order`、`seventh_name_parts`、`redline_gate_token`）的一句话首屏用途/来源摘要，严格依据 `build_catalog.json`、`material_exchange.json`、`world_narrative.json` 与六章真实交互编写，不编造未实现机制，完整三段原文均保留在「详情」展开中。
- 在 `godot/data/ui_en_hints.json` 同步补齐全部 19 条新增中文首屏短句的英文翻译，器物名、工匠名、Boss 名与区域名与现有英文词表完全一致，且无重复键值或禁译词。
- 在 `godot/scripts/inventory_map_validation.gd` 新增 `_compact_remaining_lore_cards` 回归验证，覆盖全部 19 件新增物品及 `item_lore.json` 全量 32 件三段长文物品的首屏短句、完整详情展开/收起、跨卡片复位、`item_use_summaries`/`item_lore.function` 100% 覆盖断言及英文词表非空校验。
