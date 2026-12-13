local StatusIndicator = require("../../StatusIndicator")
local StatusIndicatorSize = require("../../../Enums/StatusIndicatorSize")
local StatusIndicatorVariant = require("../../../Enums/StatusIndicatorVariant")
local Types = require("../../Types")
local View = require("../../View")
local useTokens = require("../../../Providers/Style/useTokens")

type ColorStyleValue = Types.ColorStyleValue
type StatusIndicatorSize = StatusIndicatorSize.StatusIndicatorSize

export type NavigationRailItemIndicator = {
	-- Count drawn on the icon. Omit for a dot.
	value: number?,
}

local MAX_NOTIFICATION_COUNT = 99

type MorphingRowIndicatorProps = {
	-- The indicator to draw. The caller removes this component before it reads nil.
	indicator: () -> NavigationRailItemIndicator,
	mask: (() -> ColorStyleValue)?,
	size: () -> StatusIndicatorSize?,
	testId: string,
	transparency: () -> number,
}

--- A row's dot or count, faded as a whole.
--! Stays a CanvasGroup for its whole life: swapping the host blanks the badge. Padding keeps the mask stroke inside
--! the canvas.
local function MorphingRowIndicator(props: MorphingRowIndicatorProps): GuiObject
	local tokens = useTokens()

	local function value(): number?
		return props.indicator().value
	end

	local badge = StatusIndicator({
		value = value,
		max = MAX_NOTIFICATION_COUNT,
		variant = StatusIndicatorVariant.Emphasis,
		size = function(): StatusIndicatorSize?
			--* A dot is always drawn at the default size.
			return if value() ~= nil then props.size() else nil
		end :: any,
		mask = props.mask,
		testId = props.testId,
	})
	badge.Name = "Badge"

	return View({
		GroupTransparency = props.transparency,
		padding = if props.mask ~= nil
			then function()
				return UDim.new(0, tokens().Stroke.Thicker)
			end
			else nil,
		tag = "auto-xy",
		children = badge,
	})
end

return MorphingRowIndicator
