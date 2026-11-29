local Vide = require("../../Packages/Vide")

local Constants = require("../../Constants")
local InternalDrawerSide = require("../../Enums/InternalDrawerSide")
local InternalDrawerTypes = require("./Types")
local OnCloseCallbackReason = require("../../Enums/OnCloseCallbackReason")
local StateLayerAffordance = require("../../Enums/StateLayerAffordance")
local View = require("../View")
local dismissSwipeHandlers = require("./dismissSwipeHandlers")
local drawerMotion = require("./drawerMotion")
local swipeMath = require("./swipeMath")
local usePreferences = require("../../Providers/Preferences/usePreferences")
local useSwipeSession = require("./useSwipeSession")
local useTokens = require("../../Providers/Style/useTokens")

type InternalDrawerSide = InternalDrawerSide.InternalDrawerSide
type InternalDrawerSwipeToDismiss = InternalDrawerTypes.InternalDrawerSwipeToDismiss
type OnCloseCallbackReason = OnCloseCallbackReason.OnCloseCallbackReason

type DrawerMotion = drawerMotion.DrawerMotion
type Latest = dismissSwipeHandlers.DismissSwipeLatest
type Session = dismissSwipeHandlers.DismissSwipeSession

export type InternalDrawerDismissSwipeProps = {
	config: () -> InternalDrawerSwipeToDismiss,
	panel: GuiObject,
	backdrop: GuiObject,
	scrollingFrame: ScrollingFrame?,
	travel: () -> number,
	side: () -> InternalDrawerSide,
	isOpen: () -> boolean,
	motion: DrawerMotion,
	onRequestClose: (reason: OnCloseCallbackReason) -> (),
	testId: string,
}

local function noop() end

--- Tracks a drag toward the closed edge from the panel or the backdrop. Returns the full-size capture that sinks
--- the release while a drag is claimed.
local function InternalDrawerDismissSwipe(props: InternalDrawerDismissSwipeProps): GuiObject
	local tokens = useTokens()
	local preferences = usePreferences()
	local captureRef = { current = nil :: GuiObject? }

	local function animate(isOpen: boolean)
		local reducedMotion = Vide.untrack(preferences).reducedMotion == true
		drawerMotion.animate(props.motion, isOpen, Vide.untrack(tokens), reducedMotion)
	end

	local function onClaim()
		drawerMotion.hold(props.motion)
	end

	local function onRelease(dismiss: boolean)
		if dismiss then
			props.onRequestClose(OnCloseCallbackReason.Swipe)
			--* A consumer that keeps the drawer open gets it snapped back.
			if Vide.untrack(props.isOpen) then
				animate(true)
			end
		else
			animate(true)
		end
	end

	local function onCancel()
		animate(Vide.untrack(props.isOpen))
	end

	useSwipeSession(function(): Latest
		local distanceFraction, velocityThreshold = swipeMath.resolveThresholds(props.config())
		return {
			side = props.side(),
			travel = props.travel(),
			isOpen = props.isOpen(),
			distanceFraction = distanceFraction,
			velocityThreshold = velocityThreshold,
			onClaim = onClaim,
			setDrag = props.motion.setDrag,
			onRelease = onRelease,
			onCancel = onCancel,
		}
	end, function(latestRef: { current: Latest }): Session
		return {
			gesture = nil,
			latest = latestRef,
			panelRef = { current = props.panel },
			backdropRef = { current = props.backdrop },
			scrollingFrameRef = { current = props.scrollingFrame },
			captureRef = captureRef,
			unlock = nil,
		}
	end, dismissSwipeHandlers, props.isOpen)

	local capture = View({
		Visible = false,
		ZIndex = 5,
		onActivated = noop,
		selection = Constants.MODAL.DISABLE_SELECTION,
		stateLayer = {
			affordance = StateLayerAffordance.None,
		},
		tag = "size-full",
		testId = `{props.testId}--swipe-capture`,
	})
	capture.Name = "Swipe"
	captureRef.current = capture
	return capture
end

return InternalDrawerDismissSwipe
