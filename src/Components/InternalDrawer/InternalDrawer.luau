local Vide = require("../../Packages/Vide")

local InternalDrawerEdgeSwipe = require("./InternalDrawerEdgeSwipe")
local InternalDrawerOpenPhase = require("../../Enums/InternalDrawerOpenPhase")
local InternalDrawerOverlay = require("./InternalDrawerOverlay")
local InternalDrawerSide = require("../../Enums/InternalDrawerSide")
local InternalDrawerTypes = require("./Types")
local ScrollBarVisibility = require("../../Enums/ScrollBarVisibility")
local Value = require("../../Utility/Value")
local drawerMotion = require("./drawerMotion")
local useInternalDrawerVariants = require("./useInternalDrawerVariants")
local useSurfaceWidth = require("./useSurfaceWidth")
local useTokens = require("../../Providers/Style/useTokens")
local withDefaults = require("../../Utility/withDefaults")

export type InternalDrawerProps = InternalDrawerTypes.InternalDrawerProps

type InternalDrawerSide = InternalDrawerSide.InternalDrawerSide
type OpenPhase = InternalDrawerOpenPhase.InternalDrawerOpenPhase

local defaultProps = {
	outerBleed = 0,
	scrolls = true,
	scrollBarVisibility = ScrollBarVisibility.None,
	testId = "--foundation-internal-drawer",
}

--- A panel that slides in from a screen edge over a backdrop, with a pinned header and footer around a scrolling
--- body. It renders into the overlay and returns nothing. Setting `isOpen` to false plays the exit animation, then
--- unmounts the panel and calls `onCloseComplete`.
local function InternalDrawer(internalDrawerProps: InternalDrawerProps)
	local props = withDefaults(internalDrawerProps, defaultProps)
	local tokens = useTokens()
	local testId: string = props.testId

	local function isOpen(): boolean
		return Value.read(props.isOpen) == true
	end
	local function side(): InternalDrawerSide
		return Value.read(props.side) :: InternalDrawerSide
	end
	local function outerBleed(): number
		return (Value.read(props.outerBleed) :: number?) or 0
	end
	local function margin(): number
		return useInternalDrawerVariants(tokens(), Value.read(props.layout) :: any, side()).surface.margin
	end
	local _surfaceWidth, travel = useSurfaceWidth(function(): number
		return Value.read(props.width) :: number
	end, margin, outerBleed)

	local isMounted = Vide.source(Vide.untrack(isOpen))
	local openPhase = Vide.source(InternalDrawerOpenPhase.Idle :: OpenPhase)
	local getOpenPhase: () -> OpenPhase = openPhase
	local opened = Vide.untrack(isOpen)
	local drag, setDrag = drawerMotion.useDrag()

	--* React resets the phase while rendering an open drawer, so an open drawer is always Idle.
	local phase = Vide.derive(function(): OpenPhase
		return if isOpen() then InternalDrawerOpenPhase.Idle else getOpenPhase()
	end)

	Vide.effect(function()
		if isOpen() then
			Vide.untrack(function()
				opened = true
				isMounted(true)
				openPhase(InternalDrawerOpenPhase.Idle)
			end)
		end
	end)

	local function onExited()
		local shouldNotify = opened
		opened = false
		isMounted(false)
		openPhase(InternalDrawerOpenPhase.Idle)
		if shouldNotify and props.onCloseComplete then
			props.onCloseComplete()
		end
	end

	local function setPhase(nextPhase: OpenPhase)
		if nextPhase == InternalDrawerOpenPhase.Idle and Vide.untrack(phase) ~= InternalDrawerOpenPhase.Pressed then
			return
		end
		openPhase(if Vide.untrack(isOpen) then InternalDrawerOpenPhase.Idle else nextPhase)
		if nextPhase == InternalDrawerOpenPhase.Requested then
			if props.onRequestOpen then
				props.onRequestOpen()
			end
			--* A consumer may leave the drawer closed after onRequestOpen. It then settles closed from the drag.
			if Vide.untrack(getOpenPhase) == InternalDrawerOpenPhase.Requested and not Vide.untrack(isOpen) then
				openPhase(InternalDrawerOpenPhase.Settling)
			end
		end
	end

	local showOverlay = Vide.derive(function(): boolean
		return isOpen() or isMounted() or phase() ~= InternalDrawerOpenPhase.Idle
	end)

	Vide.show(function()
		return Value.read(props.swipeToOpen)
	end, function(config)
		InternalDrawerEdgeSwipe({
			config = config,
			side = side,
			outerBleed = outerBleed,
			travel = travel,
			isOpen = isOpen,
			zIndex = props.elevation.zIndex,
			setPhase = setPhase,
			setDrag = setDrag,
			testId = testId,
		})
		return nil
	end)

	Vide.show(showOverlay, function()
		InternalDrawerOverlay({
			drawer = props,
			isOpen = isOpen,
			openPhase = phase,
			drag = drag,
			setDrag = setDrag,
			onExited = onExited,
			testId = testId,
		})
		return nil
	end)
end

return InternalDrawer
