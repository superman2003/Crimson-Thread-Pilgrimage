# 角色杂技动画的离线帧

这里的 16 个 SpriteFrames 文件由原本的绘制函数生成：10 个公共动作，共 46 帧；连击终结、纹章亮相各有三套配色，共 30 帧。保留原画布、锚点、帧序、时长与调色。打包游戏只在首次调用一个动作时读取它，不在玩家按键时现场绘制。公共动作的三个纹章复用同一份纹理。

修改绘制或动作表后，从仓库根目录用 Godot 4.6.1 重新生成：

```sh
godot --headless --path godot --script "$PWD/tools/bake_hero_acrobatics.gd" -- \
  "$PWD/godot/assets/sprites/player/thread_doll_v2/baked"
godot --headless --path godot --export-pack "Linux x86_64" /tmp/crimson-hero-check.pck
godot --headless --main-pack /tmp/crimson-hero-check.pck \
  --script "$PWD/tools/verify_baked_hero_acrobatics.gd"
```

校验从独立游戏包读取实际帧，逐像素对比绘制函数，并核对动作计时、公共纹理复用与按需加载。不要移到被导出排除的 `generated_hero*` 路径。
