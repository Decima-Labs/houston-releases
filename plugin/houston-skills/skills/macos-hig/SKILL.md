---
name: macos-hig
description: Apple's Human Interface Guidelines distilled for designing and building native macOS (and companion iOS) apps. Use when designing or reviewing a Mac app's screen, control, icon or brand element.
---

# macOS HIG

Apple's HIG as of 2026-11-06 (macOS 26 Tahoe Liquid Glass, the June 2026 design principles, Mac touch guidance of Oct 2026), with press-reported macOS 27 changes marked unverified. Every rule below is the short form; the reference files carry the numbers, tables and sources.

## Rules

### Principles
1. Judge every screen against the eight principles: purpose, agency, responsibility, familiarity, flexibility, simplicity ("isn't minimalism"), craft, delight ("not decoration").
2. On Mac: more content, fewer nesting levels, less modality, every command in the menu bar.

### Branding and icon
3. Branding defers to content: express it through content, voice, motion and one restrained accent colour, not logos in the chrome.
4. Brand colour lives in the content layer, where Liquid Glass picks it up; bars and sidebars stay uncoloured.
5. Accent colour marks primary actions, selection, badges and status only; it yields to the user's system accent unless that is Multicolor.
6. App icon: one layered Icon Composer file, 1024 px square canvas the system masks; simple filled shapes, unmasked layers, no baked effects; works in default, dark, clear and tinted.
7. Menu bar extra icon is a black-and-clear template symbol; the welcome screen, not a splash, is the brand moment.

### Colour
8. Semantic system colours everywhere; every custom colour gets light, dark and increased-contrast values.
9. Colour never carries meaning alone; one colour, one meaning.

### Type
10. SF Pro via system text styles: Body 13 pt, minimum 10 pt; hierarchy from size and weight in one family; custom fonts only for headlines.
11. Monospaced content uses SF Mono through `.monospaced`, not an embedded font.

### Materials and Liquid Glass
12. Glass is for the floating control layer only (toolbars, sidebars, menus, popovers); content stays on plain backgrounds or standard materials.
13. Get glass from standard components; apply custom glass to few, key controls; never glass on glass.
14. Regular glass by default; clear only over rich media with a ~35% dimming layer.
15. Tint glass only for the one primary action; use scroll edge effects, not solid bars, to separate controls from content.
16. Shapes nest concentrically with the window corner; capsules for standout actions, rounded rectangles for dense controls.

### Layout and spacing
17. Most important content top-leading; extend content edge to edge beneath sidebar and toolbar.
18. About 12 pt around bezelled controls, 24 pt around bezel-less ones; nothing critical at a window's bottom edge.

### Controls
19. Standard controls at standard sizes (Mac default 28x28 pt, minimum 20x20 pt); no hard-coded heights.
20. One or two prominent buttons per view; Return triggers the default; destructive is never default.
21. Checkbox for a single setting, switch for an emphasised or group setting, radio for 2-5 choices, pop-up beyond that.

### Windows, sidebars, toolbars
22. System window frame and split view; restore window state at launch; inspector on the trailing side.
23. Sidebar: symbols, up to two levels, accent-coloured icons, shown by default, hideable from View menu, toolbar and shortcut.
24. Toolbar: leading navigation and title, centre customisable controls, trailing search, inspector toggles and one prominent action; every item also in the menu bar.
25. Window title names the current thing, not the app, in under about 15 characters.

### Menus and menu bar extra
26. Standard menu order (App, File, Edit, View, app menus, Window, Help) with standard shortcuts; disable rather than hide.
27. Menu items: title-case verbs, ellipsis when more input follows, icons uniformly per group or not at all.
28. Menu bar extra opens a menu, is opt-in from Settings, and duplicates functions found elsewhere.
29. Settings… in the App menu on Command-Comma, never a toolbar button.

### Feedback and motion
30. Inline status for routine state, alerts only for decisions that matter now; undo instead of confirmation.
31. Show content at once, determinate progress where possible, specific loading text, Cancel when safe.
32. Motion is brief, purposeful, interruptible and never the only signal; honour Reduce Motion.

### Writing
33. Verb labels in title case for buttons and menus; sentence case for explanations; say "click" on Mac.
34. Errors sit by the problem and say how to fix it; empty states offer the next step.

### Accessibility
35. Contrast 4.5:1 for text up to 17 pt (3:1 larger or bold); full keyboard access; labels on every control and icon.
36. Test light, dark, Increase Contrast, Reduce Transparency, Reduce Motion and the inactive window.
37. Touch on Mac: same layout and sizes, bigger tap targets, hover-only controls reachable by tap and context menu.

## References

| File | Read it for |
|---|---|
| [references/foundations.md](references/foundations.md) | Design principles, branding, colour (system colour values, NSColor list, accent rules), typography (macOS text-style table, tracking), layout, accessibility numbers, Dark Mode, motion, writing |
| [references/liquid-glass.md](references/liquid-glass.md) | Liquid Glass rules, regular vs clear, materials, scroll edge effects, background extension, concentric shapes, macOS 26 control sizes and AppKit APIs, macOS 27 changes, adoption checklist |
| [references/app-icons.md](references/app-icons.md) | App icon layers, Icon Composer, spec and appearances, document icons, menu bar extra icon, interface icons, standard action symbols, SF Symbols 7 |
| [references/components.md](references/components.md) | Buttons, toggles, segmented controls, pop-up and pull-down buttons, menus, context and Dock menus, text and search fields, lists and tables, tab views, progress, focus |
| [references/patterns.md](references/patterns.md) | Windows, split views, sidebars, toolbars, full menu-bar structure, menu bar extras, alerts, sheets, popovers, panels, settings, onboarding, notifications, shortcuts, pointer and touch on Mac, iPhone/iPad companion |

Source of truth: https://developer.apple.com/design/human-interface-guidelines/ (each page's JSON is at `https://developer.apple.com/tutorials/data/design/human-interface-guidelines/<slug>.json`). Check a page's change log before relying on a rule for a new OS release.

---

Copyright © 2026 Decima Labs. All rights reserved. Use through Houston and Claude Code; not for redistribution.
