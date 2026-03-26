# Codex 标注标签中英对照表 V2

## 目的

- CVAT 内部直接使用中文标签
- 导出后由脚本统一映射到英文标签
- 几何标签表达对象类型
- 文案、菜单值、状态优先放在属性中

## 使用原则

- 软件内标注时，优先选择中文标签
- 不为具体文案单独创建标签
- 例如 `本地`、`web`、`云端` 不单独做 label
- 统一使用 `位置来源`，再用属性 `location_value` 表达具体值

## 一、结构层标签

| 中文标签 | 英文标签 | 形状 | 说明 |
|---|---|---|---|
| VS Code 窗口 | `window.vscode` | rectangle | 整个 VS Code 主窗口 |
| Codex 插件面板 | `region.vscode.codex_panel` | rectangle | 右侧 Codex 主面板，必须贴紧 |
| 顶部代理栏 | `region.codex.header_top` | rectangle | 第一行，含 VS Code/Codex 代理选择 |
| 顶部标题栏 | `region.codex.header_titlebar` | rectangle | 第二、三行的标题与顶部按钮区域 |
| 对话主区域 | `region.codex.chat_area` | rectangle | 历史消息、回复正文所在主区域 |
| 消息工具栏 | `region.codex.message_toolbar` | rectangle | 报错、复制等消息下方动作区 |
| 输入区 | `region.codex.composer` | rectangle | 输入框及其左下方工具按钮区域 |
| 底部状态栏 | `region.codex.footer` | rectangle | 最下面位置来源、权限等状态区 |

## 二、核心对象层标签

| 中文标签 | 英文标签 | 形状 | 说明 |
|---|---|---|---|
| 代理选择器 | `codex_agent_selector` | rectangle | 第一行 VS Code/Codex 切换 |
| 全屏按钮 | `codex_fullscreen_button` | rectangle | 右上角全屏 |
| 返回按钮 | `codex_back_button` | rectangle | 标题栏左侧返回 |
| 会话标题 | `codex_chat_title` | rectangle | 当前对话标题 |
| 历史按钮 | `codex_history_button` | rectangle | 标题栏右侧历史 |
| 设置按钮 | `codex_settings_button` | rectangle | 标题栏右侧设置 |
| 新聊天按钮 | `codex_new_chat_button` | rectangle | 标题栏右侧新聊天 |
| 对话线程 | `codex_chat_thread` | rectangle | 主要消息滚动区域 |
| 消息块 | `codex_message_block` | rectangle | 单条消息块，可选 |
| 复制按钮 | `codex_message_copy_button` | rectangle | 消息下方复制 |
| 报错横幅 | `codex_error_banner` | rectangle | usage、权限、网络等提示块 |
| 输入框 | `codex_message_input` | rectangle | 发送消息的主输入区 |
| 添加文件按钮 | `codex_attach_button` | rectangle | 输入区左侧加号 |
| 模型选择器 | `codex_model_selector` | rectangle | 输入区第二个按钮 |
| 预算选择器 | `codex_model_budget_selector` | rectangle | 输入区第三个按钮 |
| IDE 背景信息开关 | `codex_ide_context_toggle` | rectangle | 输入区第四个按钮 |
| 计划模式开关 | `codex_plan_mode_toggle` | rectangle | 输入区第五个按钮 |
| 发送按钮 | `codex_send_button` | rectangle | 输入区右侧发送按钮 |
| 位置来源 | `codex_location` | rectangle | 底部位置来源，例：本地/web/云端 |
| 权限指示器 | `codex_permission_indicator` | rectangle | 底部权限说明 |
| 用量提示 | `codex_usage_indicator` | rectangle | 输入框上方用量提示块 |

## 三、菜单与弹出层标签

