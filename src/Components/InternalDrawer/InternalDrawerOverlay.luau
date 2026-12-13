local Vide = require("../../Packages/Vide")

local Backdrop = require("../Backdrop")
local Constants = require("../../Constants")
local ElevationProvider = require("../../Providers/Elevation/ElevationProvider")
local InternalDrawerBackdrop = require("../../Enums/InternalDrawerBackdrop")
local InternalDrawerDismissSwipe = require("./InternalDrawerDismissSwipe")
local InternalDrawerOpenPhase = require("../../Enums/InternalDrawerOpenPhase")
local InternalDrawerShadow = require("../../Enums/InternalDrawerShadow")
local InternalDrawerSide = require("../../Enums/InternalDrawerSide")
local InternalDrawerTypes = require("./Types")
local Motion = require("../../Utility/Motion")
local OnCloseCallbackReason = require("../../Enums/OnCloseCallbackReason")
local Padding = require("../Padding")
local ScrollView = require("../ScrollView")
local StateLayerAffordance = require("../../Enums/StateLayerAffordance")
local Value = require("../../Utility/Value")
local View = require("../View")
local drawerMotion = require("./drawerMotion")
local useInternalDrawerVariants = require("./useInternalDrawerVariants")
local useOverlay = require("../../Providers/Overlay/useOverlay")
local usePreferences = require("../../Providers/Preferences/usePreferences")
local useSurfaceWidth = require("./useSurfaceWidth")
local useTokens = require("../../Providers/Style/useTokens")

type InternalDrawerProps = InternalDrawerTypes.InternalDrawerProps
type InternalDrawerSide = InternalDrawerSide.InternalDrawerSide
type InternalDrawerVariantProps = useInternalDrawerVariants.InternalDrawerVariantProps
type OpenPhase = InternalDrawerOpenPhase.InternalDrawerOpenPhase
type DrawerMotion = drawerMotion.DrawerMotion
type Goal = Motion.Goal

export type InternalDrawerOverlayProps = {
	-- InternalDrawer's props, defaults applied.
	drawer: InternalDrawerProps,
	isOpen: () -> boolean,
	openPhase: () -> OpenPhase,
	drag: () -> number?,
	setDrag: drawerMotion.SetDrag,
	onExited: () -> (),
	testId: string,
}

local function noop() end

