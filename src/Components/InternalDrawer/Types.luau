local InternalDrawerBackdrop = require("../../Enums/InternalDrawerBackdrop")
local InternalDrawerLayout = require("../../Enums/InternalDrawerLayout")
local InternalDrawerShadow = require("../../Enums/InternalDrawerShadow")
local InternalDrawerSide = require("../../Enums/InternalDrawerSide")
local OnCloseCallbackReason = require("../../Enums/OnCloseCallbackReason")
local ScrollBarVisibility = require("../../Enums/ScrollBarVisibility")
local Types = require("../Types")
local elevation = require("../../Providers/Elevation/elevation")
type InternalDrawerBackdrop = InternalDrawerBackdrop.InternalDrawerBackdrop
type InternalDrawerLayout = InternalDrawerLayout.InternalDrawerLayout
type InternalDrawerShadow = InternalDrawerShadow.InternalDrawerShadow
type InternalDrawerSide = InternalDrawerSide.InternalDrawerSide
type OnCloseCallbackReason = OnCloseCallbackReason.OnCloseCallbackReason
type ScrollBarVisibility = ScrollBarVisibility.ScrollBarVisibility
type ElevationToken = elevation.Token
type Value<T> = Types.Value<T>

export type InternalDrawerSwipeToDismiss = {
	-- Fraction of the slide distance the drag must cover to dismiss. Defaults to 0.3.
	distanceFraction: number?,
	-- Speed in pixels per second toward the closed edge that dismisses below `distanceFraction`. Defaults to 400.
	velocityThreshold: number?,
}

export type InternalDrawerSwipeToOpen = {
	-- Fraction of the slide distance the drag must cover to open. Defaults to 0.3.
	distanceFraction: number?,
	-- Speed in pixels per second toward the open edge that opens below `distanceFraction`. Defaults to 400.
	velocityThreshold: number?,
	-- Width in pixels of the screen-edge strip that can start the drag, measured from the overlay edge. Defaults to `Size.Size_600`. On a device with a side safe-area inset the strip also extends past the overlay edge by that inset, or by `outerBleed` when that is larger, so a swipe from the screen edge starts the drag.
	edgeWidth: number?,
}

export type InternalDrawerProps = {
	-- Elevation slot from `useElevation`. The drawer uses its `zIndex`, and nested overlays use the slot as their owner.
	elevation: ElevationToken,
	-- `true` mounts the drawer and plays the enter animation. `false` plays the exit animation, then unmounts.
	isOpen: Value<boolean>,
	-- Called when the drawer wants to close, with the reason. The drawer stays open until `isOpen` becomes false.
	onRequestClose: (reason: OnCloseCallbackReason) -> (),
	-- Called after the exit animation finishes and the drawer has unmounted.
	onCloseComplete: (() -> ())?,
	-- Called once when the enter animation finishes and the drawer is fully open.
	onOpenComplete: (() -> ())?,
	-- Edge the panel slides in from. `Start` is the leading edge and `End` is the trailing edge. Required.
	side: Value<InternalDrawerSide>,
	-- `Static` paints a scrim that absorbs clicks and leaves the drawer open. `Dismissible` calls `onRequestClose` with `BackdropClick`. Required.
	backdrop: Value<InternalDrawerBackdrop>,
	-- Content width in pixels. Scale it before passing it in. Clamped so a strip of the backdrop stays visible. `outerBleed` is added outside this width.
	width: Value<number>,
	-- Extra pixels the panel extends past the overlay on its outer edge. Content is padded by the same amount, so it stays inside the overlay. Open and closed positions include the extension, so the slide hides the whole panel. The `swipeToOpen` edge strip extends at least this far. Defaults to `0`.
	outerBleed: Value<number?>?,
	-- `FullBleed` is full height and flush with the overlay edge. `Inset` offsets the panel by `Padding.Medium` on the outer edge, top, and bottom, and uses a large corner radius. Required.
	layout: Value<InternalDrawerLayout>,
	-- `None` paints no drop shadow. `Overlay300` paints the overlay shadow behind the panel and follows the slide. Required.
	shadow: Value<InternalDrawerShadow>,
	-- Style tag for the panel fill, such as `bg-surface-100`. Required.
	backgroundColor: Value<string>,
	-- Drag toward the closed edge to dismiss, from the panel or the backdrop. Past `distanceFraction` or `velocityThreshold`, calls `onRequestClose` with `Swipe` and does not activate content or count as a backdrop click. A vertical drag still scrolls. Omitted drawers ignore the gesture.
	swipeToDismiss: Value<InternalDrawerSwipeToDismiss?>?,
	-- Drag inward from the screen-edge strip to open a closed drawer. Past `distanceFraction` or `velocityThreshold`, calls `onRequestOpen`. A vertical drag does not open. A GUI covering the strip does not start the drag. Omitted drawers ignore the gesture.
	swipeToOpen: Value<InternalDrawerSwipeToOpen?>?,
	-- Called when the drag commits to opening. The drawer stays closed until `isOpen` becomes true. Omitted, the drag previews and then closes. Has no effect when `swipeToOpen` is omitted.
	onRequestOpen: (() -> ())?,
	-- Builds the content pinned to the top of the panel, kept out of the body scroll, each time the drawer mounts. Full bleed; apply padding on the header content.
	header: (() -> any)?,
	-- Builds the content pinned to the bottom of the panel, kept out of the body scroll, each time the drawer mounts. Full bleed; apply padding on the footer content.
	footer: (() -> any)?,
	-- Builds the main content between `header` and `footer` each time the drawer mounts. Scrolls on overflow unless `scrolls` is false. Full bleed; apply padding on the content.
	children: (() -> any)?,
	-- `false` fills the body with no scroll view, for content that scrolls itself. Defaults to `true`. Read once.
	scrolls: boolean?,
	-- Scrollbar on the scrolling body. `None` hides it, `Always` keeps it visible, and `Auto` shows it while hovered or scrolling. Defaults to `None`. Has no effect when `scrolls` is false.
	scrollBarVisibility: Value<ScrollBarVisibility?>?,
	-- Identifier for the drawer root. Defaults to `--foundation-internal-drawer`.
	testId: string?,
	-- Receives the panel each time the drawer mounts.
	ref: ((instance: GuiObject) -> ())?,
}

return {}
