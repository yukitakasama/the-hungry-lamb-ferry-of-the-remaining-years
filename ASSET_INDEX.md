# 素材索引（ASSET_INDEX）

本仓库以 **MIT** 许可开源的是源码、场景、Shader、工具与测试；**所有素材文件与游戏剧情内容不随仓库分发，也不在 MIT 许可范围内**。
本文件及其机器可读版本 `docs/assets.manifest.json` 用**仓库根目录相对路径**列出运行与协作所需的本地素材，方便协作者和 AI agent 在不同机器上定位、补齐与校验。

## 使用方式

1. 在仓库根目录下按下方相对路径放入本地私有素材；目录结构与路径必须一致。
2. 运行 `python tools/verify_assets.py` 校验所有必需素材的存在性、字节数与 SHA-256。
3. 素材文件已被 `.gitignore` 排除；**不要**使用 `git add -f` 把素材、剧情文本、导入缓存或构建产物提交到仓库。
4. 替换或新增素材后，在具备本地完整素材的机器上运行 `python tools/build_asset_index.py` 重新生成本索引与清单。
5. 需要生成 `chapter.json` 时，运行 `python tools/build_prologue_vn_data.py --check` 或重新生成；其私有输入见“私有内容输入”。

## 汇总

- 必需运行素材：`129` 个（含 `chapter.json` 与应用图标）
- 可选/未引用本地素材：`87` 个
- 历史遗留素材：`2` 个
- 机器可读清单：`docs/assets.manifest.json`（完整 SHA-256、引用文件、来源映射）

## 必需运行素材（相对仓库根目录）

### “继续旅途”界面素材

| 相对路径 | 规格 | 字节 | SHA-256（前12位） | 用途 / 来源 |
|---|---|---:|---|---|
| `project/assets/ui/continue/continue_background_clean.png` | 1920×1080 RGB | 1408158 | `910edba025df` | “继续旅途”界面背景；引用：`project/scenes/continue_screen.tscn` |
| `project/assets/ui/continue/continue_reference.png` | 1920×1080 RGBA | 1361440 | `2e02a70f0f6b` | 图 3 去黑边 1920×1080 还原参考底图（场景必需资源）；引用：`project/scenes/continue_screen.tscn` |

### “驻足回想”界面素材

| 相对路径 | 规格 | 字节 | SHA-256（前12位） | 用途 / 来源 |
|---|---|---:|---|---|
| `project/assets/ui/extra/extra_button_allbg_click.png` | 84×67 RGBA | 3346 | `130ba0143b8b` | “驻足回想”界面素材：extra_button_allbg_click.png；引用：`project/scenes/extra_screen.tscn` |
| `project/assets/ui/extra/extra_button_allbg_confirm.png` | 84×67 RGBA | 6787 | `997124d03bdf` | “驻足回想”界面素材：extra_button_allbg_confirm.png；引用：`project/scenes/continue_screen.tscn`, `project/scripts/ui/continue_screen.gd`, `project/scripts/ui/story_saveload_panel.gd` |
| `project/assets/ui/extra/extra_button_allbg_normal.png` | 84×67 RGBA | 2663 | `011f1dc75862` | “驻足回想”界面素材：extra_button_allbg_normal.png；引用：`project/scenes/continue_screen.tscn`, `project/scripts/ui/continue_screen.gd`, `project/scripts/ui/story_saveload_panel.gd` |
| `project/assets/ui/extra/extra_button_back_click.png` | 201×73 RGBA | 8079 | `035cb0da931a` | “驻足回想”界面素材：extra_button_back_click.png；引用：`project/scenes/extra_screen.tscn`, `project/scenes/story_backlog_panel.tscn`, `project/scenes/story_plotmap_panel.tscn` |
| `project/assets/ui/extra/extra_button_back_normal.png` | 201×73 RGBA | 6650 | `23b05193dd49` | “驻足回想”界面素材：extra_button_back_normal.png；引用：`project/scenes/extra_screen.tscn`, `project/scenes/story_backlog_panel.tscn`, `project/scenes/story_plotmap_panel.tscn` |
| `project/assets/ui/extra/extra_button_gallery_click.png` | 201×73 RGBA | 10326 | `1f5ed79110fc` | “驻足回想”界面素材：extra_button_gallery_click.png；引用：`project/scenes/extra_screen.tscn` |
| `project/assets/ui/extra/extra_button_gallery_normal.png` | 201×73 RGBA | 8826 | `5153af3531ec` | “驻足回想”界面素材：extra_button_gallery_normal.png；引用：`project/scenes/extra_screen.tscn` |
| `project/assets/ui/extra/extra_button_music_click.png` | 201×73 RGBA | 10241 | `eddb511d1a8d` | “驻足回想”界面素材：extra_button_music_click.png；引用：`project/scenes/extra_screen.tscn` |
| `project/assets/ui/extra/extra_data_music_button_click.png` | 632×101 RGBA | 8225 | `c2bd4639f6c2` | “驻足回想”界面素材：extra_data_music_button_click.png；引用：`project/scenes/extra_screen.tscn` |
| `project/assets/ui/extra/extra_data_music_button_normal.png` | 632×101 RGBA | 8212 | `6f76c6e2ef0c` | “驻足回想”界面素材：extra_data_music_button_normal.png；引用：`project/scenes/extra_screen.tscn` |
| `project/assets/ui/extra/extra_reference.png` | 1920×1080 RGBA | 2416302 | `ba190f5d1028` | 图 4 去黑边 1920×1080 还原参考底图（场景必需资源）；引用：`project/scenes/extra_screen.tscn` |
| `project/assets/ui/extra/extra_title_music.png` | 475×141 RGBA | 44118 | `36cc9d0ea981` | “驻足回想”界面素材：extra_title_music.png；引用：`project/scenes/extra_screen.tscn` |
| `project/assets/ui/extra/music_1.wav` | 108.565s 44100Hz 2ch 16bit | 19150892 | `58cfef290e35` | “驻足回想”乐曲鉴赏 BGM 1；引用：`project/scripts/ui/extra_screen.gd` |
| `project/assets/ui/extra/music_2.wav` | 59.178s 48000Hz 2ch 16bit | 11362236 | `b0af60456916` | “驻足回想”乐曲鉴赏 BGM 2；引用：`project/scripts/ui/extra_screen.gd` |
| `project/assets/ui/extra/music_3.wav` | 59.136s 48000Hz 2ch 16bit | 11354156 | `981c810fe5a7` | “驻足回想”乐曲鉴赏 BGM 3；引用：`project/scripts/ui/extra_screen.gd` |

