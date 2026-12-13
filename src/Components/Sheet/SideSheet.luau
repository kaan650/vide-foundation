local Vide = require("../../Packages/Vide")

local CloseAffordance = require("../CloseAffordance")
local CloseAffordanceVariant = require("../../Enums/CloseAffordanceVariant")
local DialogSize = require("../../Enums/DialogSize")
local ElevationLayer = require("../../Enums/ElevationLayer")
local InternalDrawer = require("../InternalDrawer")
local InternalDrawerBackdrop = require("../../Enums/InternalDrawerBackdrop")
local InternalDrawerLayout = require("../../Enums/InternalDrawerLayout")
local InternalDrawerShadow = require("../../Enums/InternalDrawerShadow")
local InternalDrawerSide = require("../../Enums/InternalDrawerSide")
local SheetContext = require("./SheetContext")
local SheetType = require("./SheetType")
local SheetTypes = require("./Types")
local Value = require("../../Utility/Value")
local View = require("../View")
local createSheetContextValue = require("./createSheetContextValue")
local useElevation = require("../../Providers/Elevation/useElevation")
local useHardwareInsets = require("./useHardwareInsets")
local useOverlay = require("../../Providers/Overlay/useOverlay")
local useScreenSize = require("./useScreenSize")
local useTokens = require("../../Providers/Style/useTokens")
local withDefaults = require("../../Utility/withDefaults")

type DialogSize = DialogSize.DialogSize
type InternalDrawerLayout = InternalDrawerLayout.InternalDrawerLayout
type SheetProps = SheetTypes.SheetProps

export type SideSheetProps = {
	displaySize: () -> Enum.DisplaySize,
	-- Receives the sheet's close function, for Sheet's `sheetRef`.
	setClose: (close: () -> ()) -> (),
} & SheetProps

local SIDE_SHEET_WIDTHS: { [DialogSize]: { TARGET_WIDTH: number, MIN: number, MAX: number } } = {
	[DialogSize.Medium] = {
		TARGET_WIDTH = 0.40,
		MIN = 360,
		MAX = 440,
	},
	[DialogSize.Large] = {
		TARGET_WIDTH = 0.5,
		MIN = 440,
		MAX = 640,
	},
}

local defaultProps = {
	testId = "--foundation-sheet",
	size = DialogSize.Medium,
}

--- A sheet that slides in from the right edge, full height, as an InternalDrawer. On small displays it is flush with
--- the screen edge and extends under the right safe-area inset.
local function SideSheet(sideSheetProps: SideSheetProps)
	local props = withDefaults(sideSheetProps, defaultProps)
	local testId: string = props.testId
	local tokens = useTokens()
	local elevation = useElevation(ElevationLayer.Sheet, { stackAboveOwner = false })
	local screenSize = useScreenSize()
	local overlay = useOverlay()
	local hardwareInsets = useHardwareInsets(overlay)

	local function isSmallDisplay(): boolean
		return props.displaySize() == Enum.DisplaySize.Small
	end
	local function width(): number
		local spec = SIDE_SHEET_WIDTHS[Value.read(props.size) :: DialogSize]
		local scale = tokens().Config.UI.Scale
		return math.clamp(screenSize().X * spec.TARGET_WIDTH, spec.MIN * scale, spec.MAX * scale)
	end

	local isOpen = Vide.source(true)
	local function closeSheet()
		isOpen(false)
	end
	props.setClose(closeSheet)

	local context = createSheetContextValue(SheetType.Side, testId, closeSheet)
	context.hasRadius = function()
		return not isSmallDisplay()
	end

	local function Content(): GuiObject
		local body = View({
			tag = "col items-center size-full-full clip",
			children = SheetContext(context, function()
				return if props.children then props.children() else nil
			end),
		})
		body.Name = "Body"

		local closeAffordance = CloseAffordance({
			onActivated = closeSheet,
			NextSelectionDown = context.contentStartRef,
			variant = function()
				return if context.hasFullBleed()
					then CloseAffordanceVariant.OverMedia
					else CloseAffordanceVariant.Utility
			end,
			Position = function()
				local margin = tokens().Margin.Small
				return UDim2.new(1, -margin, 0, margin)
			end,
			AnchorPoint = Vector2.new(1, 0),
			Visible = function()
				return not context.hasHeader()
			end,
			testId = `{testId}--close-affordance`,
		}) :: GuiObject
		closeAffordance.Name = "CloseAffordance"
		context.setCloseAffordanceRef(closeAffordance)

		local content = View({
			tag = "size-full",
			children = { body, closeAffordance },
		})
		content.Name = "Content"
		return content
	end

	InternalDrawer({
		elevation = elevation,
		isOpen = function()
			return isOpen()
		end,
		onRequestClose = function()
			closeSheet()
		end,
		onCloseComplete = props.onClose,
		side = InternalDrawerSide.End,
		backdrop = InternalDrawerBackdrop.Dismissible,
		width = width,
		outerBleed = function()
			return if isSmallDisplay() then hardwareInsets().right else 0
		end,
		layout = function(): InternalDrawerLayout
			return if isSmallDisplay() then InternalDrawerLayout.FullBleed else InternalDrawerLayout.Inset
		end,
		shadow = InternalDrawerShadow.Overlay300,
		backgroundColor = "bg-surface-100",
		scrolls = false,
		testId = testId,
		ref = props.ref,
		children = Content,
	})
end

return SideSheet
