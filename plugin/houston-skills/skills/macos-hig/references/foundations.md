# Foundations: principles, branding, colour, type, layout, accessibility, motion, writing

Distilled from Apple's HIG as fetched 2026-11-06. Sources (all under https://developer.apple.com/design/human-interface-guidelines/):
`design-principles`, `designing-for-macos`, `branding`, `color`, `dark-mode`, `typography`, `layout`, `accessibility`, `motion`, `writing`.
Plus WWDC videos: "Principles of great design" (wwdc2026/250), "Communicate your brand identity on iOS" (wwdc2026/251), "Get to know the new design system" (wwdc2025/356).

## Design principles (reintroduced 8 June 2026)

Eight principles; use them as the review lens for any screen.

| Principle | What it asks of a Mac app |
|---|---|
| Purpose | Make something meaningful. Every feature creates value; keep the app focused on its core job. |
| Agency | Stay out of the way. Let people explore freely and recover from mistakes (undo, cancel, confirm only on real loss). |
| Responsibility | Be transparent about what the app does; keep people's information safe. |
| Familiarity | Use known concepts, consistent visuals, clear feedback. Standard components before custom ones. |
| Flexibility | Design for everyone; preserve context; support varied input (keyboard, pointer, trackpad, touch); design for each platform with intention. |
| Simplicity | "Simplicity isn't minimalism." Include what is necessary, be concise, establish a clear hierarchy. |
| Craft | Quality sets the tone. Iterate; keep current with the platform's latest look. |
| Delight | Find the emotion you want and the defining moments. "Don't mistake delight for decoration." Consider the whole experience. |

## Designing for macOS

- The Mac means large, high-resolution displays, keyboard plus pointer as primary input, precise pointing, many windows, and a menu bar that holds every command.
- Show more content with fewer nesting levels; use less modality; keep density comfortable.
- Let people resize, hide, move and full-screen windows; restore them where they left them.
- Put every command in the menu bar, with keyboard shortcuts for the frequent ones.
- Let people personalise: customisable toolbars, accent colour, fonts.
- Mac with a touch display (guidance added 28 Oct 2026): touch is a secondary input for brief, intentional interactions. Keep control size and density the same; enlarge tap targets, not controls. See `patterns.md` > Input.

## Branding

Source: `branding` (brand-colour guidance refined 9 Sept 2026) and wwdc2026/251.

- Let branding defer to content. People do not need reminding which app they are in.
- Express the brand through voice and tone in writing, through content, imagery and motion, and through a restrained accent colour.
- Treat the window as two layers: the **content layer** (where brand lives) and the **UI layer** of Liquid Glass controls. Move brand colour into the content layer, into the scroll view, so it shows through and tints the glass above it. Solid-coloured toolbars "letterbox" the content: drop them.
- Apply the accent colour judiciously: on primary actions, selection, badges and status indicators, the selected tab or sidebar item. "When every element is tinted, nothing stands out."
- Custom fonts suit headlines and subheads; use the system font for body text, captions and controls. A custom font must still honour Bold Text and (on iOS) Dynamic Type.
- Express the brand through familiar components: keep standard sizing, placement and behaviour even when restyling. Custom controls that replicate standard ones look "less native, or even dated".
- Show the logo sparingly, only where it adds context (an About window, a welcome screen). Not in every toolbar or sidebar.
- The launch screen is not a branding moment; macOS needs none. Use a first-run welcome or onboarding screen instead.
- Keep Apple trademarks and Apple product imagery out of the brand.
- Performance is part of the brand: slow loads and dropped frames read as low quality (wwdc2026/251).

## Colour

### Rules

- Give each colour one meaning across the app.
- Provide light, dark and increased-contrast variants for every custom colour, even in a single-appearance app (Liquid Glass adapts between light and dark).
- Use semantic system colours (`labelColor`, `secondaryLabelColor`, `controlAccentColor`, `separatorColor`, `windowBackgroundColor`...) and let them adapt; read them at runtime rather than hard-coding their values; keep their meanings intact.
- Convey meaning with shape, label or symbol as well as colour.
- Test under different lighting, True Tone, and both P3 and sRGB displays. For wide colour, export P3 at 16 bits per channel PNG.
- Use the system colour picker when people choose colours.

### Accent colour on macOS