### 剧情导图面板素材

| 相对路径 | 规格 | 字节 | SHA-256（前12位） | 用途 / 来源 |
|---|---|---:|---|---|
| `project/assets/ui/story/panels/plotmap/flowchart_bg.png` | 1920×1080 RGBA | 1282425 | `059947cd97ce` | 剧情导图面板素材：flowchart_bg.png；引用：`project/scenes/story_plotmap_panel.tscn` |
| `project/assets/ui/story/panels/plotmap/flowchart_data_bg_BE.png` | 548×132 RGBA | 29228 | `cc76008bbf42` | 剧情导图面板素材：flowchart_data_bg_BE.png；引用：`project/scripts/ui/story_plotmap_panel.gd` |
| `project/assets/ui/story/panels/plotmap/flowchart_data_bg_L.png` | 548×132 RGBA | 22472 | `eb3273fc8f7e` | 剧情导图面板素材：flowchart_data_bg_L.png；引用：`project/scripts/ui/story_plotmap_panel.gd` |
| `project/assets/ui/story/panels/plotmap/flowchart_data_lock_bg.png` | 548×132 RGBA | 17778 | `13f42de95a03` | 剧情导图面板素材：flowchart_data_lock_bg.png；引用：`project/scripts/ui/story_plotmap_panel.gd` |
| `project/assets/ui/story/panels/plotmap/flowchart_data_title_E1.png` | 362×114 RGBA | 20576 | `accb0a1d1e82` | 剧情导图面板素材：flowchart_data_title_E1.png；引用：`project/scripts/ui/story_plotmap_panel.gd` |
| `project/assets/ui/story/panels/plotmap/flowchart_data_title_L0.png` | 362×114 RGBA | 17117 | `54159fe5e896` | 剧情导图面板素材：flowchart_data_title_L0.png；引用：`project/scripts/ui/story_plotmap_panel.gd` |
| `project/assets/ui/story/panels/plotmap/flowchart_data_title_L1.png` | 362×114 RGBA | 17519 | `f38d085cc098` | 剧情导图面板素材：flowchart_data_title_L1.png；引用：`project/scripts/ui/story_plotmap_panel.gd` |
| `project/assets/ui/story/panels/plotmap/flowchart_data_title_L2.png` | 362×114 RGBA | 21153 | `bb27b1953178` | 剧情导图面板素材：flowchart_data_title_L2.png；引用：`project/scripts/ui/story_plotmap_panel.gd` |
| `project/assets/ui/story/panels/plotmap/flowchart_data_title_L3.png` | 362×114 RGBA | 21347 | `5fd5650e6d04` | 剧情导图面板素材：flowchart_data_title_L3.png；引用：`project/scripts/ui/story_plotmap_panel.gd` |
| `project/assets/ui/story/panels/plotmap/flowchart_data_title_S0.png` | 362×114 RGBA | 12969 | `f5e42e5fc422` | 剧情导图面板素材：flowchart_data_title_S0.png；引用：`project/scripts/ui/story_plotmap_panel.gd` |
| `project/assets/ui/story/panels/plotmap/flowchart_title.png` | 270×287 RGBA | 38389 | `02899cdfe047` | 剧情导图面板素材：flowchart_title.png；引用：`project/scenes/story_plotmap_panel.tscn` |
| `project/assets/ui/story/panels/plotmap/flowchart_unlockbg.png` | 478×41 RGBA | 1878 | `2aee40fd7e60` | 剧情导图面板素材：flowchart_unlockbg.png；引用：`project/scripts/ui/story_plotmap_panel.gd` |
| `project/assets/ui/story/panels/plotmap/plotmap_progressbar_bg.png` | 733×5 RGBA | 130 | `a41fe4b27416` | 剧情导图面板素材：plotmap_progressbar_bg.png；引用：`project/scenes/story_plotmap_panel.tscn` |
| `project/assets/ui/story/panels/plotmap/plotmap_progressbar_button_normal.png` | 48×46 RGBA | 1181 | `c5ed3e3ddd33` | 剧情导图面板素材：plotmap_progressbar_button_normal.png；引用：`project/scenes/story_plotmap_panel.tscn` |

### 剧情运行数据

| 相对路径 | 规格 | 字节 | SHA-256（前12位） | 用途 / 来源 |
|---|---|---:|---|---|
| `project/assets/ui/story/prologue/chapter.json` | json | 181759 | `f97a519b9dc7` | 序章运行数据：299 句剧情文本、镜头、素材引用与校验哈希（由 tools/build_prologue_vn_data.py 生成）；引用：`project/scripts/ui/story_screen.gd` |

### 历史记录面板素材

| 相对路径 | 规格 | 字节 | SHA-256（前12位） | 用途 / 来源 |
|---|---|---:|---|---|
| `project/assets/ui/story/panels/backlog/history_title.png` | 261×287 RGBA | 39788 | `d3bfd73cce5e` | 历史记录面板素材：history_title.png；引用：`project/scenes/story_backlog_panel.tscn` |

### 存读档面板素材

| 相对路径 | 规格 | 字节 | SHA-256（前12位） | 用途 / 来源 |
|---|---|---:|---|---|
| `project/assets/ui/story/panels/saveload/sl_bg.png` | 1920×1080 RGBA | 1145229 | `ab6449d9edb6` | 存读档面板素材：sl_bg.png；引用：`project/scenes/story_saveload_panel.tscn` |
| `project/assets/ui/story/panels/saveload/sl_data_bg.png` | 432×896 RGBA | 35774 | `afb0ac9df771` | 存读档面板素材：sl_data_bg.png；引用：`project/scenes/story_save_slot.tscn` |
| `project/assets/ui/story/panels/saveload/sl_data_sub_load.png` | 171×53 RGBA | 3823 | `22e9dd03f56b` | 存读档面板素材：sl_data_sub_load.png；引用：`project/scenes/story_save_slot.tscn`, `project/scripts/ui/story_save_slot.gd` |
| `project/assets/ui/story/panels/saveload/sl_data_sub_nodata.png` | 432×896 RGBA | 13975 | `9fad2f1a20d0` | 存读档面板素材：sl_data_sub_nodata.png；引用：`project/scenes/story_save_slot.tscn` |
| `project/assets/ui/story/panels/saveload/sl_data_sub_number_bg.png` | 81×39 RGBA | 461 | `0ff1c72461b2` | 存读档面板素材：sl_data_sub_number_bg.png；引用：`project/scenes/story_save_slot.tscn` |
| `project/assets/ui/story/panels/saveload/sl_data_sub_overwrite.png` | 171×53 RGBA | 3841 | `99d468561037` | 存读档面板素材：sl_data_sub_overwrite.png；引用：`project/scripts/ui/story_save_slot.gd` |
| `project/assets/ui/story/panels/saveload/sl_title_load.png` | 261×287 RGBA | 39038 | `2cbbe08aaff8` | 存读档面板素材：sl_title_load.png；引用：`project/scenes/story_saveload_panel.tscn` |
| `project/assets/ui/story/panels/saveload/sl_title_save.png` | 261×287 RGBA | 37729 | `331a936aaa2f` | 存读档面板素材：sl_title_save.png；引用：`project/scenes/story_saveload_panel.tscn` |