--- The drawer's panel, shadow, backdrop and dismiss capture, rendered into the overlay. Returns nothing.
local function InternalDrawerOverlay(props: InternalDrawerOverlayProps)
	local drawer = props.drawer
	local testId = props.testId
	local overlay = useOverlay()
	local tokens = useTokens()
	local preferences = usePreferences()
	local elevation = drawer.elevation
	local isOpen = props.isOpen
	local openPhase = props.openPhase

	local function side(): InternalDrawerSide
		return Value.read(drawer.side) :: InternalDrawerSide
	end
	local variant = Vide.derive(function(): InternalDrawerVariantProps
		return useInternalDrawerVariants(tokens(), Value.read(drawer.layout) :: any, side())
	end)
	local function hasShadow(): boolean
		return Value.read(drawer.shadow) == InternalDrawerShadow.Overlay300
	end
	local function reducedMotion(): boolean
		return preferences().reducedMotion == true
	end
	local function outerBleed(): number
		return (Value.read(drawer.outerBleed) :: number?) or 0
	end
	local function margin(): number
		return variant().surface.margin
	end
	local surfaceWidth, travel = useSurfaceWidth(function(): number
		return Value.read(drawer.width) :: number
	end, margin, outerBleed)

	--! Registered before the motors, so it runs first on unmount: a swipe session reset during unmount must not
	--! restart stopped motors.
	local alive = true
	Vide.cleanup(function()
		alive = false
	end)

	local panelSettled = true
	local backdropSettled = true
	local panelValue = 0
	local backdropValue = 1
	local awaitingOpen = false

	local holdClosed = Vide.derive(function(): boolean
		local phase = openPhase()
		return (phase == InternalDrawerOpenPhase.Dragging or phase == InternalDrawerOpenPhase.Requested)
			and not isOpen()
	end)
	local pressedClosed = Vide.derive(function(): boolean
		return openPhase() == InternalDrawerOpenPhase.Pressed and not isOpen()
	end)

	local function notifySettled()
		local suppressExit = Vide.untrack(holdClosed) or Vide.untrack(pressedClosed)
		if not Vide.untrack(isOpen) and not suppressExit and panelSettled and backdropSettled then
			props.onExited()
		elseif awaitingOpen and panelSettled and backdropSettled and panelValue == 1 and backdropValue == 0 then
			awaitingOpen = false
			if drawer.onOpenComplete then
				drawer.onOpenComplete()
			end
		end
	end

	local panelProgress, setPanelGoal = Motion.useAnimatedBinding(0, function(value: number)
		panelValue = value
		panelSettled = true
		notifySettled()
	end)
	local backdropTransparency, setBackdropGoal = Motion.useAnimatedBinding(1, function(value: number)
		backdropValue = value
		backdropSettled = true
		notifySettled()
	end)

	local motion: DrawerMotion = {
		panelProgress = panelProgress,
		backdropTransparency = backdropTransparency,
		setPanelGoal = function(goal: Goal)
			if alive then
				setPanelGoal(goal)
			end
		end,
		setBackdropGoal = function(goal: Goal)
			if alive then
				setBackdropGoal(goal)
			end
		end,
		drag = props.drag,
		setDrag = props.setDrag,
	}

	local function displayedPanel(): number
		local dragged = props.drag()
		return if dragged ~= nil then dragged else panelProgress()
	end
	local function displayedBackdrop(): number
		local dragged = props.drag()
		return if dragged ~= nil then 1 - dragged else backdropTransparency()
	end

	Vide.effect(function()
		local open = isOpen()
		local hold = holdClosed()
		local pressed = pressedClosed()
		local reduced = reducedMotion()
		Vide.untrack(function()
			if hold then
				drawerMotion.hold(motion)
				return
			end
			if pressed then
				--* Leaves the resting closed motors alone so the press can stay mounted.
				return
			end

			panelSettled = false
			backdropSettled = false
			awaitingOpen = open and drawer.onOpenComplete ~= nil
			drawerMotion.animate(motion, open, tokens(), reduced)
		end)
	end)

	local function onBackdropActivated()
		if Value.read(drawer.backdrop) == InternalDrawerBackdrop.Dismissible and Vide.untrack(isOpen) then
			drawer.onRequestClose(OnCloseCallbackReason.BackdropClick)
		end
	end

	local function surfaceSize(): UDim2
		return UDim2.new(0, surfaceWidth() + outerBleed(), 1, -variant().surface.margin * 2)
	end
	local function surfacePosition(): UDim2
		local value = displayedPanel()
		local surface = variant().surface
		local width = surfaceWidth()
		local bleed = outerBleed()
		local xOffset
		--* Closed panels sit outerBleed past the overlay edge so they clear the hardware inset. Open leaves this at zero.
		local hiddenBleed = (1 - value) * bleed
		if side() == InternalDrawerSide.End then
			--* Top-left anchor, so the open width is the negative X offset.
			xOffset = -value * (width + surface.margin) + hiddenBleed
		else
			local hiddenOffset = (1 - value) * width
			xOffset = surface.openOffsetSign * surface.margin * value
				+ surface.hiddenOffsetSign * (hiddenOffset + bleed + hiddenBleed)
		end
		return UDim2.new(surface.anchorScaleX, xOffset, 0, surface.margin)
	end

	local function Slot(name: string, layoutOrder: number, build: () -> any): GuiObject
		local slot = View({
			LayoutOrder = layoutOrder,
			tag = "col size-full-0 auto-y",
			testId = `{testId}--{string.lower(name)}`,
			children = build(),
		})
		slot.Name = name
		return slot
	end

	local scrollingFrame: ScrollingFrame? = nil

	local function Body(): GuiObject
		local children = if drawer.children then drawer.children() else nil
		local body
		if drawer.scrolls == false then
			body = View({
				LayoutOrder = 2,
				tag = "fill size-full-0",
				testId = `{testId}--body`,
				children = children,
			})
		else
			local content = View({
				tag = "col size-full-0 auto-y",
				testId = `{testId}--body-content`,
				children = children,
			})
			content.Name = "Children"
			body = ScrollView({
				LayoutOrder = 2,
				selection = {
					Selectable = false,
				},
				scroll = {
					AutomaticCanvasSize = Enum.AutomaticSize.Y,
					CanvasSize = UDim2.fromScale(1, 0),
					ScrollingDirection = Enum.ScrollingDirection.Y,
					scrollBarVisibility = drawer.scrollBarVisibility :: any,
				},
				tag = "fill size-full-0",
				scrollingFrameRef = function(frame: ScrollingFrame)
					scrollingFrame = frame
				end,
				testId = `{testId}--body`,
				children = content,
			})
		end
		body.Name = "Body"
		return body
	end

	local function Container(): GuiObject
		local column = View({
			tag = "col size-full",
			testId = `{testId}--column`,
			children = {
				Vide.show(function()
					return outerBleed() > 0
				end, function()
					local padding = Padding({
						value = {
							left = function()
								return UDim.new(0, if side() == InternalDrawerSide.End then 0 else outerBleed())
							end,
							right = function()
								return UDim.new(0, if side() == InternalDrawerSide.End then outerBleed() else 0)
							end,
						},
						testId = `{testId}--column--padding`,
					})
					padding.Name = "Padding"
					return padding
				end),
				ElevationProvider.ElevationOwnerScope({
					owner = elevation,
					children = function()
						local slots: { GuiObject } = {}
						if drawer.header then
							table.insert(slots, Slot("Header", 1, drawer.header))
						end
						table.insert(slots, Body())
						if drawer.footer then
							table.insert(slots, Slot("Footer", 3, drawer.footer))
						end
						return slots
					end,
				}),
			},
		})
		column.Name = "Content"

		local surface = View({
			Size = surfaceSize,
			Position = surfacePosition,
			ClipsDescendants = true,
			ZIndex = function()
				return if hasShadow() then 3 else 2
			end,
			stateLayer = {
				affordance = StateLayerAffordance.None,
			},
			--* Sinks activation so clicks on the surface do not reach the backdrop.
			onActivated = noop,
			selection = Constants.MODAL.DISABLE_SELECTION,
			selectionGroup = Constants.MODAL.TRAP_FOCUS,
			tag = function()
				return `{variant().surface.tag} {Value.read(drawer.backgroundColor)}`
			end,
			testId = testId,
			children = {
				column,
				Vide.show(function()
					return variant().innerEdge.isVisible
				end, function()
					local innerEdge = View({
						Size = function()
							return UDim2.new(0, variant().innerEdge.thickness, 1, 0)
						end,
						backgroundStyle = function()
							return variant().innerEdge.backgroundStyle
						end,
						ZIndex = 2,
						tag = function()
							return variant().innerEdge.tag
						end,
						testId = `{testId}--inner-edge`,
					})
					innerEdge.Name = "InnerEdge"
					return innerEdge
				end),
			},
		})
		surface.Name = "Surface"
		if drawer.ref then
			drawer.ref(surface)
		end

		local backdrop = Backdrop({
			ZIndex = 1,
			transparency = displayedBackdrop,
			onActivated = onBackdropActivated,
			testId = `{testId}--backdrop`,
		})
		backdrop.Name = "Backdrop"

		local container = View({
			Visible = function()
				return openPhase() ~= InternalDrawerOpenPhase.Pressed
			end,
			ZIndex = elevation.zIndex,
			tag = "size-full",
			testId = `{testId}--container`,
			children = {
				surface,
				Vide.show(hasShadow, function()
					local shadow = View({
						Size = surfaceSize,
						Position = surfacePosition,
						ZIndex = 2,
						tag = function()
							return variant().shadow.tag
						end,
						testId = `{testId}--shadow`,
					})
					shadow.Name = "Shadow"
					return shadow
				end),
				backdrop,
				--* Above the panel and the backdrop so the release does not activate either one.
				Vide.show(function()
					return Value.read(drawer.swipeToDismiss)
				end, function(config)
					return InternalDrawerDismissSwipe({
						config = config,
						panel = surface,
						backdrop = backdrop,
						scrollingFrame = scrollingFrame,
						travel = travel,
						side = side,
						isOpen = isOpen,
						motion = motion,
						onRequestClose = drawer.onRequestClose,
						testId = testId,
					})
				end),
			},
		})
		container.Name = "Overlay"
		return container
	end

	Vide.show(overlay, function(target: () -> GuiBase2d)
		local container = Container()
		Vide.effect(function()
			container.Parent = target()
		end)
		Vide.cleanup(container)
		return nil
	end)
end

return InternalDrawerOverlay
