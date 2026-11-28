# Liquid Glass, materials, shapes and control sizes (macOS 26 Tahoe, macOS 27)

The HIG has no Liquid Glass page of its own; the guidance is spread across these pages (all under https://developer.apple.com/design/human-interface-guidelines/): `materials`, `color`, `layout`, `scroll-views`, `toolbars`, `sidebars`, `buttons`, `motion`, `app-icons`.
Apple videos: "Meet Liquid Glass" (https://developer.apple.com/videos/play/wwdc2025/219/), "Get to know the new design system" (wwdc2025/356), "Build an AppKit app with the new design" (wwdc2025/310).
macOS 27 notes come from press coverage of WWDC 2026 and are marked unverified.

## What Liquid Glass is

- A material for the **functional layer**: controls and navigation that float above content. It blurs, refracts (lensing) and reflects what is behind it, and reacts to light, movement and focus.
- Content (lists, tables, terminals, documents, cards) lives in the **content layer** beneath it, on standard materials or plain backgrounds.
- The system applies it to standard toolbars, sidebars, inspectors, menus, popovers, sheets, alerts, buttons in toolbars, sliders and toggles while being dragged. Using standard components is how an app gets it.

## Rules

1. Reserve glass for the navigation layer. A table view, list or card in glass muddies the hierarchy.
2. Avoid glass on glass. On top of glass, use fills, transparency and vibrancy so the overlay reads as part of the material.
3. Use the **regular** variant by default: it blurs and adjusts luminosity, works at any size over any content, and its symbols flip light/dark automatically. Alerts, sidebars, popovers and text-heavy surfaces use it.
4. Use the **clear** variant only when all three hold: over media-rich content, a dimming layer will not hurt the content, and the content on the glass is bold and bright. Add a dark dimming layer of about 35% opacity over bright content. Keep regular and clear apart in one view.
5. Apply glass sparingly to custom controls, to the control itself rather than its inner views, and to the few most important elements at the top of the hierarchy.
6. Tint glass only to emphasise a primary element or action. Put brand colour in the content layer instead and let the glass pick it up.
7. Keep glass and content from overlapping in steady states; reposition or scale content to keep separation.
8. Pair glass with a dimming layer when a task interrupts the main flow (modal).
9. Let glass recede when the window loses focus; the system does this for standard components.
10. Gate custom glass behind availability (`if #available(macOS 26, *)`) when supporting older macOS; older systems keep standard materials.

### Adaptivity

- Small glass (toolbar items, tab bars) flips between light and dark with the content behind it.
- Large glass (sidebars, menus) adapts tone but does not flip; it gets deeper shadows and stronger lensing, and colour from nearby content can spill onto it.
- Shadows strengthen over text and weaken over light, plain backgrounds.

## Standard materials (content layer)

- Use standard materials (ultra-thin to ultra-thick; on macOS `NSVisualEffectView.Material` such as `.sidebar`, `.headerView`, `.menu`, `.popover`, `.windowBackground`, `.underWindowBackground`) to separate content-layer regions.
- Choose a material by its semantic role, not by how it looks; thicker means more contrast.
- Use vibrant label and fill colours on materials.
- Blending modes: behind-window (shows the desktop and other windows) or within-window (shows content of the same window).
- Remove `NSVisualEffectView` from sidebars when adopting macOS 26: it blocks the system's glass from showing through (wwdc2025/310).

## Scroll edge effects

- A scroll edge effect replaces a hard divider under floating controls with a blur. It is functional, not decorative: it does not darken or block.
- Two styles: **soft** (progressive fade and blur, default on iOS/iPadOS) and **hard** (more opaque backing, mostly used on macOS for interactive text, controls without backgrounds, and pinned table headers).
- Prefer the automatic style. Test soft carefully for legibility.
- Use one only where a scroll view sits behind floating UI; one per view; in a split view each pane may have its own, at matching heights; avoid stacking or mixing styles.
- APIs: SwiftUI `ScrollEdgeEffectStyle`, AppKit `NSScrollEdgeEffectStyle`. AppKit applies it automatically under toolbar items, titlebar accessories and split-item accessories (`NSSplitViewItemAccessoryViewController`).

## Background extension

- Extend full-window content (artwork, maps, hero images) under sidebars and inspectors.
- `backgroundExtensionEffect()` (SwiftUI) or `NSBackgroundExtensionView` (AppKit) mirrors and blurs the edge content beneath the sidebar while keeping the visual centred in the visible area. Keep text and controls above it.
- Scroll views extend beneath the sidebar by default; set `automaticallyAdjustsSafeAreaInsets = true` on the content split item, not the sidebar.

## Shapes and concentricity

- Three shape types (wwdc2025/356):
  - **Fixed**: constant corner radius.
  - **Capsule**: radius is half the container's height.
  - **Concentric**: radius equals the parent's radius minus the padding between them.
- Nest shapes around a shared centre so inner corners neither pinch nor flare. On Mac, align concentric shapes with the window corner; give standalone components a concentric shape with a fallback radius.
- Capsules suit touch; in dense desktop layouts use them for standout actions.
- Window corners in macOS 26 are larger and vary by window style: windows with toolbars use a larger radius that wraps concentrically around the glass toolbar items; titlebar-only windows keep a smaller radius. Apple publishes no point values (unverified: any specific radius number).
- Custom toolbar items must be concentric with the bar; standard ones already are.

## Control sizes (AppKit, macOS 26)

- Sizes: mini, small, medium (regular), large, and new **extra large** for the app's most important actions.
- Mini, small and medium are slightly taller than before and stay rounded rectangles (good for dense inspectors). Large and extra large are capsules.
- Use Auto Layout; avoid hard-coded control heights.
- `prefersCompactControlSizeMetrics` (NSView, inherited) restores the pre-26 metrics for dense layouts.
- `borderShape` overrides the shape of buttons, pop-up buttons and segmented controls to keep concentricity.
- Point heights per size are not published in the HIG (unverified).

## Buttons and tint on glass (AppKit)

- `bezelStyle = .glass` replaces the standard backing with Liquid Glass; combine with `bezelColor` for a tint.
- `tintProminence`: automatic, none, secondary (accent-coloured), primary. A default button (Return key equivalent) gets primary prominence automatically. Destructive buttons use red at lower prominence.
- Sliders: prominence none leaves the track unfilled; `neutralValue` anchors the fill at a chosen point.
- Toolbar: `toolbarItem.style = .prominent` tints with the accent; `backgroundTintColor` sets a specific tint; `isBordered = false` for non-interactive items so they skip glass. Badges with `NSItemBadge.count`, `.text`, `.indicator`.
- AppKit groups adjacent toolbar buttons on one shared glass shape; segmented controls, pop-up buttons and search fields get their own. Override with `NSToolbarItemGroup` or spacers.
- Custom glass: `NSGlassEffectView` (set its `contentView`; never place it behind content as a sibling), `cornerRadius`, tint. Group nearby glass in `NSGlassEffectContainerView` so shapes merge and split fluidly; glass cannot sample other glass. SwiftUI: `glassEffect(_:in:)`, `Glass.regular`, `Glass.clear`, `GlassEffectContainer`.

## Menus (macOS 26)

- Menu-bar and context menus show item icons in a single leading column per section.
- Use icons sparingly and with purpose (updated 8 June 2026): common actions, key features, locations, devices, user content. All items in a group get an icon or none do. "Use the symbol once to introduce the group, and let text do the rest."

## macOS 27 (WWDC 2026, shipping autumn 2026)

The HIG pages fetched 2026-11-06 still describe sidebars that "can float above content in the Liquid Glass layer". Press reports of macOS 27 (9to5Mac, 9 June 2026) describe these changes (all unverified against Apple's pages):

- Sidebars run edge to edge instead of inset and floating; horizontally scrolling content still shows beneath them.
- Sidebar icon colour returns (consistent with the HIG's 8 June 2026 sidebar icon colour update, which is verified).
- Toolbars are "uniform", with better control legibility.
- A system Liquid Glass setting runs from "ultraclear" to "fully tinted"; Apple cites "more uniform refraction and improved contrast".
- Window corner radii are consistent across all apps without an app update.
- The active window is more clearly distinguished from inactive ones.
- Menus use far fewer icons.

What this means in practice: build sidebars, toolbars and windows from `NSSplitViewController`/`NavigationSplitView`, `NSToolbar`/`.toolbar` and standard windows, and let the system draw the glass. An app that hand-draws an inset floating sidebar or a custom toolbar backing will look wrong on whichever release it was not tuned for.

## Checklist for adopting the new look

1. Build with the current Xcode SDK; launch and look before changing anything.
2. Remove custom bar backgrounds, borders and `NSVisualEffectView` sidebars.
3. Extend content edge to edge under sidebar and toolbar; add background extension where artwork meets the sidebar.
4. Audit hard-coded control heights and corner radii; make custom shapes concentric.
5. Group toolbar items by function; one prominent primary action.
6. Add symbols to menu items where they help, uniformly per group.
7. Apply glass only to the few key custom controls.
8. Test light, dark, Increase Contrast, Reduce Transparency, Reduce Motion, inactive window.
