# Components: controls, menus, lists, fields, progress

Sources (under https://developer.apple.com/design/human-interface-guidelines/): `buttons`, `toggles`, `segmented-controls`, `pop-up-buttons`, `pull-down-buttons`, `menus`, `context-menus`, `dock-menus`, `text-fields`, `search-fields`, `lists-and-tables`, `tab-views`, `progress-indicators`, `loading`, `scroll-views`, `focus-and-selection`, `icons`.
For Liquid Glass styling of these controls (sizes, shapes, tint prominence) see `liquid-glass.md`.

## Buttons

- Hit region at least 44x44 pt on touch; on Mac, standard controls handle hit regions (default control 28x28 pt, minimum 20x20 pt).
- Every button shows a pressed state.
- One or two **prominent** buttons per view, for the most likely action. Distinguish by style, not size.
- On colourful content, keep button labels monochrome; avoid labels coloured like the content behind them.
- Titles: title case, start with a verb, short ("Add Agent", "Open Terminal").
- Give Mac buttons tooltips, especially icon-only ones.
- Roles: normal, primary, cancel, destructive. The primary button answers Return. A destructive action is never the primary (default) button.
- macOS push buttons: standard height; flexible-height bezel only for tall content (multi-line or large icon). Add an ellipsis ("Export…") when the button opens another window or view that asks for more input before acting.
- Support spring loading where a drag hovering over a button should activate it.
- Square (gradient) buttons belong in the window body next to a view (add/remove under a list), use symbols, not text.
- Help button: at most one per window, in the lower corner opposite the dismissal buttons.
- Image buttons: about 10 px padding around the image; label, if any, below it.
- iOS: put toolbar buttons in the corners via a toolbar so they get glass and system layout.

## Toggles: switches, checkboxes, radio buttons (macOS)

- Put them in the window body, not the frame (toolbar or bottom bar).
- Checkbox for a single on/off setting and for lists of independent settings; supports a mixed state for hierarchies.
- Switch for an emphasised setting or one that controls a group; use the mini switch inside grouped form rows. Keep checkboxes where checkboxes fit; a switch is not a drop-in replacement.
- Radio buttons for 2 to 5 mutually exclusive options; more than that, use a pop-up button.
- Labels describe the ON state.

## Segmented controls

- Closely related, mutually exclusive choices; about 5-7 segments at most on wide layouts (about 5 on iPhone).
- Equal segment widths; all text or all images per control, never mixed; noun or short-phrase labels.
- macOS: give each segment a tooltip. Use a segmented control in a toolbar or inspector; use a tab view (not a segmented control) to switch the main content area.

## Pop-up and pull-down buttons

- **Pop-up**: a flat list of mutually exclusive options or states; shows the current choice; give it a useful default; label nearby so people can predict the options; add a "Custom…" item if needed.
- **Pull-down**: commands related to the button's purpose. Keep the menu short; add a title only when it adds meaning; mark and confirm destructive items; icons only where they add value. Do not funnel all of a view's actions into one pull-down.

## Menus (any menu)

- Labels: verbs or verb phrases, title case, no articles; ellipsis when the item needs more input.
- Dim unavailable items in menu-bar menus (the menu still opens). Context menus hide them instead.
- Most-used items first; group with separators; submenus sparingly, one level, about five items.
- Toggled items change their label ("Show Sidebar"/"Hide Sidebar"); checkmarks show attribute state.
- Icons: sparingly and with purpose; standard symbols for standard actions; all items in a group or none. Show no icon rather than a vague one.
- Dynamic (Option) alternates: single modifier, menu bar only, never the only path to the action.

## Context menus

- A small set of the most relevant items for the clicked object; most frequent first.
- Every context-menu command also exists in the main interface (menu bar).
- Hide unavailable items. One submenu level at most.
- Keyboard shortcuts appear in menu-bar menus, not context menus.
- Title only if it clarifies what the commands act on.
- Support them consistently: if rows in one list have one, rows in every list do.

## Dock menu

- Offer a few high-value items (New Agent, recent sessions); each also reachable elsewhere.
- It is always present while the app runs, unlike a menu bar extra.

## Text fields

- For small amounts of text (a name, a URL). Size the field to the expected input.
- Show a placeholder hint; keep a label outside the field too.
- Secure fields for secrets.
- Even spacing between fields; Tab order follows reading order.
- Validate at the right moment (on commit, or as typed for formats); use number formatters for numbers.
- Offer an expansion tooltip for truncated text.
- macOS: use a combo box when typed input pairs with a list of choices.

## Search fields

- Placeholder says what can be searched ("Search sessions").
- Search as people type; offer suggestions and recent terms; keep results simple; allow filtering.
- Scope bar for clearly defined categories, defaulting to the broadest scope; tokens for common filters.
- macOS/iPadOS placement: trailing end of the toolbar for general search; top of the sidebar to filter the sidebar; a sidebar item for a dedicated search area (focus the field on arrival).
- Account for window resizing in where the field sits (AppKit's `NSSearchToolbarItem` collapses to a button when narrow).

## Lists and tables (macOS)

- Click a column header to sort; click again to reverse.
- Let people resize columns.
- Alternating row backgrounds help in wide multi-column tables.
- Outline view (disclosure triangles) for hierarchical data.
- Keep row text succinct; show detail in a detail pane or inspector.
- Selection: the system draws emphasised (key window, focused list) and unemphasised selection; keep selection visible when focus moves.

## Tab views (macOS)

- For closely related panes in a window body; up to about six tabs.
- Controls in a pane affect only that pane.
- Inset the tab view from the window edges with body margin.
- Switch tabs with the tab control, not a pop-up button.

## Scroll views

- Support standard scrolling gestures and keys; make scrollability apparent.
- No nested scroll views with the same axis.
- Scroll automatically only to help people find their place (for example, to a new selection).
- Small or mini scroll bars in tight panels, matching the panel's other control sizes.
- Scroll edge effects: see `liquid-glass.md`.

## Progress and loading

- Show something immediately: placeholders or partial content beat a blank window.
- Let people keep working while things load.
- Prefer determinate progress; keep it accurate, even-paced and moving.
- Switch from indeterminate to determinate once the duration is known; keep a spinner a spinner (do not swap it for a bar mid-task).
- Replace vague "Loading…" with what is loading ("Fetching pull requests…").
- Show progress in a consistent place; offer Cancel (and Pause) when stopping is safe.
- macOS: an indeterminate bar or a spinner; a spinner suits background work and small spaces, and goes unlabelled.

## Focus and keyboard

- Use the system focus ring for text fields and search fields, and the system highlight for list and collection items.
- Support Full Keyboard Access: every control reachable by Tab, every action by keyboard.
- Respect standard shortcuts (see `patterns.md`); define custom ones only for the most frequent app commands.
- Modifier order in displayed shortcuts: Control, Option, Shift, Command.
- Command-drag moves as a group; Shift constrains proportion; arrow keys nudge by the smallest unit.
