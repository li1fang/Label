# VS Code Codex Pilot V1

## Scope

Use the 12 screenshots in `/home/whipz/Pictures/codex/` as a pilot set.

Recommended pilot tasks:

1. `vscode_codex_structure_pilot_v1`
2. `vscode_codex_objects_pilot_v1`

Do not force the full 36-image split yet.

## Task 1: Structure

Use rectangle shapes only.

Labels:

- `desktop.workspace`
- `window.vscode`
- `region.vscode.activity_bar`
- `region.vscode.side_bar`
- `region.vscode.editor_area`
- `region.vscode.panel_bottom`
- `region.vscode.status_bar`
- `region.vscode.codex_panel`

Rules:

- Annotate the whole screenshot at L1 only.
- `window.vscode` must be tight.
- `region.vscode.codex_panel` must be tight.

## Task 2: Objects

Use rectangle + point shapes.

Rectangle labels:

- `codex_chat_thread`
- `codex_message_input`
- `codex_send_button`
- `codex_model_selector`
- `codex_usage_indicator`

Point labels:

- `anchor.click_primary`
- `anchor.text_anchor`

Point attributes:

- `target_object`: `codex_message_input,codex_send_button,codex_model_selector`

Object attributes:

- `visible`: `true,false`
- `enabled`: `true,false,n_a`
- `selected`: `true,false,n_a`
- `state_variant`: free text

Additional per-label guidance:

- `codex_message_input`
  - add `focus_state`: `focused,unfocused`
  - add `content_state`: `empty,nonempty`
- `codex_send_button`
  - add `send_state`: `idle,sending,stop_mode`
- `codex_model_selector`
  - add `selector_state`: `collapsed,expanded`
- `codex_usage_indicator`
  - add `usage_state`: `normal,warning,exceeded`

Rules:

- Only annotate these objects inside `region.vscode.codex_panel`.
- Add `anchor.text_anchor` for `codex_message_input`.
- Add `anchor.click_primary` for `codex_send_button`.
- Add `anchor.click_primary` for `codex_model_selector`.

## Pilot execution

Suggested order:

1. Pick 1 screenshot as `gold_demo`
2. Annotate all 12 images in `vscode_codex_structure_pilot_v1`
3. Pick 6 representative images for `vscode_codex_objects_pilot_v1`
4. Review `gold_demo` once more before scaling up