### 序章入场演出素材

| 相对路径 | 规格 | 字节 | SHA-256（前12位） | 用途 / 来源 |
|---|---|---:|---|---|
| `project/assets/ui/story/intro/MaShanZheng-Regular.ttf` | font | 5857052 | `7aeadc89ef36` | 序章题签字体（Ma Shan Zheng）；引用：`project/scenes/prologue_intro.tscn` |
| `project/assets/ui/story/intro/intro_character.jpg` | 1920×1080 RGB | 411452 | `754f6dbdc3e2` | 序章入场斜切人物画幅底图；引用：`project/scenes/prologue_intro.tscn` |

### 序章对白字体

| 相对路径 | 规格 | 字节 | SHA-256（前12位） | 用途 / 来源 |
|---|---|---:|---|---|
| `project/assets/ui/story/fonts/source_han_serif_cn_bold.otf` | font | 13153520 | `04cd127eef79` | 序章角色名/旁白加粗字体；引用：`project/scenes/prologue_intro.tscn`, `project/scenes/story_save_slot.tscn`, `project/scenes/story_screen.tscn`, `project/scripts/ui/story_backlog_panel.gd` |
| `project/assets/ui/story/fonts/source_han_serif_cn_regular.otf` | font | 12790992 | `ca08d3ce4f91` | 历史记录/面板正文字体；引用：`project/scenes/story_backlog_panel.tscn`, `project/scenes/story_save_slot.tscn`, `project/scripts/ui/story_backlog_panel.gd` |

### 序章对白舞台素材

| 相对路径 | 规格 | 字节 | SHA-256（前12位） | 用途 / 来源 |
|---|---|---:|---|---|
| `project/assets/ui/story/dialog/dialog_bg.png` | 1920×428 RGBA | 667771 | `fed14d68a5c3` | 序章对白舞台素材：dialog_bg.png；引用：`project/scenes/story_screen.tscn` |
| `project/assets/ui/story/dialog/dialog_menu_button_automode_click.png` | 64×57 RGBA | 5037 | `f9a498b062d6` | 序章对白舞台素材：dialog_menu_button_automode_click.png；引用：`project/scenes/story_screen.tscn`, `project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_automode_confirm.png` | 64×57 RGBA | 5088 | `c108024b4a3b` | 序章对白舞台素材：dialog_menu_button_automode_confirm.png；引用：`project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_automode_normal.png` | 64×57 RGBA | 4947 | `b5d9a9b1256b` | 序章对白舞台素材：dialog_menu_button_automode_normal.png；引用：`project/scenes/story_screen.tscn`, `project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_closemenu_click.png` | 64×57 RGBA | 5667 | `80f3d5ca6b65` | 序章对白舞台素材：dialog_menu_button_closemenu_click.png；引用：`project/scenes/story_screen.tscn`, `project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_closemenu_confirm.png` | 64×56 RGBA | 5615 | `c4bb4cbd897f` | 序章对白舞台素材：dialog_menu_button_closemenu_confirm.png；引用：`project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_closemenu_normal.png` | 64×57 RGBA | 5431 | `d01d85bee8ea` | 序章对白舞台素材：dialog_menu_button_closemenu_normal.png；引用：`project/scenes/story_screen.tscn`, `project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_flowchart_click.png` | 64×57 RGBA | 5413 | `c1b83a8502e6` | 序章对白舞台素材：dialog_menu_button_flowchart_click.png；引用：`project/scenes/story_screen.tscn`, `project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_flowchart_confirm.png` | 64×57 RGBA | 5332 | `66d51877ef6f` | 序章对白舞台素材：dialog_menu_button_flowchart_confirm.png；引用：`project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_flowchart_normal.png` | 64×57 RGBA | 5282 | `eb25ec3d078f` | 序章对白舞台素材：dialog_menu_button_flowchart_normal.png；引用：`project/scenes/story_screen.tscn`, `project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_history_click.png` | 64×57 RGBA | 4878 | `ab1fc790a0a1` | 序章对白舞台素材：dialog_menu_button_history_click.png；引用：`project/scenes/story_screen.tscn`, `project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_history_confirm.png` | 64×57 RGBA | 4923 | `73d5f319b5a4` | 序章对白舞台素材：dialog_menu_button_history_confirm.png；引用：`project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_history_normal.png` | 64×57 RGBA | 4739 | `70542bff6620` | 序章对白舞台素材：dialog_menu_button_history_normal.png；引用：`project/scenes/story_screen.tscn`, `project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_load_click.png` | 64×57 RGBA | 5458 | `b8ba5a537e35` | 序章对白舞台素材：dialog_menu_button_load_click.png；引用：`project/scenes/story_screen.tscn`, `project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_load_confirm.png` | 64×57 RGBA | 5269 | `f5c87466028a` | 序章对白舞台素材：dialog_menu_button_load_confirm.png；引用：`project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_load_normal.png` | 64×57 RGBA | 5264 | `778fadf987a9` | 序章对白舞台素材：dialog_menu_button_load_normal.png；引用：`project/scenes/story_screen.tscn`, `project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_save_click.png` | 64×57 RGBA | 5531 | `a1b5e8b8afc9` | 序章对白舞台素材：dialog_menu_button_save_click.png；引用：`project/scenes/story_screen.tscn`, `project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_save_confirm.png` | 64×57 RGBA | 5367 | `2c438d17f066` | 序章对白舞台素材：dialog_menu_button_save_confirm.png；引用：`project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_save_normal.png` | 64×57 RGBA | 5307 | `f351a9a5a987` | 序章对白舞台素材：dialog_menu_button_save_normal.png；引用：`project/scenes/story_screen.tscn`, `project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_skipmode_click.png` | 64×57 RGBA | 5358 | `e25adfe5691f` | 序章对白舞台素材：dialog_menu_button_skipmode_click.png；引用：`project/scenes/story_screen.tscn`, `project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_skipmode_confirm.png` | 64×57 RGBA | 5343 | `31599f36d287` | 序章对白舞台素材：dialog_menu_button_skipmode_confirm.png；引用：`project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_skipmode_normal.png` | 64×57 RGBA | 5155 | `5790e24c03f5` | 序章对白舞台素材：dialog_menu_button_skipmode_normal.png；引用：`project/scenes/story_screen.tscn`, `project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_sys_click.png` | 64×57 RGBA | 5560 | `65b2d6447ccb` | 序章对白舞台素材：dialog_menu_button_sys_click.png；引用：`project/scenes/story_screen.tscn`, `project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_sys_confirm.png` | 64×57 RGBA | 5548 | `9a25918d124e` | 序章对白舞台素材：dialog_menu_button_sys_confirm.png；引用：`project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_button_sys_normal.png` | 64×57 RGBA | 5370 | `8a2220769d6c` | 序章对白舞台素材：dialog_menu_button_sys_normal.png；引用：`project/scenes/story_screen.tscn`, `project/scripts/ui/story_screen.gd` |
| `project/assets/ui/story/dialog/dialog_menu_explaintext_bg.png` | 266×46 RGBA | 4172 | `f25d3a26c985` | 序章对白舞台素材：dialog_menu_explaintext_bg.png；引用：`project/scenes/story_screen.tscn` |
| `project/assets/ui/story/dialog/dialog_waitingicon.png` | 42×40 RGBA | 2794 | `13ec44a84ec2` | 句末动态麦穗（复用等待图标素材）；引用：`project/scenes/story_screen.tscn` |

