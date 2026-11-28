# App icon, interface icons and SF Symbols

Sources (under https://developer.apple.com/design/human-interface-guidelines/): `app-icons` (format options added 28 Oct 2026; Liquid Glass refined 8 June 2026), `icons`, `sf-symbols`, `the-menu-bar` (menu bar extras), `branding`.
Apple videos: "Say hello to the new look of app icons" (wwdc2025/220), "Create icons with Icon Composer" (wwdc2025/361).

## App icon: the model

- iOS, iPadOS, macOS and watchOS icons are **layered**: one background plus one or more foreground layers. The system renders them in Liquid Glass with specular highlights, refraction, translucency, blur and shadow.
- macOS now shares the iOS shape: a square canvas the system masks to a rounded rectangle whose curvature matches the system. The old macOS freedom (perspective objects, drop shadows, shapes breaking out of the frame) is gone; the macOS section of the page now reads "no additional considerations".
- (Unverified, press-reported) macOS 26 places a legacy icon that does not fill the square inside a grey rounded-rectangle container ("icon jail"). Ship a full-square layered icon to avoid it.

## Formats

- **Icon Composer file (`.icon`) — preferred.** You decide which layers get glass and how colour applies across appearances.
- **Flat bitmap (PNG).** The system tries to segment it into background plus foreground, and applies glass only to large simple foreground shapes, not to text or thin lines.
- Build in Icon Composer (ships with Xcode; also at developer.apple.com/icon-composer): set the background, place layers, adjust glass per layer or group, annotate default/dark/mono, preview every appearance, export.

## Specification

| Platform | Canvas | After masking | Style | Appearances |
|---|---|---|---|---|
| iOS, iPadOS, macOS | 1024x1024 px square | Rounded rectangle | Layered | Default, dark, clear light, clear dark, tinted light, tinted dark |
| watchOS | 1088x1088 px square | Circle | Layered | n/a |
| visionOS | 1024x1024 px | Circle | Layered 3D | n/a |
| tvOS | 800x480 px | Rounded rectangle | Layered parallax | n/a |

Colour spaces: sRGB, Gray Gamma 2.2, or Display P3.

## Layers

- Background: a solid colour or a gradient. Import only full-bleed, opaque backgrounds.
- Foreground: vector (SVG or PDF) wherever possible; outline any text. Use PNG only for raster detail or mesh gradients.
- Give every layer clearly defined edges; feathered or soft edges break the glass.
- Vary opacity within foreground layers (import opaque, then lower opacity in Icon Composer) for depth.
- Supply square, **unmasked** layers; pre-masked art loses its specular edge and can show jagged corners.
- Keep the main content centred; use the grids in the Apple Design Resources templates.
- Group layers when you want glass settings applied to a group.
- Leave effects to the system: no baked-in highlights, shadows, bevels, blur or glow.

## Design

- One simple, memorable idea; few shapes; a simple background.
- Filled, overlapping shapes read best under glass; very thin lines and sharp corners do not.
- Use illustration, not photographs; no screenshots or UI replicas; no Apple hardware.
- Text only when essential to the brand; never words like "New", "Play", "Watch".
- Keep the same icon across platforms so people recognise it.
- SF Symbols are not allowed in app icons or logos.

## Appearances

- People choose default, dark, clear or tinted icons on iOS, iPadOS and macOS.
- Keep the same core features in every appearance; swap colour, not elements.
- Derive dark from light; let a coloured foreground carry contrast on dark backgrounds.
- Dark is more subdued; clear and tinted more so. The icon must stay recognisable in all six.
- Any variant you omit, the system generates.

## Document icons (macOS)

- Supply a background fill, a centre image, or both; the system masks to the page shape and draws the folded corner.
- Background fill: 512, 256, 128, 32 and 16 px at @1x, each also at @2x.
- Centre image: half the canvas (256, 128, 32, 16 px at @1x, plus @2x); keep it within a ~10% margin so it fills about 80% of its canvas.
- Keep the top-right corner clear (the page fold).
- Give a short extension term if the file type needs one.

## Menu bar extra icon

- Use an SF Symbol or a custom template image drawn in black and clear only; the system colours it for light and dark menu bars and the selected state.
- The menu bar is 24 pt tall; size the glyph to sit like the system's extras (16-18 pt glyph is common practice, unverified).
- A coloured or full-colour logo in the menu bar breaks the template rule.

## Interface icons

- Simplify: a recognisable metaphor with minimal detail.
- Keep size, detail level, stroke weight and perspective consistent across the set; match stroke weight to adjacent text.
- Optically centre glyphs with padding; asymmetric shapes need nudging.
- Let the system draw selected and highlighted states.
- Ship vectors (PDF or SVG) or, better, custom SF Symbols exported from the SF Symbols template so they gain weights, scales and rendering modes.
- Give every icon an accessibility label.
- In-app custom icons are fine anywhere, from content to controls, if they are recognisable, consistent and legible at small sizes (wwdc2026/251).

### Standard icons for common actions (SF Symbol names)

| Action | Symbol |
|---|---|
| Cut | `scissors` |
| Copy | `document.on.document` |
| Paste | `document.on.clipboard` |
| Done | `checkmark` |
| Cancel / Close | `xmark` |
| Delete | `trash` |
| Undo / Redo | `arrow.uturn.backward` / `arrow.uturn.forward` |
| Compose | `square.and.pencil` |
| Duplicate | `plus.square.on.square` |
| Rename | `pencil` |
| Move to | `folder` |
| Attach | `paperclip` |
| Add | `plus` |
| More | `ellipsis` |
| Select | `checkmark.circle` |
| Search | `magnifyingglass` |
| Find | `text.page.badge.magnifyingglass` |
| Filter | `line.3.horizontal.decrease` |
| Share | `square.and.arrow.up` |
| Print | `printer` |
| Account | `person.crop.circle` |
| Archive | `archivebox` |

Use these meanings everywhere they appear (menus, toolbars, context menus) and keep each symbol to that one meaning.

## SF Symbols (SF Symbols 7)

- Rendering modes: monochrome, hierarchical, palette, multicolor; check each in context, or use automatic. SF Symbols 7 adds gradients.
- Nine weights (ultralight to black) matching SF Pro; match the symbol weight to adjacent text.
- Three scales (small, medium, large) relative to cap height; pick by emphasis, not by point size.
- Variants: outline for toolbars and lists; fill for selection and iOS tab bars; slash for off; enclosed (circle, square) where the container adds meaning. The system picks the variant for many contexts.
- Variable colour shows change over time (signal strength, progress), not depth.
- Animations: Appear, Disappear, Bounce, Scale, Pulse, Variable Color, Replace (including Magic Replace, the default), Wiggle, Breathe, Rotate, and Draw On/Off (SF Symbols 7). Use them judiciously, to confirm an action or show status, in a tone that fits the app.
- Custom symbols: start from an exported template, annotate layers for each rendering mode, provide alt text.
- Toolbars use system symbols without borders; outlined-circle variants are for elsewhere.