- An app may set its own accent colour (macOS 11+). It shows on buttons, selection highlight and sidebar icons **only when the person's system accent is Multicolor**; otherwise their chosen accent replaces it.
- Sidebar icons follow the accent by default. Fixed sidebar icon colours are allowed sparingly and with purpose (Mail's yellow VIP star). Updated 8 June 2026.
- Graphite accent also tints the desktop; give custom neutral backgrounds a little transparency so desktop tinting shows through.

### Colour on Liquid Glass

- Glass has no colour of its own; it takes colour from content behind it.
- Tint glass like stained glass only for emphasis: the system tints the prominent primary button (for example Done) with the accent.
- Small bars (toolbars) flip light/dark with monochrome symbols; larger surfaces (sidebars, menus) stay more opaque and do not flip.
- Put colour on a control's background, not on its symbol or label, and on one control at a time.
- Colourful content: keep toolbar controls monochrome. Monochrome content: a brand-coloured accent reads well.
- Keep every resting state legible.

### System colours (sRGB 0-255)

| Colour | Light | Dark | Inc. contrast light | Inc. contrast dark |
|---|---|---|---|---|
| Red | 255,56,60 | 255,66,69 | 233,21,45 | 255,97,101 |
| Orange | 255,141,40 | 255,146,48 | 197,83,0 | 255,160,86 |
| Yellow | 255,204,0 | 255,214,0 | 161,106,0 | 254,223,67 |
| Green | 52,199,89 | 48,209,88 | 0,137,50 | 74,217,104 |
| Mint | 0,200,179 | 0,218,195 | 0,133,117 | 84,223,203 |
| Teal | 0,195,208 | 0,210,224 | 0,129,152 | 59,221,236 |
| Cyan | 0,192,232 | 60,211,254 | 0,126,174 | 109,217,255 |
| Blue | 0,136,255 | 0,145,255 | 30,110,244 | 92,184,255 |
| Indigo | 97,85,245 | 109,124,255 | 86,74,222 | 167,170,255 |
| Purple | 203,48,224 | 219,52,242 | 176,47,194 | 234,141,255 |
| Pink | 255,45,85 | 255,55,95 | 231,18,77 | 255,138,196 |
| Brown | 172,127,94 | 183,138,102 | 149,109,81 | 219,166,121 |

Use these for reference and contrast checks; in code use `NSColor.systemRed` etc., never the literals.

### macOS dynamic system colours (NSColor)

Text: `labelColor`, `secondaryLabelColor`, `tertiaryLabelColor`, `quaternaryLabelColor`, `textColor`, `placeholderTextColor`, `selectedTextColor`, `linkColor`, `headerTextColor`, `windowFrameTextColor`.
Controls: `controlAccentColor`, `controlColor`, `controlBackgroundColor`, `controlTextColor`, `disabledControlTextColor`, `selectedControlColor`, `selectedControlTextColor`, `alternateSelectedControlTextColor`, `keyboardFocusIndicatorColor`, `currentControlTint`.
Content: `windowBackgroundColor`, `underPageBackgroundColor`, `textBackgroundColor`, `alternatingContentBackgroundColors`, `selectedContentBackgroundColor`, `unemphasizedSelectedContentBackgroundColor`, `selectedTextBackgroundColor`, `unemphasizedSelectedTextBackgroundColor`, `unemphasizedSelectedTextColor`, `selectedMenuItemTextColor`, `findHighlightColor`, `highlightColor`, `gridColor`, `separatorColor`, `shadowColor`.

## Dark Mode

- Support both appearances and automatic switching; the app follows the system setting rather than offering its own.
- Test with Increase Contrast and Reduce Transparency in both appearances.
- Use semantic colours or Color Set assets; soften white backgrounds in images; prefer SF Symbols (they adapt); supply separate light and dark artwork where needed.
- Contrast in Dark Mode: at least 4.5:1; aim for 7:1 for custom colours and small text.

## Typography

### Rules

- macOS default text size is 13 pt; minimum 10 pt. (iOS: 17 pt / 11 pt.)
- SF Pro is the macOS system font. Reach SF Mono, SF Rounded and New York through `Font.Design` (`.monospaced`, `.rounded`, `.serif`) rather than embedding system fonts.
- Use Regular, Medium, Semibold or Bold for interface text; reserve Ultralight, Thin and Light for large display sizes.
- Use few typefaces; build hierarchy from size and weight within one family.
- Use the system's dynamic optical sizes and tracking (they come free with the system font).
- Use tight leading only for one- or two-line text.
- macOS has no Dynamic Type; honour Bold Text and the sidebar-size setting. Text must survive 200% enlargement where the system zooms.
- Typography is now "bolder and left-aligned" in alerts and onboarding (wwdc2025/356).

### macOS text styles (size / line height in pt)

| Style | Weight | Size/leading | Emphasized weight |
|---|---|---|---|
| Large Title | Regular | 26/32 | Bold |
| Title 1 | Regular | 22/26 | Bold |
| Title 2 | Regular | 17/22 | Bold |
| Title 3 | Regular | 15/20 | Semibold |
| Headline | Bold | 13/16 | Heavy |
| Body | Regular | 13/16 | Semibold |
| Callout | Regular | 12/15 | Semibold |
| Subheadline | Regular | 11/14 | Semibold |
| Footnote | Regular | 10/13 | Semibold |
| Caption 1 | Regular | 10/13 | Medium |
| Caption 2 | Medium | 10/13 | Semibold |

iOS companion (Large, default): Large Title 34/41, Title 1 28/34, Title 2 22/28, Title 3 20/25, Headline (Semibold) 17/22, Body 17/22, Callout 16/21, Subheadline 15/20, Footnote 13/18, Caption 1 12/16, Caption 2 11/13.

### SF Pro tracking on macOS (pt)

10: +0.12 · 11: +0.06 · 12: 0 · 13: -0.08 · 14: -0.15 · 15: -0.23 · 16: -0.31 · 17: -0.43 · 20: -0.45 · 22: -0.26 · 24: +0.07 · 26: +0.22 · 28: +0.38 · 32: +0.41 · 80+: 0. The system font applies this automatically; apply it yourself only for custom fonts rendered at these sizes.

### AppKit font roles

`systemFont`, `boldSystemFont`, `labelFont`, `controlContentFont`, `menuFont`, `menuBarFont`, `messageFont`, `paletteFont`, `titleBarFont`, `toolTipsFont`, `userFont`, `userFixedPitchFont`. Use the role that matches the element so the text tracks system changes.

## Layout

- Order by importance: most important content at the top and leading side.
- Align and indent to show relationships; group related items; use progressive disclosure for detail.
- Separate controls from content with Liquid Glass and scroll edge effects, not solid or semi-opaque bars.
- Extend full-window background content under the sidebar and toolbar; use `backgroundExtensionEffect()` (SwiftUI) or `NSBackgroundExtensionView` to mirror and blur content beneath a sidebar or inspector.
- Adapt fluidly to every window size; respect safe areas and layout guides (macOS 26: `NSView.LayoutRegion` with corner adaptation keeps content clear of the rounder window corners).
- Keep controls and critical information away from the window's bottom edge; people often push a window's bottom off-screen.
- Keep content clear of the camera housing on notched displays (`NSPrefersDisplaySafeAreaCompatibilityMode` as a fallback).
- Spacing: about 12 pt around bezelled controls, about 24 pt around bezel-less elements (accessibility page). The HIG publishes no general spacing grid (unverified: an 8 pt rhythm is common practice, not Apple guidance).

## Accessibility

| Item | macOS | iOS/iPadOS |
|---|---|---|
| Default / minimum text | 13 / 10 pt | 17 / 11 pt |
| Default / minimum control size | 28x28 / 20x20 pt | 44x44 / 28x28 pt |

- Contrast (WCAG AA, check with Accessibility Inspector): text up to 17 pt needs 4.5:1; 18 pt and up 3:1; bold text 3:1.
- Every control reachable by keyboard (Full Keyboard Access); keep system shortcuts intact.
- Label every control and custom icon for VoiceOver and Voice Control.
- Reduce Motion: tighten springs, track gestures directly, replace slides and z-depth moves with fades, stop animating blurs.
- Leave messages up until dismissed rather than timing them out.
- Liquid Glass adapts automatically: Reduce Transparency makes it frostier, Increase Contrast makes elements black or white with a border, Reduce Motion removes its elasticity (wwdc2025/219). Custom glass must still look right in each.

## Motion

- Animate with purpose: to show where something came from, what changed, or what to do next.
- Keep motion optional: never the only carrier of information.
- Keep it brief and precise; skip it on high-frequency interactions; let people interrupt or cancel it.
- Liquid Glass motion is more emphatic for touch and more subdued for pointer and trackpad.
- Prefer SF Symbol animations for small state changes.

## Writing

- Decide the app's voice once and match tone to the moment.
- Labels are verbs that say what happens: "Send", "Add Agent"; never "Click here" or "Let's do it!".
- Pick a capitalisation per element type and keep it: title case for menu items, buttons, window titles; sentence case for alert body text, descriptions, settings explanations.
- Keep flow language consistent (Get Started, Continue, Done).
- Avoid "we"; prefer neutral statements ("Unable to load sessions").
- Say "click" on Mac, "tap" on iPhone/iPad.
- Empty states say what goes here and offer the next step as a button.
- Errors appear next to the problem, state how to fix it, blame no one, and skip "Oops".
- Setting labels describe the ON state.
- Placeholder text hints at format, never replaces a label.