### 应用图标

| 相对路径 | 规格 | 字节 | SHA-256（前12位） | 用途 / 来源 |
|---|---|---:|---|---|
| `project/icon.png` | 512×512 RGBA | 396409 | `08d3cc48191c` | 应用图标（project.godot / Android launcher icon）；引用：`project/project.godot` |

### 标题主界面素材

| 相对路径 | 规格 | 字节 | SHA-256（前12位） | 用途 / 来源 |
|---|---|---:|---|---|
| `project/assets/ui/title/click.wav` | 0.677s 48000Hz 1ch 16bit | 65068 | `568e2e114efc` | 原版按键反馈声 click（SE 总线）；引用：`project/scripts/ui/ui_sound.gd` |
| `project/assets/ui/title/hover.wav` | 0.463s 48000Hz 1ch 16bit | 44492 | `0083047887d7` | 原版按键反馈声 hover（SE 总线）；引用：`project/scripts/ui/ui_sound.gd` |
| `project/assets/ui/title/press_enter.wav` | 0.551s 48000Hz 2ch 16bit | 105772 | `04f85200bb51` | 原版按键反馈声 enter（SE 总线）；引用：`project/scripts/ui/ui_sound.gd` |
| `project/assets/ui/title/press_exit.wav` | 0.460s 48000Hz 2ch 16bit | 88284 | `e8d22646fe9b` | 原版按键反馈声 exit（SE 总线）；引用：`project/scripts/ui/ui_sound.gd` |
| `project/assets/ui/title/title_bg.png` | 1920×1080 RGB | 2952292 | `3088eb27db4c` | 标题主界面背景（Shader 动效底图）；引用：`project/scenes/title_screen.tscn` |
| `project/assets/ui/title/title_bgm.wav` | 163.992s 48000Hz 2ch 16bit | 31486508 | `1b014fb048b4` | 标题 BGM（循环播放，受设置页 BGM 音量控制）；引用：`project/scripts/ui/title_screen.gd` |
| `project/assets/ui/title/title_button_continue_click.png` | 263×94 RGBA | 21330 | `6720389a91c5` | 标题主界面素材：title_button_continue_click.png；引用：`project/scenes/title_screen.tscn` |
| `project/assets/ui/title/title_button_continue_normal.png` | 263×94 RGBA | 18618 | `57f601761a25` | 标题主界面素材：title_button_continue_normal.png；引用：`project/scenes/title_screen.tscn` |
| `project/assets/ui/title/title_button_exit_click.png` | 86×86 RGBA | 5200 | `3436888332db` | 标题主界面素材：title_button_exit_click.png；引用：`project/scenes/title_screen.tscn` |
| `project/assets/ui/title/title_button_exit_normal.png` | 86×86 RGBA | 4915 | `4dea80669530` | 标题主界面素材：title_button_exit_normal.png；引用：`project/scenes/title_screen.tscn` |
| `project/assets/ui/title/title_button_extra_click.png` | 263×94 RGBA | 18321 | `e895cde21953` | 标题主界面素材：title_button_extra_click.png；引用：`project/scenes/title_screen.tscn` |
| `project/assets/ui/title/title_button_extra_normal.png` | 263×94 RGBA | 16437 | `7fa84d67dea6` | 标题主界面素材：title_button_extra_normal.png；引用：`project/scenes/title_screen.tscn` |
| `project/assets/ui/title/title_button_load_click.png` | 263×94 RGBA | 20155 | `e313b46a2710` | 标题主界面素材：title_button_load_click.png；引用：`project/scenes/title_screen.tscn` |
| `project/assets/ui/title/title_button_load_normal.png` | 263×94 RGBA | 18181 | `644cecdb313a` | 标题主界面素材：title_button_load_normal.png；引用：`project/scenes/title_screen.tscn` |
| `project/assets/ui/title/title_button_start_click.png` | 263×94 RGBA | 18420 | `186023ea860c` | 标题主界面素材：title_button_start_click.png；引用：`project/scenes/title_screen.tscn` |
| `project/assets/ui/title/title_button_start_normal.png` | 263×94 RGBA | 17172 | `53cf80c88802` | 标题主界面素材：title_button_start_normal.png；引用：`project/scenes/title_screen.tscn` |
| `project/assets/ui/title/title_button_sys_click.png` | 86×86 RGBA | 6310 | `068615c3d0c6` | 标题主界面素材：title_button_sys_click.png；引用：`project/scenes/title_screen.tscn` |
| `project/assets/ui/title/title_button_sys_normal.png` | 86×86 RGBA | 6168 | `e4c93a065538` | 标题主界面素材：title_button_sys_normal.png；引用：`project/scenes/title_screen.tscn` |
| `project/assets/ui/title/title_characters.png` | 1920×1080 RGBA | 976572 | `a0190e228b96` | 标题人物前景素材；引用：`project/scenes/title_screen.tscn` |
| `project/assets/ui/title/title_logo.png` | 443×544 RGBA | 184635 | `09dc1a46cd12` | 标题 Logo；引用：`project/scenes/title_screen.tscn` |
| `project/assets/ui/title/title_motion_mask.png` | 1920×1080 RGBA | 618255 | `861ddde9ca48` | 标题人物流动 RGBA 四通道遮罩；引用：`project/scenes/title_screen.tscn` |

