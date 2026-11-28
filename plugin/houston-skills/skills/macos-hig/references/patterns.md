# Patterns: windows, sidebars, toolbars, menu bar, modals, settings, feedback, input, companion apps

Sources (under https://developer.apple.com/design/human-interface-guidelines/): `windows`, `split-views`, `sidebars`, `toolbars`, `the-menu-bar`, `dock-menus`, `alerts`, `sheets`, `popovers`, `panels`, `modality`, `settings`, `onboarding`, `launching`, `feedback`, `notifications`, `going-full-screen`, `keyboards`, `pointing-devices`, `gestures`, `undo-and-redo`, `designing-for-ios`, `designing-for-ipados`, `tab-bars`.

## Windows

- Primary windows hold the main navigation and content; auxiliary windows (settings, about, inspectors as panels) serve one task.
- Let windows adapt fluidly to any size; restore size, position and state at relaunch.
- Open new windows judiciously; offer "Open in New Window" for items people want side by side.
- Use the system window frame and controls; custom frames and traffic lights look broken in new releases.
- Window states: **main**, **key** (receives input; one at a time) and **inactive** (no vibrancy, grey traffic lights, glass recedes). Custom windows must show the same state cues.
- Keep critical information and actions out of a bottom bar; a status bar there carries only a little information about the window's content or selection.
- Put extra detail in an inspector on the trailing side.
- Keep leading toolbar items clear of the window controls (move them inward when the controls show).
- Call it "window" in UI text.

## Split views and sidebars

- Use the system split view (`NSSplitViewController`, `NavigationSplitView`): sidebar, optional content list, detail, optional trailing inspector.
- Draggable dividers; prefer the thin (1 pt) divider style. Set sensible minimum and maximum pane widths so the divider stays reachable.
- Keep a persistent selection highlight in each pane; support dragging between panes.
- Let people hide panes, with several ways back: toolbar button, View menu command, keyboard shortcut.
- Sidebar: top-level areas and collections. Use SF Symbols (or custom symbols) for items; up to two levels of hierarchy, beyond that add a content-list column; succinct group titles; disclosure groups for long lists; let people customise contents.
- Sidebar icons use the accent colour and follow the user's system accent; fixed colours only sparingly with purpose.
- macOS sidebar row height, text and glyph size follow the General settings sidebar size (small, medium, large); use the system list style so this works.
- Show the sidebar by default; let it hide (View > Hide Sidebar, toolbar button) and auto-collapse when the window gets narrow.
- Keep critical actions out of the sidebar's bottom edge.
- Extend rich content beneath the sidebar (see `liquid-glass.md` for glass and background extension, and for the macOS 27 edge-to-edge change).
- The HIG gives no sidebar widths (unverified: system apps sit around 200-260 pt by default).

## Toolbars (macOS)

- The toolbar lives in the window frame, merged with the title bar; its items have no bezel and sit on glass.
- Three groups, at most about three visible clusters:
  - **Leading**: sidebar toggle, back/forward, window title, document menu. Not customisable.
  - **Centre**: common controls; customisable; collapses into the system overflow menu as the window narrows.
  - **Trailing**: always visible: inspector toggles, search, the More (ellipsis) menu, and the primary action.
- Group items by function and frequency; keep text-labelled buttons in their own group (a symbol and text sharing one glass shape reads as one button).
- Prefer symbols; use text where no symbol is clear ("Edit"). Use the standard symbols without borders.
- One `.prominent` (accent-tinted) action at most, on the trailing side. On macOS the primary action is a prominent text button.
- Window title: useful and specific (the selected agent or document), under about 15 characters, never the app name; it may be empty.
- Every toolbar command also appears in a menu-bar menu.
- Let people customise the toolbar (View > Customize Toolbar).
- Drop custom toolbar backgrounds and tinted controls; let the content layer colour the glass and use a scroll edge effect for separation.
- Keep it uncluttered; move extras to the More menu; the system adds overflow automatically.

## Menu bar

Order: Apple menu, **App**, **File**, **Edit**, **Format**, **View**, app-specific menus, **Window**, **Help**; menu bar extras at the trailing end.

- Keep items constant: disable an unavailable item instead of hiding it.
- One-word menu titles; title case for longer ones.
- Every command in the app has a home in the menu bar, including toolbar and context-menu commands.
- App-specific menus mirror the app's hierarchy (Mail: Mailbox, Message, Format) and run from most general to most specific.

**App menu**: About *App* (then a separator; name 16 characters or fewer, no version number), Settings… (Command-Comma), app-level items, Services, Hide *App*, Hide Others, Show All, Quit *App* (Option turns it into Quit and Keep Windows).

**File**: New, Open…, Open Recent, Close (Option: Close All), Close Tab, Save, Duplicate (Option: Save As…), Rename…, Move To…, Export As…, Revert To, Page Setup…, Print…. Document-specific settings go here, not in Settings.

**Edit**: Undo, Redo, Cut, Copy, Paste, Paste and Match Style, Delete, Select All, Find (submenu), Spelling and Grammar, Substitutions, Transformations, Speech, Start Dictation, Emoji & Symbols. Find may live in File when it searches objects rather than text.

**View**: Show/Hide Tab Bar, Show All Tabs, Show/Hide Toolbar, Customize Toolbar…, Show/Hide Sidebar, Enter/Exit Full Screen. Provide a View menu even if it holds only Enter Full Screen; show/hide titles reflect current state.

**Window**: always present, even with one window: Minimize, Zoom, tab commands, Bring All to Front, then the list of open windows. Panels can be shown or hidden here but are not listed as windows.

**Help**: *App* Help (Help Book format gets a system search field at the top), then a separator and a few extras such as release notes.

## Menu bar extra

- The menu bar is 24 pt tall. Use an SF Symbol or black-and-clear template icon.
- Click shows a **menu**; use a popover only when the functionality is too rich for a menu.
- People decide whether it appears: a setting in Settings, offered once during setup.
- The system hides extras when space runs out; never rely on it being visible. Expose the same functions elsewhere (main window, Dock menu, menu bar menus).

## Alerts

- Use sparingly, only for information people must act on now. Not for routine undoable actions, not at launch.
- Anatomy: title, optional informative text, up to three buttons. macOS adds the app icon (automatic), an optional accessory view, a suppression checkbox ("Don't ask again"), and a Help button.
- Title: a short sentence or phrase, two lines at most, describing the situation; never just "Error". Sentence case if it is a full sentence.
- Informative text: complete sentences, sentence case, only if it adds something.
- Buttons: one or two words, verbs, title case, no punctuation ("Delete", "Keep Session"). "OK" only for purely informational alerts. Always call the cancel button "Cancel".
- Default button trailing, Cancel leading. Escape and Command-Period cancel.
- Destructive style only for actions that destroy data people did not mean to lose; keep Cancel the default then.
- Caution symbol only for genuinely dangerous situations.

## Sheets (macOS)

- Modal to their window: a rounded card over the dimmed parent. Other windows of the app stay usable.
- Reasonable default size; resizable when content benefits.
- One sheet at a time per window; for a long or complex task, open a window instead.
- Buttons: pair Done (or the action) with Cancel, or with Back in a multi-step flow; never all three together. Back navigates within the sheet; it never dismisses it.
- Use a panel instead when people need to change values repeatedly while seeing the effect.

## Popovers

- Small amounts of information or controls tied to a specific element; the arrow points at it.
- Close on an outside click, saving changes; one at a time; nothing on top except an alert.
- Not for warnings. Animate size changes smoothly.
- macOS: a popover can be made detachable, becoming a panel with minimal visual change.

## Panels

- Floating auxiliary windows for inspectors and tools; simple controls (sliders, steppers, fields).
- Short noun title in title case ("Inspector"); refer to it by that title in menus ("Show Inspector").
- Visible while the app is active, hidden when it is not; no minimise; not in the Window list.
- HUD-style dark panels only in media-centric apps; small, with little colour.

## Modality

- Use a modal only for a clear benefit (focus, a critical decision); keep it short; never an app inside an app.
- Obvious dismissal: a button in the content view on macOS.
- Confirm before dismissing a modal would lose data. One modal at a time; never stack alerts.

## Settings (macOS)

- Settings… lives in the App menu with Command-Comma; no settings button in the main toolbar.
- Settings window: minimise and zoom buttons dimmed; a non-customisable toolbar of panes that always shows the active pane; the title names the current pane, or "*App* Settings" when there is only one; reopen to the last pane.
- Offer few settings with strong defaults; put task-specific options in place (View menu, inline) rather than in Settings; skip settings the system already provides or that the app can detect.

## Launch, onboarding, restoration

- Launch instantly to the last state: windows, selections, scroll positions. macOS needs no launch screen.
- Onboarding is fast, optional and interactive; teach in context with tips rather than tours.
- Postpone setup until it is needed; request each permission at the moment it matters, with a rationale.
- A welcome screen, not a splash screen, is where the brand can speak on first run.

## Feedback

- Match the delivery to the significance: inline status for routine state, an alert only for critical issues.
- Warn only before unexpected, irreversible loss; confirm significant completions sparingly.
- When something cannot be done, say why and what to do.
- Make undo the safety net: support Undo/Redo broadly so confirmations can be rare.

## Notifications

- Concise and informative; one notification per event, no repeats.
- Not for errors in the app (use an alert or inline message), not for nagging people to do tasks.
- Handle them gracefully when the app is frontmost; keep sensitive details out of the preview.
- Short title when it adds context; omit the app's name and icon (the system shows them).
- Actions do something useful in place; "Open" alone is not an action; prefer non-destructive actions; each gets a clear symbol.
- Badges count unread items only, stay current, and are never the only signal.

## Full screen

- Use the system full-screen mode (green button, View > Enter Full Screen, Control-Command-F); people decide when to enter and leave.
- Adjust layout but do not resize the window programmatically; keep essential controls available; let toolbars hide temporarily to favour content.

## Input: keyboard, pointer, touch

### Keyboard

Reserved and expected shortcuts (respect, do not repurpose): Command-N new, -O open, -S save, Shift-Command-S duplicate/save as, -W close window, Option-Command-W close all, -Q quit, -H hide, Option-Command-H hide others, -M minimise, -Comma settings, -Z undo, Shift-Command-Z redo, -X/-C/-V cut/copy/paste, -A select all, -F find, -G/Shift-Command-G find next/previous, -E use selection for find, -P print, -Period cancel, -Question mark help, Control-Command-F full screen, Option-Command-T show/hide toolbar, Command-Grave accent next window, Command-Space and Command-Tab are the system's.

- Custom shortcuts only for the most frequent app commands; list modifiers as Control, Option, Shift, Command.
- Esc cancels; Return triggers the default button; Tab moves focus.

### Pointer

- Use standard pointers: arrow, I-beam, pointing hand (links), open/closed hand (drag), resize variants, copy/link drag badges, operation-not-allowed.
- Keep gestures and modifier keys consistent with the system; leave system gestures alone.

### Touch on Mac (guidance added 28 Oct 2026)

- Touch is secondary on Mac: keep layout and control size identical whatever the input.
- Enlarge tap targets beyond visual bounds, not the controls; standard controls do this automatically.
- Offer expandable variants of small, dense controls on touch (system steppers, sliders and dials do this).
- Everything works by keyboard and pointer; give touch equivalents for pointer-only actions such as hover menus and Shift-drag.
- Hover-revealed controls: decide which are essential; reveal them when people tap their region; hide them after use or a few seconds; keep the selection; put essential hidden controls in the context menu too (touch and hold opens it).
- Sidebars: tapping a header or row reveals its hover controls until touch leaves the sidebar or the pointer is used. Tabbed windows: a tap shows the selected tab's close button.
- Gesture map, trackpad vs touch: select = click / tap; open = double-click / double-tap; scroll = two-finger slide / one-finger slide; context menu = secondary click / touch and hold; drag = click-drag / touch-hold-drag; zoom and rotate are the same on both.

## iPhone and iPad companion

- Same symbols, same meanings, same core interactions across platforms; design the anatomy once and scale it (iPhone narrow and vertical, iPad in between, Mac wide).
- iOS 26 tab bar floats over content on Liquid Glass at the bottom; it can minimise on scroll with an accessory (like a mini player) inline; search can be a dedicated trailing tab.
- Tab bars navigate, never act; keep them visible; label every tab; use SF Symbols; no overflow tabs; disable nothing.
- iPad: prefer a tab bar that converts to a sidebar (`sidebarAdaptable`), let people customise it.
- Touch targets 44x44 pt (minimum 28x28); body text 17 pt with Dynamic Type; controls reachable in the middle and bottom of the screen; swipe back and swipe row actions.
- iOS primary toolbar action is often a tinted checkmark; on Mac it is a prominent text button.
- Brand colour in content, not in bars; logos only where they add context (wwdc2026/251).
