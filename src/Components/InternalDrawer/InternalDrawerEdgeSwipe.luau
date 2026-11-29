local Vide = require("../../Packages/Vide")

local InternalDrawerOpenPhase = require("../../Enums/InternalDrawerOpenPhase")
local InternalDrawerSide = require("../../Enums/InternalDrawerSide")
local InternalDrawerTypes = require("./Types")
local create = require("../../Utility/create")
local edgeSwipeHandlers = require("./edgeSwipeHandlers")
local getTestIdTag = require("../../Utility/getTestIdTag")
local swipeMath = require("./swipeMath")
local tags = require("../../Utility/tags")
local useHardwareInsets = require("../Sheet/useHardwareInsets")
local useOverlay = require("../../Providers/Overlay/useOverlay")
local useSwipeSession = require("./useSwipeSession")
local useTokens = require("../../Providers/Style/useTokens")

type InternalDrawerSide = InternalDrawerSide.InternalDrawerSide
type InternalDrawerSwipeToOpen = InternalDrawerTypes.InternalDrawerSwipeToOpen
type OpenPhase = InternalDrawerOpenPhase.InternalDrawerOpenPhase

type Latest = edgeSwipeHandlers.EdgeSwipeLatest
type Session = edgeSwipeHandlers.EdgeSwipeSession

export type InternalDrawerEdgeSwipeProps = {
	config: () -> InternalDrawerSwipeToOpen,
	side: () -> InternalDrawerSide,
	outerBleed: () -> number,
	travel: () -> number,
	isOpen: () -> boolean,
	zIndex: number,
	setPhase: (phase: OpenPhase) -> (),
	setDrag: (progress: number?) -> (),
	testId: string,
}

--- The invisible screen-edge strip that starts a swipe-to-open. It renders into the overlay and returns nothing.
local function InternalDrawerEdgeSwipe(props: InternalDrawerEdgeSwipeProps)
	local overlay = useOverlay()
	local hardwareInsets = useHardwareInsets(overlay)
	local tokens = useTokens()
	local edgeRef = { current = nil :: GuiObject? }
	local setPhase = props.setPhase

	local function onPress()
		setPhase(InternalDrawerOpenPhase.Pressed)
	end
	local function onPressEnd()
		setPhase(InternalDrawerOpenPhase.Idle)
	end
	local function onClaim()
		setPhase(InternalDrawerOpenPhase.Dragging)
	end
	local function onDragCancel()
		setPhase(InternalDrawerOpenPhase.Settling)
	end
	local function onCommit()
		setPhase(InternalDrawerOpenPhase.Requested)
	end

	useSwipeSession(
		function(): Latest
			local distanceFraction, velocityThreshold = swipeMath.resolveThresholds(props.config())
			return {
				side = props.side(),
				travel = props.travel(),
				isOpen = props.isOpen(),
				distanceFraction = distanceFraction,
				velocityThreshold = velocityThreshold,
				onPress = onPress,
				onPressEnd = onPressEnd,
				onClaim = onClaim,
				onDragCancel = onDragCancel,
				onCommit = onCommit,
				setDrag = props.setDrag,
			}
		end,
		function(latestRef: { current: Latest }): Session
			return {
				gesture = nil,
				latest = latestRef,
				edgeRef = edgeRef,
			}
		end,
		edgeSwipeHandlers,
		function()
			return not props.isOpen()
		end
	)

	local function isEnd(): boolean
		return props.side() == InternalDrawerSide.End
	end

	--* The overlay sits inside the device safe area, so the strip reaches past it to start at the screen edge.
	local function bleed(): number
		local current = overlay()
		local screenGui = if current then current:FindFirstAncestorWhichIsA("ScreenGui") else nil
		local insetsFromDevice = screenGui ~= nil and screenGui.ScreenInsets == Enum.ScreenInsets.DeviceSafeInsets
		local insets = hardwareInsets()
		local deviceInset = if not insetsFromDevice then 0 elseif isEnd() then insets.right else insets.left
		return math.max(props.outerBleed(), deviceInset)
	end

	local function stripWidth(): number
		local edgeWidth = props.config().edgeWidth
		return (if edgeWidth ~= nil then edgeWidth else tokens().Size.Size_600) + bleed()
	end

	Vide.show(overlay, function(target: () -> GuiBase2d)
		local edge = create("Frame")({
			Name = "Edge",
			Active = false,
			AnchorPoint = function()
				return Vector2.new(if isEnd() then 1 else 0, 0)
			end,
			Size = function()
				return UDim2.new(0, stripWidth(), 1, 0)
			end,
			Position = function()
				local current = bleed()
				return if isEnd() then UDim2.new(1, current, 0, 0) else UDim2.fromOffset(-current, 0)
			end,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Selectable = false,
			ZIndex = props.zIndex,
			Visible = function()
				return not props.isOpen()
			end,
			tags(getTestIdTag(props.testId, "edge")),
		}) :: Frame
		edgeRef.current = edge
		Vide.effect(function()
			edge.Parent = target()
		end)
		Vide.cleanup(function()
			edgeRef.current = nil
			edge:Destroy()
		end)
		return nil
	end)
end

return InternalDrawerEdgeSwipe
