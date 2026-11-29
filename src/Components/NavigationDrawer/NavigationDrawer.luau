local ElevationLayer = require("../../Enums/ElevationLayer")
local InternalDrawer = require("../InternalDrawer")
local InternalDrawerBackdrop = require("../../Enums/InternalDrawerBackdrop")
local InternalDrawerLayout = require("../../Enums/InternalDrawerLayout")
local InternalDrawerShadow = require("../../Enums/InternalDrawerShadow")
local InternalDrawerSide = require("../../Enums/InternalDrawerSide")
local InternalDrawerTypes = require("../InternalDrawer/Types")
local Logger = require("../../Utility/Logger")
local OnCloseCallbackReason = require("../../Enums/OnCloseCallbackReason")
local SwipeBehavior = require("../../Enums/SwipeBehavior")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local useElevation = require("../../Providers/Elevation/useElevation")
local useHardwareInsets = require("../Sheet/useHardwareInsets")
local useOverlay = require("../../Providers/Overlay/useOverlay")
local useTokens = require("../../Providers/Style/useTokens")
local withDefaults = require("../../Utility/withDefaults")
type InternalDrawerSwipeToDismiss = InternalDrawerTypes.InternalDrawerSwipeToDismiss
type InternalDrawerSwipeToOpen = InternalDrawerTypes.InternalDrawerSwipeToOpen
type SwipeBehavior = SwipeBehavior.SwipeBehavior
type OnCloseCallbackReason = OnCloseCallbackReason.OnCloseCallbackReason
type Value<T> = Types.Value<T>

--* Empty configs turn each gesture on with InternalDrawer's default thresholds. Frozen, so a source returning them
--* again is not a change.
local SWIPE_TO_DISMISS: InternalDrawerSwipeToDismiss = table.freeze({}) :: any
local SWIPE_TO_OPEN: InternalDrawerSwipeToOpen = table.freeze({}) :: any

export type NavigationDrawerProps = {
	-- Builds the body each time the drawer mounts. Scrolls when it overflows the space between `header` and `footer`.
	children: (() -> any)?,
	-- Builds the content pinned to the bottom each time the drawer mounts. Content that should scroll away belongs in `children`.
	footer: (() -> any)?,
	-- Builds the content pinned to the top each time the drawer mounts. Content that should scroll away belongs in `children`.
	header: (() -> any)?,
	-- Whether the drawer is open. Setting it to false plays the exit animation before the drawer unmounts.
	isOpen: Value<boolean>,
	-- Called when the user asks to close the drawer, including a backdrop click or a swipe toward the left edge. The consumer closes it by setting `isOpen` to false.
	onClose: (reason: OnCloseCallbackReason) -> (),
	-- Called after the exit animation finishes and the drawer unmounts.
	onCloseComplete: (() -> ())?,
	-- Called when a swipe inward from the left edge commits to opening. Set `isOpen` to true to open the drawer. Omitted, the swipe previews and then closes. Has no effect unless `swipe` is `Open` or `OpenAndDismiss`.
	onOpen: (() -> ())?,
	-- Called once when the enter animation finishes and the drawer is fully open.
	onOpenComplete: (() -> ())?,
	-- Which swipes the drawer accepts. `Open` opens from the left edge, `Dismiss` dismisses toward the left edge, and `OpenAndDismiss` does both. Omitted drawers ignore swipes.
	swipe: Value<SwipeBehavior?>?,
	-- Identifier for the drawer root. Defaults to `--foundation-navigation-drawer`.
	testId: string?,
	-- Design pixels, scaled with the UI scale. Content never changes it, so long labels should wrap or truncate. On a narrow screen the drawer narrows to keep a strip of the backdrop visible. Defaults to 320.
	width: Value<number?>?,
	-- Receives the drawer's panel each time it mounts.
	ref: ((instance: GuiObject) -> ())?,
}

local defaultProps = {
	testId = "--foundation-navigation-drawer",
	width = 320,
}

--- A left-edge overlay for app navigation, with a pinned header and footer around a scrolling body. It renders into
--- the overlay on the Drawer elevation layer and returns nothing.
local function NavigationDrawer(navigationDrawerProps: NavigationDrawerProps)
	local props = withDefaults(navigationDrawerProps, defaultProps)
	local elevation = useElevation(ElevationLayer.Drawer, { stackAboveOwner = false })
	local overlay = useOverlay()
	local hardwareInsets = useHardwareInsets(overlay)
	local tokens = useTokens()

	--* Foundation's useScaledValue, for a width that may be a source.
	local function width(): number
		local current = tokens()
		local scaledValue = (Value.read(props.width) :: number) * current.Config.UI.Scale
		if scaledValue <= current.Size.Size_3000 then
			Logger:warning(
				"useScaledValue should be used for values larger than Size tokens. "
					.. "For smaller values, please align to a Size or derivative token."
			)
		end
		return scaledValue
	end

	local function swipe(): SwipeBehavior?
		return Value.read(props.swipe) :: SwipeBehavior?
	end

	InternalDrawer({
		elevation = elevation,
		isOpen = props.isOpen,
		onRequestClose = props.onClose,
		onOpenComplete = props.onOpenComplete,
		onCloseComplete = props.onCloseComplete,
		side = InternalDrawerSide.Start,
		width = width,
		outerBleed = function(): number?
			return hardwareInsets().left
		end,
		backdrop = InternalDrawerBackdrop.Dismissible,
		layout = InternalDrawerLayout.FullBleed,
		shadow = InternalDrawerShadow.Overlay300,
		backgroundColor = "bg-surface-100",
		header = props.header,
		footer = props.footer,
		swipeToDismiss = function(): InternalDrawerSwipeToDismiss?
			local current = swipe()
			local hasSwipeToDismiss = current == SwipeBehavior.Dismiss or current == SwipeBehavior.OpenAndDismiss
			return if hasSwipeToDismiss then SWIPE_TO_DISMISS else nil
		end,
		swipeToOpen = function(): InternalDrawerSwipeToOpen?
			local current = swipe()
			local hasSwipeToOpen = current == SwipeBehavior.Open or current == SwipeBehavior.OpenAndDismiss
			return if hasSwipeToOpen then SWIPE_TO_OPEN else nil
		end,
		onRequestOpen = props.onOpen,
		testId = props.testId,
		ref = props.ref,
		children = props.children,
	})
end

return NavigationDrawer
