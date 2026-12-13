local Vide = require("../../Packages/Vide")

local ButtonVariant = require("../../Enums/ButtonVariant")
local ControlState = require("../../Enums/ControlState")
local IconButtonIndicatorType = require("../../Enums/IconButtonIndicatorType")
local InputSize = require("../../Enums/InputSize")
local StateLayerMode = require("../../Enums/StateLayerMode")
local StatusIndicator = require("../StatusIndicator")
local StatusIndicatorSize = require("../../Enums/StatusIndicatorSize")
local StatusIndicatorVariant = require("../../Enums/StatusIndicatorVariant")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local blendColors = require("../../Utility/blendColors")
local getStateLayerStyle = require("../Interactable/getStateLayerStyle")
local getStatusIndicatorMaskWidth = require("../StatusIndicator/getStatusIndicatorMaskWidth")
local getStatusIndicatorSize = require("../StatusIndicator/getStatusIndicatorSize")
local useIconButtonIndicatorVariants = require("./useIconButtonIndicatorVariants")
local useTokens = require("../../Providers/Style/useTokens")

type ButtonVariant = ButtonVariant.ButtonVariant
type ColorStyle = Types.ColorStyle
type ColorStyleValue = Types.ColorStyleValue
type ControlState = ControlState.ControlState
type IconButtonIndicatorType = IconButtonIndicatorType.IconButtonIndicatorType
type InputSize = InputSize.InputSize
type StateLayerMode = StateLayerMode.StateLayerMode
type StatusIndicatorSize = StatusIndicatorSize.StatusIndicatorSize
type Value<T> = Types.Value<T>

export type IconButtonIndicator = {
	-- What the indicator signals and where it sits: `Activity` is a top-right dot or count, `Status` a small
	-- bottom-right dot. Defaults to `Activity`.
	type: IconButtonIndicatorType?,
	-- Count shown in an `Activity` indicator; omit it for a dot. Small and XSmall buttons, and `Status` indicators,
	-- always show a dot.
	value: Value<number>?,
	-- Highest count shown before the indicator reads `max+`. Defaults to unlimited.
	max: number?,
	-- Set when the button sits over media or imagery, where no mask color would match; drops the mask. Implied when
	-- the button's `variant` is `OverMedia`. Defaults to `false`.
	isOverMedia: boolean?,
	-- Ring drawn around the indicator to separate it from the surface behind the button. Defaults to `Surface_0`;
	-- ignored over media.
	mask: ColorStyle?,
}

export type IconButtonIndicatorProps = {
	indicator: () -> IconButtonIndicator,
	buttonSize: () -> InputSize,
	buttonVariant: () -> ButtonVariant,
	isCircular: () -> boolean,
	buttonHalfSize: () -> number,
	buttonRadius: () -> number,
	-- The button's interaction state. A button without a backplate tints the area behind the indicator with it, so
	-- the mask takes on the same tint.
	controlState: () -> ControlState,
	stateLayerMode: () -> StateLayerMode?,
	testId: string,
}

--- The dot or count over an IconButton's icon, sized and placed from the button's size, shape and variant.
local function IconButtonIndicator(props: IconButtonIndicatorProps): GuiObject
	local tokens = useTokens()
	local indicator = props.indicator

	--* A Utility button has no backplate, so its indicator hugs the icon instead, even when circular.
	local function hasBackplate(): boolean
		return props.buttonVariant() ~= ButtonVariant.Utility
	end
	local function isOverMedia(): boolean
		local overMedia = indicator().isOverMedia
		return if overMedia ~= nil then overMedia else props.buttonVariant() == ButtonVariant.OverMedia
	end
	local function indicatorType(): IconButtonIndicatorType
		return indicator().type or IconButtonIndicatorType.Activity
	end
	--* A count exists only on Medium and Large buttons; elsewhere a passed value falls back to the Activity dot.
	local function count(): Value<number>?
		local size = props.buttonSize()
		return if indicatorType() == IconButtonIndicatorType.Activity
				and (size == InputSize.Medium or size == InputSize.Large)
			then indicator().value
			else nil
	end
	local function hasCount(): boolean
		return count() ~= nil
	end

	local variantProps = Vide.derive(function()
		return useIconButtonIndicatorVariants(
			tokens(),
			props.buttonSize(),
			hasBackplate(),
			props.isCircular(),
			indicatorType(),
			hasCount(),
			isOverMedia()
		)
	end)
	--* UDim offsets truncate, so round to the nearest pixel instead.
	local function pixelOffset(): number
		return math.round(variantProps().offset)
	end

	--* The state layer only tints the button's own rounded shape, so a mask that reaches past it would sit partly
	--* over the untinted surface; it keeps the surface color instead. The indicator sits on the diagonal, so the
	--* ring has to fit both toward the sides and toward the corner.
	local tintsMask = Vide.derive(function(): boolean
		if hasBackplate() then
			return false
		end
		local currentTokens = tokens()
		local halfSize = props.buttonHalfSize()
		local offset = pixelOffset()
		local ringRadius = getStatusIndicatorSize(currentTokens, variantProps().size, hasCount()) / 2
			+ getStatusIndicatorMaskWidth(currentTokens)
		local cornerRadius = math.min(props.buttonRadius(), halfSize)
		local cornerReach = math.sqrt(2) * (halfSize - cornerRadius) + cornerRadius
		return offset + ringRadius <= halfSize and math.sqrt(2) * offset + ringRadius <= cornerReach
	end)

	local function mask(): ColorStyleValue?
		if isOverMedia() then
			return nil
		end
		local custom = indicator().mask
		local base: ColorStyleValue = if custom ~= nil
			then Value.read(custom)
			else tokens().Color.Surface.Surface_0 :: ColorStyleValue
		if not tintsMask() then
			return base
		end
		return blendColors(base, getStateLayerStyle(tokens(), props.stateLayerMode(), props.controlState()))
	end

	return StatusIndicator({
		value = function(): number?
			local current = count()
			return if current ~= nil then Value.read(current) else nil
		end,
		max = function(): number
			return indicator().max :: number
		end,
		variant = StatusIndicatorVariant.Emphasis,
		size = function(): StatusIndicatorSize
			return variantProps().size
		end,
		mask = mask,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = function()
			local offset = pixelOffset()
			return UDim2.new(0.5, offset, 0.5, offset * variantProps().verticalDirection)
		end,
		ZIndex = 2,
		testId = `{props.testId}--indicator`,
	})
end

return IconButtonIndicator