### 系统设置页素材

| 相对路径 | 规格 | 字节 | SHA-256（前12位） | 用途 / 来源 |
|---|---|---:|---|---|
| `project/assets/ui/settings/button_back_normal.png` | 202×82 RGBA | 5970 | `b7a95c40fc12` | 系统设置页素材：button_back_normal.png；引用：`project/scenes/settings_screen.tscn`, `project/scenes/story_saveload_panel.tscn` |
| `project/assets/ui/settings/button_back_pressed.png` | 202×82 RGBA | 7709 | `4f5913d41b07` | 系统设置页素材：button_back_pressed.png；引用：`project/scenes/settings_screen.tscn`, `project/scenes/story_saveload_panel.tscn` |
| `project/assets/ui/settings/button_exit_normal.png` | 202×82 RGBA | 8359 | `9f39aac85fe1` | 系统设置页素材：button_exit_normal.png；引用：`project/scenes/settings_screen.tscn` |
| `project/assets/ui/settings/button_exit_pressed.png` | 202×82 RGBA | 10334 | `ffbdca83f57a` | 系统设置页素材：button_exit_pressed.png；引用：`project/scenes/settings_screen.tscn` |
| `project/assets/ui/settings/button_reset_normal.png` | 202×82 RGBA | 7647 | `4be4dbba14ca` | 系统设置页素材：button_reset_normal.png；引用：`project/scenes/settings_screen.tscn` |
| `project/assets/ui/settings/button_reset_pressed.png` | 202×82 RGBA | 9812 | `0881758deea3` | 系统设置页素材：button_reset_pressed.png；引用：`project/scenes/settings_screen.tscn` |
| `project/assets/ui/settings/button_skip_all_normal.png` | 224×41 RGBA | 3877 | `edb9ce0f2a87` | 系统设置页素材：button_skip_all_normal.png；引用：`project/scenes/settings_screen.tscn`, `project/scripts/ui/settings_screen.gd` |
| `project/assets/ui/settings/button_skip_all_pressed.png` | 224×41 RGBA | 3762 | `e1ab273e54a7` | 系统设置页素材：button_skip_all_pressed.png；引用：`project/scenes/settings_screen.tscn`, `project/scripts/ui/settings_screen.gd` |
| `project/assets/ui/settings/button_skip_read_normal.png` | 224×41 RGBA | 3869 | `5ac1f9543d5c` | 系统设置页素材：button_skip_read_normal.png；引用：`project/scenes/settings_screen.tscn`, `project/scripts/ui/settings_screen.gd` |
| `project/assets/ui/settings/button_skip_read_pressed.png` | 224×41 RGBA | 3674 | `76cb61626dcc` | 系统设置页素材：button_skip_read_pressed.png；引用：`project/scenes/settings_screen.tscn`, `project/scripts/ui/settings_screen.gd` |
| `project/assets/ui/settings/button_title_normal.png` | 202×82 RGBA | 8056 | `f8925a14c72a` | 系统设置页素材：button_title_normal.png；引用：`project/scenes/settings_screen.tscn` |
| `project/assets/ui/settings/button_title_pressed.png` | 202×82 RGBA | 9806 | `d4a8a6ba476d` | 系统设置页素材：button_title_pressed.png；引用：`project/scenes/settings_screen.tscn` |
| `project/assets/ui/settings/button_voice_click_normal.png` | 224×41 RGBA | 4033 | `589115a2adcd` | 系统设置页素材：button_voice_click_normal.png；引用：`project/scenes/settings_screen.tscn`, `project/scripts/ui/settings_screen.gd` |
| `project/assets/ui/settings/button_voice_click_pressed.png` | 224×41 RGBA | 3667 | `92c16e54de06` | 系统设置页素材：button_voice_click_pressed.png；引用：`project/scenes/settings_screen.tscn`, `project/scripts/ui/settings_screen.gd` |
| `project/assets/ui/settings/button_voice_next_normal.png` | 224×41 RGBA | 5143 | `802e200afa0d` | 系统设置页素材：button_voice_next_normal.png；引用：`project/scenes/settings_screen.tscn`, `project/scripts/ui/settings_screen.gd` |
| `project/assets/ui/settings/button_voice_next_pressed.png` | 224×41 RGBA | 4586 | `82d20e09ffc8` | 系统设置页素材：button_voice_next_pressed.png；引用：`project/scenes/settings_screen.tscn`, `project/scripts/ui/settings_screen.gd` |
| `project/assets/ui/settings/language_bg.png` | 478×41 RGBA | 1584 | `e661c0951aba` | 系统设置页素材：language_bg.png；引用：`project/scenes/settings_screen.tscn` |
| `project/assets/ui/settings/language_next_normal.png` | 38×41 RGBA | 1264 | `a0c20afb2031` | 系统设置页素材：language_next_normal.png；引用：`project/scenes/settings_screen.tscn` |
| `project/assets/ui/settings/language_next_pressed.png` | 38×41 RGBA | 1270 | `244aaa235203` | 系统设置页素材：language_next_pressed.png；引用：`project/scenes/settings_screen.tscn` |
| `project/assets/ui/settings/language_prev_normal.png` | 38×41 RGBA | 1268 | `81778eb756dd` | 系统设置页素材：language_prev_normal.png；引用：`project/scenes/settings_screen.tscn` |
| `project/assets/ui/settings/language_prev_pressed.png` | 38×41 RGBA | 1363 | `b4d3ad64e39f` | 系统设置页素材：language_prev_pressed.png；引用：`project/scenes/settings_screen.tscn` |
| `project/assets/ui/settings/settings_bg.png` | 1920×1080 RGBA | 1180456 | `edfff7d7c6c7` | 系统设置页素材：settings_bg.png；引用：`project/scenes/settings_screen.tscn` |
| `project/assets/ui/settings/settings_label_bg.png` | 548×132 RGBA | 22472 | `eb3273fc8f7e` | 系统设置页素材：settings_label_bg.png；引用：`project/scenes/settings_screen.tscn` |
| `project/assets/ui/settings/settings_title.png` | 261×287 RGBA | 38088 | `0e265fec5ae6` | 系统设置页素材：settings_title.png；引用：`project/scenes/settings_screen.tscn` |
| `project/assets/ui/settings/slider_handle_normal.png` | 29×26 RGBA | 555 | `55a296667515` | 系统设置页素材：slider_handle_normal.png；引用：`project/scenes/settings_screen.tscn`, `project/scripts/ui/settings_screen.gd` |
| `project/assets/ui/settings/slider_handle_pressed.png` | 29×26 RGBA | 858 | `2e729016bbc9` | 系统设置页素材：slider_handle_pressed.png；引用：`project/scripts/ui/settings_screen.gd` |
| `project/assets/ui/settings/slider_track.png` | 477×12 RGBA | 821 | `adda81d74cec` | 系统设置页素材：slider_track.png；引用：`project/scenes/settings_screen.tscn` |

