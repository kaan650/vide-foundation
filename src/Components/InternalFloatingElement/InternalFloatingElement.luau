local Vide = require("../../Packages/Vide")

local Constants = require("../../Constants")
local ElevationLayer = require("../../Enums/ElevationLayer")
local ElevationProvider = require("../../Providers/Elevation/ElevationProvider")
local ScreenRegion = require("../../Providers/ScreenRegion/ScreenRegion")
local ScreenRegionKind = require("../../Providers/ScreenRegion/ScreenRegionKind")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local View = require("../View")
local named = require("../../Utility/named")
local rebuildOn = require("../../Utility/rebuildOn")
local useElevation = require("../../Providers/Elevation/useElevation")
local useOverlay = require("../../Providers/Overlay/useOverlay")
local useOverlayTransition = require("../../Utility/useOverlayTransition")
local useRegionEntry = require("../../Providers/ScreenRegion/useRegionEntry")
local useScaledValue = require("../../Utility/useScaledValue")
local useStableContainer = require("../../Utility/useStableContainer")
local useTokens = require("../../Providers/Style/useTokens")
local withCommonProps = require("../../Utility/withCommonProps")
local withDefaults = require("../../Utility/withDefaults")

type ElevationLayer = ElevationLayer.ElevationLayer
type OverlayTransition = useOverlayTransition.OverlayTransition
type ScreenRegion = ScreenRegion.ScreenRegion
type ScreenRegionKind = ScreenRegionKind.ScreenRegionKind
type Value<T> = Types.Value<T>

-- The screen region the content queues in, and the kind its policy applies. Omit to show whenever open.
export type FloatingQueue = {
	region: ScreenRegion,
	kind: ScreenRegionKind,
}

export type InternalFloatingElementProps = {
	-- Whether the content is shown. Switching to false plays the exit transition before unmounting.
	isOpen: Value<boolean>,
	-- Called once the exit transition finishes and the content unmounts after a close.
	onCloseComplete: (() -> ())?,
	-- Elevation band the content renders in.
	layer: ElevationLayer,
	-- Screen region queue shared with other surfaces. The region's policy decides when the content may show; while it may not, the content is hidden but stays open.
	queue: FloatingQueue?,
	-- Content pinned to the bottom of the screen, laid out in a centered column. Built each time the content mounts. Each child needs a `LayoutOrder`.
	children: (() -> any)?,
	-- Receives the content column when it mounts and nil when it unmounts.
	ref: ((content: GuiObject?) -> ())?,
} & Types.CommonProps

local defaultProps = {
	testId = "--foundation-floating-element",
}

local contentDefaults = {
	LayoutOrder = 1,
}

local function FloatingContent(props: InternalFloatingElementProps, transition: OverlayTransition): () -> any
	local testId = props.testId
	local tokens = useTokens()
	local overlay = useOverlay()
	local elevation = useElevation(props.layer, { stackAboveOwner = false })
	local maxWidth = useScaledValue(Constants.FLOATING_MAX_WIDTH)
	local stableContainer, setTransitionHost = useStableContainer()
	local contentHeight = Vide.source(0)

	--* The overlay shadow reaches about 30px past the content, so the host leaves that much room on every side and is
	--* offset by the difference to keep the content `Padding.Large` from the screen edges.
	local function shadowRoom(): number
		return tokens().Size.Size_800
	end
	local function overhang(): number
		return shadowRoom() - tokens().Padding.Large
	end

	--* Like CenterSheet's, the host is sized to the content plus room for its shadow rather than auto-sized or
	--* screen-sized, so the CanvasGroup it becomes while fading renders the content at full resolution.
	local function Transition(isAnimating: boolean): GuiObject
		local host = View({
			ZIndex = elevation.zIndex,
			AnchorPoint = Vector2.new(0.5, 1),
			Position = function()
				return UDim2.new(0.5, 0, 1, overhang() + (1 - transition.progress()) * tokens().Size.Size_800)
			end,
			Size = function()
				return UDim2.new(1, overhang() * 2, 0, contentHeight() + shadowRoom() * 2)
			end,
			sizeConstraint = {
				MaxSize = function()
					return Vector2.new(maxWidth() + shadowRoom() * 2, math.huge)
				end,
			},
			--* A CanvasGroup renders through a texture, which softens text, so only fade through one while animating.
			GroupTransparency = if isAnimating
				then function()
					return 1 - transition.progress()
				end
				else nil,
			testId = `{testId}--transition`,
		})
		setTransitionHost(host)
		return host
	end

	local function Overlay(): GuiObject
		local container = View({
			ZIndex = elevation.zIndex,
			tag = "size-full",
			testId = `{testId}--container`,
			children = named("Transition", rebuildOn(transition.isAnimating, Transition)),
		})
		container.Name = "Overlay"
		return container
	end

	local contentProps: View.ViewProps = withCommonProps(
		withDefaults(props, contentDefaults),
		{
			tag = "col align-x-center size-full-0 auto-y",
			children = ElevationProvider.ElevationOwnerScope({
				owner = elevation,
				children = function()
					return if props.children then props.children() else nil
				end,
			}),
		} :: View.ViewProps
	)
	local onAbsoluteSizeChanged = props.onAbsoluteSizeChanged
	contentProps.onAbsoluteSizeChanged = function(rbx: GuiObject)
		contentHeight(rbx.AbsoluteSize.Y)
		if onAbsoluteSizeChanged then
			onAbsoluteSizeChanged(rbx)
		end
	end
	local content = View(contentProps)
	content.Name = "Content"

	local layout = View({
		padding = function()
			return UDim.new(0, shadowRoom())
		end,
		tag = "col align-x-center size-full",
		children = content,
	})
	layout.Name = "StableContent"
	layout.Parent = stableContainer

	local ref = props.ref
	if ref then
		ref(content)
		Vide.cleanup(function()
			ref(nil)
		end)
	end

	Vide.show(overlay, function(target: () -> GuiBase2d)
		local container = Overlay()
		Vide.effect(function()
			container.Parent = target()
		end)
		Vide.cleanup(function()
			container.Parent = nil
		end)
		return container
	end)

	return Vide.show(function()
		return overlay() == nil
	end, Overlay)
end

--- Pins content to the bottom of the screen in the overlay, above the page in `layer`. It fades and rises in while
--- `isOpen` is true, and fades and drops out before unmounting. Returns the in-place content as a source, nil while
--- it is in the overlay.
local function InternalFloatingElement(floatingElementProps: InternalFloatingElementProps): () -> any
	local props = withDefaults(floatingElementProps, defaultProps)
	local queue = props.queue
	local onCloseComplete = props.onCloseComplete

	local function isOpen(): boolean
		return Value.read(props.isOpen) == true
	end

	local regionEntry = useRegionEntry(if queue then queue.region else nil, {
		kind = if queue then queue.kind else ScreenRegionKind.FloatingBanner,
		isOpen = isOpen,
	})

	--* The region hides the content without closing it, so only a real close is reported.
	local transition = useOverlayTransition({
		isOpen = function()
			return isOpen() and regionEntry.isVisible()
		end,
		onExited = function()
			if not Vide.untrack(isOpen) and onCloseComplete then
				onCloseComplete()
			end
		end,
	})

	return Vide.show(transition.isMounted, function()
		return FloatingContent(props, transition)
	end)
end

return InternalFloatingElement
