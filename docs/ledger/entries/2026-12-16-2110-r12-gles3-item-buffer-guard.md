## 2026-12-16：抬升 GLES3 二维实例缓冲上限防 16384 越界崩溃

- 根因：上游 Godot 4.6.1 GLES3 2D 渲染路径（`drivers/gles3/rasterizer_canvas_gles3.cpp` L663/L1336/L1553，见 `godotengine/godot#117602`）在单帧累计 2D `InstanceData` 恰好触及默认 `item_buffer_size=16384` 并发生批次切块（rollover）时，会在 `core/templates/cowdata.h:193` 抛出 `Index p_index = 1 is out of bounds (size() = 1)` 致命越界错误并触发 SIGILL。
- 修复：在 `godot/project.godot` 的 `[rendering]` 下显式设置 `gl_compatibility/item_buffer_size=65536`，将单帧 2D 实例缓冲上限由 16384 提升至 65536，避免密集 2D 场景叠加机关与氛围层时触发该上游切块崩溃。
- 验证：在 Godot 4.6 中通过 `run_godot_import.py --recovery-mode` 双轮导入，并在 `--rendering-driver opengl3 --disable-render-loop --fixed-fps 60 --audio-driver Dummy` 下验证 `rendering/gl_compatibility/item_buffer_size == 65536` 且 `Main.tscn` 第一章渲染 0 错误、0 泄漏；`build_ledger.py --validate`、`contracts.py lint`、`test_contracts.py` 与 `audit_export_contents.py` 全部通过。