### 设置页/面板字体

| 相对路径 | 规格 | 字节 | SHA-256（前12位） | 用途 / 来源 |
|---|---|---:|---|---|
| `project/assets/ui/settings/fonts/source_han_serif_cn_bold.otf` | font | 13153520 | `04cd127eef79` | 设置页加粗字体；引用：`project/scenes/settings_screen.tscn` |
| `project/assets/ui/settings/fonts/source_han_serif_sc_semibold.otf` | font | 23861812 | `d975b0960c52` | 设置页/存读档界面 SemiBold 字体；引用：`project/scenes/continue_screen.tscn`, `project/scenes/settings_screen.tscn`, `project/scenes/story_saveload_panel.tscn`, `project/scenes/story_screen.tscn`, `project/scripts/ui/story_plotmap_panel.gd`, `project/scripts/ui/story_saveload_panel.gd` |

### 退出确认弹窗素材

| 相对路径 | 规格 | 字节 | SHA-256（前12位） | 用途 / 来源 |
|---|---|---:|---|---|
| `project/assets/ui/exit_confirmation/smallwindow_b_bg.png` | 1920×1080 RGBA | 16543 | `ae11df0f70c3` | 退出确认弹窗素材：smallwindow_b_bg.png；引用：`project/scenes/exit_confirmation.tscn` |
| `project/assets/ui/exit_confirmation/smallwindow_button_cancel_click.png` | 298×68 RGBA | 9347 | `7653b2e51233` | 退出确认弹窗素材：smallwindow_button_cancel_click.png；引用：`project/scenes/exit_confirmation.tscn` |
| `project/assets/ui/exit_confirmation/smallwindow_button_cancel_normal.png` | 298×68 RGBA | 6228 | `a51a4026fe26` | 退出确认弹窗素材：smallwindow_button_cancel_normal.png；引用：`project/scenes/exit_confirmation.tscn` |
| `project/assets/ui/exit_confirmation/smallwindow_button_sure_click.png` | 298×68 RGBA | 9663 | `2751d40fadaa` | 退出确认弹窗素材：smallwindow_button_sure_click.png；引用：`project/scenes/exit_confirmation.tscn` |
| `project/assets/ui/exit_confirmation/smallwindow_button_sure_normal.png` | 298×68 RGBA | 6367 | `11ab0e1abcd1` | 退出确认弹窗素材：smallwindow_button_sure_normal.png；引用：`project/scenes/exit_confirmation.tscn` |
| `project/assets/ui/exit_confirmation/smallwindow_text.png` | 302×43 RGBA | 7456 | `3138c0fe6f6a` | 退出确认弹窗素材：smallwindow_text.png；引用：`project/scenes/exit_confirmation.tscn` |

## 可选 / 未引用本地素材

下列文件存在于完整本地素材包中，但当前代码与运行章节未直接引用；可用于还原/扩展界面。

