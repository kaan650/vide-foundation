local ControlState = require("../../../Enums/ControlState")
local Tokens = require("../../../Providers/Style/Tokens")
local Types = require("../../Types")
local blendColors = require("../../../Utility/blendColors")
local getStateLayerStyle = require("../../Interactable/getStateLayerStyle")

type ControlState = ControlState.ControlState
type ColorStyleValue = Types.ColorStyleValue
type Tokens = Tokens.Tokens

--* Shift_200 is translucent. A solid plate gives the ring one layer to blend with, matching the selected fill.
local function getSolidColor(style: ColorStyleValue): ColorStyleValue
	return {
		Color3 = style.Color3,
		Transparency = 0,
	}
end

-- Hover and press are the state layer the row paints over the rail. Idle has no overlay.
local function getStateOverlay(tokens: Tokens, controlState: ControlState): { Color3: Color3, Transparency: number }?
	if
		controlState ~= ControlState.Hover
		and controlState ~= ControlState.Pressed
		and controlState ~= ControlState.SelectedPressed
	then
		return nil
	end
	local style = getStateLayerStyle(tokens, nil, controlState)
	if style.Color3 == nil then
		return nil
	end
	return { Color3 = style.Color3, Transparency = style.Transparency or 0 }
end

--- The mask ring around a row's indicator and the plate under it. Icon-only counts stay on the rail color; dots and
--- labeled counts follow hover and press. A selected labeled count follows the row fill, on a solid rail plate.
local function getIndicatorRing(
	tokens: Tokens,
	navbarMask: ColorStyleValue,
	count: number?,
	collapsedLabels: boolean,
	isActive: boolean,
	controlState: ControlState
): (ColorStyleValue, ColorStyleValue?)
	if count ~= nil and not collapsedLabels then
		return navbarMask, nil
	end
	local isFollowingSelection = count ~= nil and isActive
	local base: ColorStyleValue = if isFollowingSelection then tokens.Color.Shift.Shift_200 :: any else navbarMask
	local overlay = getStateOverlay(tokens, controlState)
	local indicatorMask = if overlay ~= nil then blendColors(base, overlay) else base
	local indicatorPlate = if isFollowingSelection then getSolidColor(navbarMask) else nil
	return indicatorMask, indicatorPlate
end

return getIndicatorRing