| 中文标签 | 英文标签 | 形状 | 说明 |
|---|---|---|---|
| 菜单面板 | `codex_menu` | rectangle | 二级/三级菜单容器 |
| 菜单项 | `codex_menu_item` | rectangle | 菜单中的单项，具体值写属性 |
| 对话框 | `codex_dialog` | rectangle | 弹窗 |
| 提示浮层 | `codex_toast` | rectangle | 短暂提示 |

## 四、交互锚点标签

| 中文标签 | 英文标签 | 形状 | 说明 |
|---|---|---|---|
| 主点击点 | `click_point_primary` | points | 真实可点击中心区域 |
| 文本输入点 | `text_anchor_point` | points | 输入框内可输入锚点 |

## 五、推荐属性映射

### 通用属性

| 中文属性 | 英文属性 | 取值建议 |
|---|---|---|
| 可见 | `visible` | `true,false` |
| 可用 | `enabled` | `true,false,n_a` |
| 已选中 | `selected` | `true,false,n_a` |
| 状态变体 | `state_variant` | 自由文本 |

### 特定对象属性

| 中文属性 | 英文属性 | 适用对象 | 取值建议 |
|---|---|---|---|
| 聚焦状态 | `focus_state` | 输入框 | `focused,unfocused` |
| 内容状态 | `content_state` | 输入框 | `empty,nonempty` |
| 发送状态 | `send_state` | 发送按钮 | `idle,sending,stop_mode` |
| 选择器状态 | `selector_state` | 模型选择器/预算选择器 | `collapsed,expanded` |
| 用量状态 | `usage_state` | 用量提示 | `normal,warning,exhausted` |
| 位置值 | `location_value` | 位置来源/菜单项 | `local,web,cloud,unknown` |
| 权限级别 | `permission_level` | 权限指示器 | `restricted,full,unknown` |
| 权限文案 | `permission_text` | 权限指示器 | 自由文本 |
| 代理值 | `agent_value` | 代理选择器 | `vscode,codex,other` |
| 菜单类型 | `menu_kind` | 菜单项 | `location,model,budget,settings,history,other` |
| 菜单文本 | `item_value_text` | 菜单项 | 自由文本 |
| 目标对象 | `target_object` | 点击点/输入点 | 对应英文对象名 |

## 六、中文标签到英文标签的最小映射建议

```json
{
  "VS Code 窗口": "window.vscode",
  "Codex 插件面板": "region.vscode.codex_panel",
  "顶部代理栏": "region.codex.header_top",
  "顶部标题栏": "region.codex.header_titlebar",
  "对话主区域": "region.codex.chat_area",
  "消息工具栏": "region.codex.message_toolbar",
  "输入区": "region.codex.composer",
  "底部状态栏": "region.codex.footer",
  "代理选择器": "codex_agent_selector",
  "全屏按钮": "codex_fullscreen_button",
  "返回按钮": "codex_back_button",
  "会话标题": "codex_chat_title",
  "历史按钮": "codex_history_button",
  "设置按钮": "codex_settings_button",
  "新聊天按钮": "codex_new_chat_button",
  "对话线程": "codex_chat_thread",
  "消息块": "codex_message_block",
  "复制按钮": "codex_message_copy_button",
  "报错横幅": "codex_error_banner",
  "输入框": "codex_message_input",
  "添加文件按钮": "codex_attach_button",
  "模型选择器": "codex_model_selector",
  "预算选择器": "codex_model_budget_selector",
  "IDE 背景信息开关": "codex_ide_context_toggle",
  "计划模式开关": "codex_plan_mode_toggle",
  "发送按钮": "codex_send_button",
  "位置来源": "codex_location",
  "权限指示器": "codex_permission_indicator",
  "用量提示": "codex_usage_indicator",
  "菜单面板": "codex_menu",
  "菜单项": "codex_menu_item",
  "对话框": "codex_dialog",
  "提示浮层": "codex_toast",
  "主点击点": "click_point_primary",
  "文本输入点": "text_anchor_point"
}
```