- `project/assets/ui/extra/extra_button_music_normal.png`（201×73 RGBA，8253 字节）— “驻足回想”界面素材：extra_button_music_normal.png
- `project/assets/ui/extra/extra_data_gallery_bg.png`（344×226 RGBA，7258 字节）— “驻足回想”界面素材：extra_data_gallery_bg.png
- `project/assets/ui/extra/extra_data_gallery_nodata.png`（344×226 RGBA，8356 字节）— “驻足回想”界面素材：extra_data_gallery_nodata.png
- `project/assets/ui/extra/extra_data_music_button_confirm.png`（632×101 RGBA，25089 字节）— “驻足回想”界面素材：extra_data_music_button_confirm.png
- `project/assets/ui/extra/extra_data_music_button_nodata.png`（632×101 RGBA，1910 字节）— “驻足回想”界面素材：extra_data_music_button_nodata.png
- `project/assets/ui/extra/extra_title_gallery.png`（475×141 RGBA，44763 字节）— “驻足回想”界面素材：extra_title_gallery.png
- `project/assets/ui/story/panels/plotmap/Background.png`（32×32 RGBA，648 字节）— 剧情导图面板素材：Background.png
- `project/assets/ui/story/panels/plotmap/UIMask.png`（32×32 RGBA，216 字节）— 剧情导图面板素材：UIMask.png
- `project/assets/ui/story/panels/plotmap/flowchart_data_lock_text_bg.png`（548×132 RGBA，3989 字节）— 剧情导图面板素材：flowchart_data_lock_text_bg.png
- `project/assets/ui/story/panels/plotmap/flowchart_title (2).png`（270×287 RGBA，37983 字节）— 剧情导图面板素材：flowchart_title (2).png
- `project/assets/ui/story/panels/backlog/UISprite.png`（32×32 RGBA，710 字节）— 历史记录面板素材：UISprite.png
- `project/assets/ui/story/panels/backlog/history_button_replayvoice_click.png`（49×49 RGBA，2334 字节）— 历史记录面板素材：history_button_replayvoice_click.png
- `project/assets/ui/story/panels/backlog/history_button_replayvoice_normal.png`（49×49 RGBA，2012 字节）— 历史记录面板素材：history_button_replayvoice_normal.png
- `project/assets/ui/story/panels/backlog/history_char_liang_sample.png`（276×131 RGBA，44898 字节）— 历史记录示例条目素材（当前仅作为原版面板资源保留）
- `project/assets/ui/story/panels/backlog/history_progressbar_bg.png`（5×733 RGBA，149 字节）— 历史记录面板素材：history_progressbar_bg.png
- `project/assets/ui/story/panels/backlog/history_progressbar_button_click.png`（46×48 RGBA，1791 字节）— 历史记录面板素材：history_progressbar_button_click.png
- `project/assets/ui/story/panels/backlog/history_progressbar_button_normal.png`（46×48 RGBA，1775 字节）— 历史记录面板素材：history_progressbar_button_normal.png
- `project/assets/ui/story/panels/backlog/white.png`（8×8 RGBA，79 字节）— 历史记录面板素材：white.png
- `project/assets/ui/story/panels/saveload/ShiftArrow.png`（32×32 RGBA，423 字节）— 存读档面板素材：ShiftArrow.png
- `project/assets/ui/story/panels/saveload/ShiftArrow2.png`（48×32 RGBA，481 字节）— 存读档面板素材：ShiftArrow2.png
- `project/assets/ui/story/dialog/AllowUp.png`（60×34 RGBA，1183 字节）— 序章对白舞台素材：AllowUp.png
- `project/assets/ui/story/dialog/Checkmark.png`（34×20 RGBA，327 字节）— 序章对白舞台素材：Checkmark.png
- `project/assets/ui/story/dialog/SystemButtonSS.png`（90×40 RGBA，2525 字节）— 序章对白舞台素材：SystemButtonSS.png
- `project/assets/ui/story/dialog/dialog_menu_explaintext_highlight.png`（266×41 RGBA，2068 字节）— 序章对白舞台素材：dialog_menu_explaintext_highlight.png
- `project/assets/ui/story/dialog/dialog_select_button_bg_click.png`（957×108 RGBA，66526 字节）— 序章对白舞台素材：dialog_select_button_bg_click.png
- `project/assets/ui/story/dialog/history_button_replayvoice_click.png`（49×49 RGBA，2334 字节）— 序章对白舞台素材：history_button_replayvoice_click.png
- `project/assets/ui/story/dialog/history_button_replayvoice_normal.png`（49×49 RGBA，2012 字节）— 序章对白舞台素材：history_button_replayvoice_normal.png
- `project/assets/ui/story/prologue/assets/asset_001.png`（1672×941 RGB，1898498 字节）— 序章画面素材；来源 `剧情&CG/meng/mj_1.png`；使用 3 句（L1-L4）
- `project/assets/ui/story/prologue/assets/asset_002.png`（2048×1152 RGB，2967592 字节）— 序章画面素材；来源 `剧情&CG/cg38/cg38.png`；使用 6 句（L5-L10）
- `project/assets/ui/story/prologue/assets/asset_003.png`（2048×1152 RGB，3004245 字节）— 序章画面素材；来源 `剧情&CG/meng/mj_3.png`；使用 8 句（L11-L67）
- `project/assets/ui/story/prologue/assets/asset_004.png`（2048×1152 RGB，2960167 字节）— 序章画面素材；来源 `剧情&CG/cg49/cg49_1.png`；使用 3 句（L14-L16）
- `project/assets/ui/story/prologue/assets/asset_005.png`（2048×1152 RGB，2970595 字节）— 序章画面素材；来源 `剧情&CG/cg54/cg54_2.png`；使用 5 句（L17-L21）
- `project/assets/ui/story/prologue/assets/asset_006.png`（1920×1080 RGBA，1388540 字节）— 序章画面素材；来源 `场景图/天空.png`；使用 37 句（L22-L62）
- `project/assets/ui/story/prologue/assets/asset_007.png`（831×1800 RGBA，1544716 字节）— 序章立绘素材；来源 `角色立绘/满穗/116担忧.png`；使用 43 句（L22-L307）
- `project/assets/ui/story/prologue/assets/asset_008.png`（2048×1152 RGB，2964788 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_009.png`（831×1800 RGBA，1543961 字节）— 序章立绘素材；来源 `角色立绘/满穗/119俏皮.png`；使用 31 句（L32-L280）
- `project/assets/ui/story/prologue/assets/asset_010.png`（2048×1152 RGB，3105246 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_011.png`（831×1800 RGBA，1544830 字节）— 序章立绘素材；来源 `角色立绘/满穗/115通常.png`；使用 27 句（L44-L310）
- `project/assets/ui/story/prologue/assets/asset_012.png`（2048×1152 RGB，3976282 字节）— 序章画面素材；来源 `剧情&CG/cg69/cg69_1.png`；使用 4 句（L53-L56）
- `project/assets/ui/story/prologue/assets/asset_013.png`（2048×1152 RGB，2964788 字节）— 序章画面素材；来源 `剧情&CG/cg54/cg54_3.png`；使用 12 句（L68-L79）
- `project/assets/ui/story/prologue/assets/asset_014.png`（2048×1152 RGB，3849499 字节）— 序章画面素材；来源 `剧情&CG/meng/mj_4.png`；使用 1 句（L80-L80）
- `project/assets/ui/story/prologue/assets/asset_015.png`（2048×1152 RGB，3105246 字节）— 序章画面素材；来源 `剧情&CG/cg10/cg10_1.png`；使用 15 句（L82-L96）
- `project/assets/ui/story/prologue/assets/asset_016.png`（2048×1152 RGB，4630431 字节）— 序章画面素材；来源 `场景图/城门前晴.png`；使用 7 句（L98-L104）
- `project/assets/ui/story/prologue/assets/asset_017.png`（2048×1152 RGB，3349580 字节）— 序章画面素材；来源 `剧情&CG/cg54/cg54_1.png`；使用 36 句（L106-L254）
- `project/assets/ui/story/prologue/assets/asset_018.png`（2048×1152 RGB，4553860 字节）— 序章画面素材；来源 `场景图/集市.png`；使用 64 句（L114-L293）
- `project/assets/ui/story/prologue/assets/asset_019.png`（2048×1152 RGB，4133249 字节）— 序章画面素材；来源 `场景图/杂货铺.png`；使用 10 句（L130-L139）
- `project/assets/ui/story/prologue/assets/asset_020.png`（702×856 RGBA，818418 字节）— 序章物品素材；来源 `物品/忆-香囊_透明.png`；使用 10 句（L136-L174）
- `project/assets/ui/story/prologue/assets/asset_021.png`（640×640 RGBA，541881 字节）— 序章物品素材；来源 `物品/记-香囊.png`；使用 4 句（L150-L153）
- `project/assets/ui/story/prologue/assets/asset_022.png`（2048×1152 RGB，3079911 字节）— 序章画面素材；来源 `剧情&CG/if/1_10.png`；使用 12 句（L157-L168）
- `project/assets/ui/story/prologue/assets/asset_023.png`（2048×1152 RGB，4555386 字节）— 序章画面素材；来源 `场景图/客栈外.png`；使用 2 句（L178-L179）
- `project/assets/ui/story/prologue/assets/asset_024.png`（2048×1152 RGB，4234436 字节）— 序章画面素材；来源 `场景图/包子店.png`；使用 14 句（L190-L203）
- `project/assets/ui/story/prologue/assets/asset_025.png`（1920×960 RGB，2997360 字节）— 序章画面素材；来源 `剧情&CG/序章定制/S13_汤包店_顺序01.png`；使用 4 句（L205-L208）
- `project/assets/ui/story/prologue/assets/asset_026.png`（1280×640 RGB，1367637 字节）— 序章画面素材；来源 `剧情&CG/序章定制/S13_汤包店_顺序02.png`；使用 16 句（L209-L224）
- `project/assets/ui/story/prologue/assets/asset_027.png`（1920×960 RGB，2933732 字节）— 序章画面素材；来源 `剧情&CG/序章定制/S13_汤包店_顺序03.png`；使用 10 句（L225-L234）
- `project/assets/ui/story/prologue/assets/asset_028.png`（2048×1152 RGB，3707705 字节）— 序章画面素材；来源 `剧情&CG/cg11/cg11_2.png`；使用 8 句（L255-L262）
- `project/assets/ui/story/prologue/assets/asset_029.png`（2048×1152 RGB，3193548 字节）— 序章画面素材；来源 `剧情&CG/yi/CG2-1静听.png`；使用 5 句（L295-L299）
- `project/assets/ui/story/prologue/assets/asset_030.png`（1920×1080 RGBA，1441715 字节）— 序章画面素材；来源 `场景图/客房.png`；使用 11 句（L300-L310）
- `project/assets/ui/story/prologue/assets/asset_031.png`（2048×1152 RGB，3415706 字节）— 序章画面素材；来源 `剧情&CG/cg54/cg54_1_系香囊.png`；使用 6 句（L171-L176）
- `project/assets/ui/story/prologue/assets/asset_032.png`（1920×1080 RGBA，1943209 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_033.png`（2048×1152 RGB，3707705 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_034.png`（1920×1080 RGB，2612606 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_035.png`（2048×1152 RGB，3193548 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_036.png`（1920×1080 RGBA，1441715 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_037.png`（982×2372 RGBA，2242832 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_038.png`（2160×1080 RGBA，2350111 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_039.png`（831×1800 RGBA，1544881 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_040.png`（1920×1080 RGBA，1615977 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_041.png`（1920×1080 RGB，2466379 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_042.png`（1920×1080 RGB，2514131 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_043.png`（1920×1080 RGB，2678191 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_044.png`（1920×1080 RGB，2533130 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_045.png`（1920×1080 RGB，2257617 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_046.png`（1920×1080 RGB，2531097 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_047.png`（1920×1080 RGBA，2765237 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_048.png`（1920×1080 RGBA，1278083 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_049.png`（1920×1080 RGBA，2665582 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_050.png`（2160×1080 RGBA，2058832 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_051.png`（1920×1080 RGBA，978498 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_052.png`（1920×1080 RGB，2357286 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_053.png`（1920×1080 RGB，2507925 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_054.png`（1920×1080 RGB，2325734 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_055.png`（1920×1080 RGB，2300102 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_056.png`（1920×1080 RGB，2252082 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_057.png`（1920×1080 RGBA，2713309 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_058.png`（1920×1080 RGB，2138664 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_059.png`（1920×1080 RGB，2472441 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）
- `project/assets/ui/story/prologue/assets/asset_060.png`（1920×1080 RGB，2854947 字节）— 序章章节画面素材（当前章节未直接引用，保留的既有素材）

## 历史遗留素材（当前版本不使用）

- `project/assets/ui/story/movie/liang_prologue.ogv`（video，4161735 字节）— 旧版影片资源（当前章节不使用）：liang_prologue.ogv
- `project/assets/ui/story/movie/liang_prologue.webm`（video，9344136 字节）— 旧版影片资源（当前章节不使用）：liang_prologue.webm

## 私有内容输入（不在仓库内）

以下文件/目录位于仓库工作区之外或仅保留在本机（被 `.gitignore` 排除），用于重建 `chapter.json` 与准备章节素材。位置同样以仓库根目录为基准。

| 相对路径 | 类型 | 大小 / 数量 | SHA-256 | 说明 |
|---|---|---|---|---|
| `序章.txt` | file | 40197 | `4df74d7f9f44837efff079f156cceeebc1b7aef7ece8fb437a5b19b69c628f91` | 原始序章文本（构建 chapter.json 的行号来源，私有内容） |
| `序章_演出脚本_初稿.md` | file | 81985 | `33b6667b5137a892879373b1797cc91076742095fcdf2dfcdcb44ee9f9985410` | 最新版演出脚本（chapter.json 的镜头/对白/画面调度来源，私有内容） |
| `饿殍余生渡_成品图_20261230.zip` | file | 70248258 | `b1db6cdaf85fc2c3651bb2d7a380ad17e5897046a76986b6331ffd35392e178a` | 2026-12-30 成品图压缩包（构建 chapter.json 时优先采用的成品素材包） |
| `哀鸿素材/哀鸿：城破十日记 全图片` | directory | 1228 个文件 / 2526773684 字节 | （目录不计算） | 私有素材根目录（placeholder/选定素材来源；开发机本地文件，不随仓库分发） |
| `序章_补图清单_v1.md` | file | 4711 | `7bcb715542f89fa397845bd4f83b3428be0e730b9e0500b5e89d5c88480264b5` | 旧版补图清单（仅本地参考） |
| `序章_夜谈补图清单_v2.md` | file | 4868 | `0c7f02da1376779841acf01069d4396011bb4f0d5bc0af26ab64cc8d509a82fb` | 夜谈补图清单（仅本地参考） |

## 不在此索引范围内的文件

- `project/assets/ui/**/*.gdshader`、`project/assets/ui/title/title_motion.gdshader`：Shader 属于源码，随仓库开源。
- `project/assets/ui/story/intro/OFL-MaShanZheng.txt`：字体许可文本（字体文件不随仓库分发）；该许可文本随仓库保留以履行署名/许可说明。
- `project/addons/gdmaim/`：第三方 MIT 插件及其原生组件，保留在其自身许可下；见 `THIRD_PARTY.md`。
- `.import` / `.uid` 等 Godot 本地导入缓存：不提交，补齐素材后由 Godot 编辑器自动重建。

## 许可边界

- 代码（`project/scripts/`、`project/scenes/`、Shader、`tools/` 等）：MIT，见 `LICENSE`。
- 素材（图像、音频、字体、视频）、剧情文本、`chapter.json` 与其他游戏原版素材：**不适用 MIT**，版权归原权利人；不得因本仓库公开而视为授权再分发。
- 本地补齐素材前，请确认你拥有对应素材的合法使用权。
