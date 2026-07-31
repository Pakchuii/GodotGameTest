# 🛠️ Godot 4 自定义 3D 模型与 Mixamo 动作动画替换教程指南

本指南详细说明如何在本项目中零代码或低代码替换玩家主角模型、武器模型、敌军模型，以及如何导入与替换 FBX / GLTF / Mixamo 格式的动作动画。

---

## 目录
1. [项目模型架构与目录规范](#1-项目模型架构与目录规范)
2. [如何替换主角 3D 模型](#2-如何替换主角-3d-模型)
3. [如何导入与替换 Mixamo / FBX 动作动画](#3-如何导入与替换-mixamo--fbx-动作动画)
4. [如何替换敌军与武器模型](#4-如何替换敌军与武器模型)
5. [自动骨骼与材质适配工具原理 (`CharacterAssetUtils.gd`)](#5-自动骨骼与材质适配工具原理)

---

## 1. 项目模型架构与目录规范

在本项目中，所有外部 3D 资源均统一存放在项目根目录的 `external_assets/` 文件夹中：

```
d:/新建游戏项目/
├── external_assets/                # 外部 3D 资产根目录
│   ├── YBot/                        # 主角 Mixamo 骨骼模型 (FBX/GLTF)
│   ├── kenney_mini-characters/      # 敌军与 NPC 角色模型
│   ├── kenney_blaster-kit/          # 枪械与近战武器 GLTF 模型
│   └── kenney_space-kit/            # 场景组件模型
├── utils/
│   └── character_asset_utils.gd     # 核心工具：自动递归搜索骨骼、Mesh 与 AnimationPlayer
├── player/
│   ├── player.tscn                  # 主角场景
│   └── player.gd                    # 主角控制脚本
└── enemy/
    ├── enemy_melee.tscn             # 近战敌军场景
    └── enemy_ranged.tscn            # 远程敌军场景
```

---

## 2. 如何替换主角 3D 模型

如果您有自己制作或从 Mixamo / Sketchfab / Unity Asset Store 下载的自定义角色模型（格式支持 `.fbx`、`.gltf`、`.glb`）：

### 步骤 A：放入资产文件夹
1. 将您的模型文件（例如 `my_hero.fbx` 或 `my_hero.gltf`）复制到 `d:/新建游戏项目/external_assets/` 目录下。
2. 打开 Godot 4 引擎，引擎会自动识别并导入该 3D 模型。

### 步骤 B：在 `player.tscn` 场景中替换模型节点
1. 在 Godot 文件面板双击打开 `player/player.tscn`。
2. 在左侧节点树中找到 `Player` -> `Model` 节点。
3. 删掉旧的 `YBot` 或角色 Mesh 实例，将您的 `my_hero.fbx` 从文件面板直接**拖入 `Model` 节点下**作为子节点。
4. 保存 `player.tscn`（按 `Ctrl + S`）。

> 💡 **自动适配机制**：
> 本项目的 `CharacterAssetUtils.gd` 会在游戏启动时**自动递归检测** `Model` 子节点下的 `MeshInstance3D`、`Skeleton3D` 和 `AnimationPlayer`，无需手动在脚本中重写节点路径！

---

## 3. 如何导入与替换 Mixamo / FBX 动作动画

如果您在 Mixamo (https://www.mixamo.com/) 下载了新的动作（例如：奔跑 `Run.fbx`、射击 `Shoot.fbx`、挥剑 `Slash.fbx` 等）：

### 步骤 A：Mixamo 下载设置
在 Mixamo 下载动画时，建议勾选以下参数：
* **Format**: `FBX 7.4 (.fbx)` 或 `GLTF 2.0`
* **Skin**: 如果只想添加动作而不需要重复下载模型，选择 **`Without Skin`**；若包含模型选择 `With Skin`。
* **In Place**: 对于跑动/行走动画，**务必勾选 `In Place`**（原地播放，位理由代码控制）。

### 步骤 B：Godot 4 中的动画导入设置
1. 将下载的 `.fbx` 动画文件放入 `external_assets/`。
2. 在 Godot 左下角文件面板选中该 `.fbx` 文件。
3. 在左上角切换到 **【导入 (Import)】** 选项卡：
   * 将 `Import As` 设为 **`3D Scene`**。
   * 勾选 `Animation` -> `Storage` 设为 `Files (.res)` 或直接选择合并导入。
4. 点击 **【重新导入 (Reimport)】**。

### 步骤 C：将新动画添加至 `AnimationPlayer`
1. 打开 `player.tscn`，选中 `AnimationPlayer` 节点。
2. 在底部弹出的 **【动画 (Animation)】** 面板中：
   * 点击 `动画` $\rightarrow$ `新建 (New)`，输入动作名称（例如 `Run`、`Pistol_Shoot`、`Sword_Attack`）。
   * 将新 FBX 中的轨道复制粘贴进来，或将新的 `.res` 动画资源赋予 AnimationPlayer 的 Library 中。
3. 常见动画命名参照表：

| 动作类型 | 建议 AnimationPlayer 内部名称 | 触发代码位置 |
| :--- | :--- | :--- |
| 站立空闲 | `Idle` | `player.gd` 中 `_update_character_animation()` |
| 跑步移动 | `Run` / `Walk` | `player.gd` 中 `_update_character_animation()` |
| 战术翻滚 | `Roll` / `Dash` | `player.gd` 中 `_start_dash()` |
| 挥剑攻击 | `Sword_Attack` | `player.gd` 中 `_greatsword_attack()` |
| 换弹动作 | `Pistol_Reload` | `player.gd` 中 `_start_reload()` |

---

## 4. 如何替换敌军与武器模型

### A. 替换枪械/刀剑武器 3D 模型
1. 将枪械 GLTF/OBJ 模型放入 `external_assets/kenney_blaster-kit/`。
2. 打开 `player.gd`，搜索 `_update_weapon_mesh()` 函数：
```gdscript
# 示例：修改主武器 RIFLE 加载的模型路径
Weapon.RIFLE:
    w_mesh_path = "res://external_assets/kenney_blaster-kit/Models/GLTF format/blasterA.gltf"
```
3. 替换为您的模型路径后，游戏运行时主角手持的枪械模型将自动更新。

### B. 替换敌军 3D 模型
1. 打开敌军场景 `enemy/enemy_melee.tscn` 或 `enemy/enemy_ranged.tscn`。
2. 将 `MeshInstance3D` 的 Mesh 资源替换为您自己的角色 Mesh（或直接拖入 FBX 模型）。
3. 保存场景即可完成替换！

---

## 5. 自动骨骼与材质适配工具原理

在 `utils/character_asset_utils.gd` 中，我们编写了高度兼容的自动挂载工具：

```gdscript
# 核心方法说明：
# 1. 自动搜索子树中所有 MeshInstance3D
var meshes = CharacterAssetUtils.find_mesh_instances(model_node)

# 2. 自动搜索 AnimationPlayer 节点
var anim_player = CharacterAssetUtils.find_animation_player(model_node)

# 3. 自动搜索骨骼 Skeleton3D 节点
var skeleton = CharacterAssetUtils.find_skeleton(model_node)
```

这意味着：**无论您的 FBX 模型嵌套了多少层子节点，系统都能 100% 自动找到骨骼与网格并正确绑定运行，无需手动修改任何底层的节点索引！**
