local Constants = require("../../Constants")
local StateLayerAffordance = require("../../Enums/StateLayerAffordance")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local View = require("../View")
local useTokens = require("../../Providers/Style/useTokens")
local withCommonProps = require("../../Utility/withCommonProps")
local withDefaults = require("../../Utility/withDefaults")

type ColorStyleValue = Types.ColorStyleValue
type Value<T> = Types.Value<T>

export type BackdropProps = {
	-- How far the scrim has faded. `0` shows `Color.Common.Backdrop`. `1` is fully transparent. Defaults to `0`.
	transparency: Value<number>?,
	-- Called when the user activates the scrim. When omitted, the scrim sinks the click and stays up.
	onActivated: (() -> ())?,
	-- **Engine**: Size of the scrim. Defaults to `UDim2.fromScale(2, 2)`. `Position` and `AnchorPoint` each default to center when omitted, so a viewport-width scrim such as BottomSheet passes `UDim2.fromScale(1, 2)` with both.
	Size: Value<UDim2>?,
} & Types.CommonProps

local defaultProps = {
	transparency = 0,
	Size = UDim2.fromScale(2, 2),
	testId = "--foundation-backdrop",
}

--- The dimming scrim behind modal surfaces. It sinks clicks so they do not reach the UI under it.
local function Backdrop(backdropProps: BackdropProps): GuiObject
	local props = withDefaults(backdropProps, defaultProps)
	local tokens = useTokens()
	local onActivated = props.onActivated

	return View(withCommonProps(props, {
		Size = props.Size,
		backgroundStyle = function(): ColorStyleValue
			local backdrop = tokens().Color.Common.Backdrop
			return {
				Color3 = backdrop.Color3,
				Transparency = math.lerp(backdrop.Transparency, 1, Value.read(props.transparency) :: number),
			}
		end,
		onActivated = function()
			if onActivated then
				onActivated()
			end
		end,
		selection = Constants.MODAL.DISABLE_SELECTION,
		stateLayer = {
			affordance = StateLayerAffordance.None,
		},
		tag = function()
			return {
				["position-center-center"] = Value.read(props.Position) == nil,
				["anchor-center-center"] = Value.read(props.AnchorPoint) == nil,
			}
		end,
	}) :: any)
end

return Backdrop
