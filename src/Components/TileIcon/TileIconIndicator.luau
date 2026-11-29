local StatusIndicator = require("../StatusIndicator")
local StatusIndicatorSize = require("../../Enums/StatusIndicatorSize")
local StatusIndicatorVariant = require("../../Enums/StatusIndicatorVariant")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local View = require("../View")
local getStatusIndicatorSize = require("../StatusIndicator/getStatusIndicatorSize")
local named = require("../../Utility/named")
local useTokens = require("../../Providers/Style/useTokens")

type ColorStyleValue = Types.ColorStyleValue
type StatusIndicatorSize = StatusIndicatorSize.StatusIndicatorSize
type StatusIndicatorVariant = StatusIndicatorVariant.StatusIndicatorVariant
type Value<T> = Types.Value<T>

export type TileIconIndicator = {
	-- Number shown in the indicator, which makes it numeric. Omit it for a regular status indicator.
	value: Value<number>?,
	-- Highest count shown before the indicator reads `max+`. Defaults to unlimited.
	max: number?,
	-- Color treatment of the indicator. Defaults to `Emphasis`; a numeric one only takes the numeric variants.
	variant: StatusIndicatorVariant?,
	-- Ring drawn around the indicator to separate it from the circle. Defaults to `Surface_0`.
	mask: Types.ColorStyle?,
}

export type TileIconIndicatorProps = {
	indicator: () -> TileIconIndicator,
	isCompact: () -> boolean,
	testId: string,
}

--* Angle above horizontal at which the indicator's center sits on the circle's edge, matching the handoff.
local INDICATOR_ANGLE = math.rad(39)
local INDICATOR_CENTER = Vector2.new(0.5 + 0.5 * math.cos(INDICATOR_ANGLE), 0.5 - 0.5 * math.sin(INDICATOR_ANGLE))

--- The status indicator at the top right of a TileIcon's circle, numeric when the indicator has a `value`.
local function TileIconIndicator(props: TileIconIndicatorProps): GuiObject
	local tokens = useTokens()
	local indicator = props.indicator

	local function isNumeric(): boolean
		return indicator().value ~= nil
	end
	local function size(): StatusIndicatorSize
		return if not isNumeric()
			then StatusIndicatorSize.Small
			elseif props.isCompact() then StatusIndicatorSize.Medium
			else StatusIndicatorSize.Large
	end
	local function diameter(): number
		return getStatusIndicatorSize(tokens(), size(), isNumeric())
	end

	--* Anchored at its right edge so a wider count grows inward, toward the circle's center.
	return View({
		tag = "auto-x",
		Size = function()
			return UDim2.fromOffset(0, diameter())
		end,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = function()
			return UDim2.new(INDICATOR_CENTER.X, diameter() / 2, INDICATOR_CENTER.Y, 0)
		end,
		ZIndex = 3,
		children = named(
			"Indicator",
			StatusIndicator({
				value = function(): number?
					return Value.read(indicator().value)
				end,
				max = function(): number
					return indicator().max :: number
				end,
				variant = function(): StatusIndicatorVariant
					return indicator().variant or StatusIndicatorVariant.Emphasis
				end,
				size = size,
				mask = function(): ColorStyleValue
					local mask = indicator().mask
					return if mask ~= nil then Value.read(mask) else tokens().Color.Surface.Surface_0 :: ColorStyleValue
				end,
				testId = `{props.testId}--status-indicator`,
			})
		),
	})
end

return TileIconIndicator
