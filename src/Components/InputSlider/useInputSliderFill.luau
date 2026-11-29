local Vide = require("../../Packages/Vide")

local Motion = require("../../Utility/Motion")
local Tokens = require("../../Providers/Style/Tokens")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local getDisabledStyle = require("../../Utility/getDisabledStyle")
local usePreferences = require("../../Providers/Preferences/usePreferences")
local useTokens = require("../../Providers/Style/useTokens")

type Tokens = Tokens.Tokens
type ColorStyleValue = Types.ColorStyleValue
type Value<T> = Types.Value<T>

export type InputSliderFill = {
	color: () -> ColorSequence,
	transparency: () -> NumberSequence,
	offset: () -> Vector2,
}

type EffectInputs = {
	value: number,
	range: NumberRange,
	reducedMotion: boolean,
	tokens: Tokens,
}

local function getFraction(value: number, range: NumberRange): number
	local span = range.Max - range.Min
	if span <= 0 then
		return 1
	end
	return (math.clamp(value, range.Min, range.Max) - range.Min) / span
end

--* The gradient switches from filled to unfilled at its midpoint; the offset moves that edge to the fraction.
local function getGradientOffset(fraction: number): Vector2
	if fraction <= 0 then
		return Vector2.new(-1, 0)
	elseif fraction >= 1 then
		return Vector2.new(1, 0)
	end
	return Vector2.new(fraction - 0.5, 0)
end

--- The gradient that paints the filled part of the field. A value change eases when `shouldAnimateRef.current` is
--- set and reduced motion is off, and follows the value directly otherwise. Call it while the component is being
--- created.
local function useInputSliderFill(
	value: Value<number>,
	range: Value<NumberRange>,
	isDisabled: Value<boolean>,
	shouldAnimateRef: { current: boolean }
): InputSliderFill
	local tokens = useTokens()
	local preferences = usePreferences()

	local animatedFraction, setAnimatedFraction = Motion.useAnimatedBinding(Vide.untrack(function(): number
		return getFraction(Value.read(value), Value.read(range))
	end))

	--* React runs this only when an input changes. Strict mode runs it twice, and the second run must not turn the
	--* ease the first one started into a jump.
	local lastInputs: EffectInputs? = nil
	Vide.effect(function()
		local inputs: EffectInputs = {
			value = Value.read(value),
			range = Value.read(range),
			reducedMotion = preferences().reducedMotion,
			tokens = tokens(),
		}
		local previous = lastInputs
		if
			previous
			and previous.value == inputs.value
			and previous.range == inputs.range
			and previous.reducedMotion == inputs.reducedMotion
			and previous.tokens == inputs.tokens
		then
			return
		end
		lastInputs = inputs

		Vide.untrack(function()
			local fraction = getFraction(inputs.value, inputs.range)
			if shouldAnimateRef.current and not inputs.reducedMotion then
				setAnimatedFraction(Motion.ease(fraction, {
					easingStyle = inputs.tokens.Ease.StandardOut,
					duration = inputs.tokens.Time.Time_300,
				}))
			else
				setAnimatedFraction(Motion.instant(fraction))
			end
			shouldAnimateRef.current = false
		end)
	end)

	local sequences = Vide.derive(function()
		local current = tokens()
		local disabled = Value.read(isDisabled) == true
		local filled = getDisabledStyle(current.Color.Shift.Shift_300 :: ColorStyleValue, disabled)
		local unfilled = getDisabledStyle(current.Color.Shift.Shift_200 :: ColorStyleValue, disabled)
		local filledColor, unfilledColor = filled.Color3 :: Color3, unfilled.Color3 :: Color3
		local filledTransparency, unfilledTransparency = filled.Transparency or 0, unfilled.Transparency or 0
		return {
			color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, filledColor),
				ColorSequenceKeypoint.new(0.499, filledColor),
				ColorSequenceKeypoint.new(0.5, unfilledColor),
				ColorSequenceKeypoint.new(1, unfilledColor),
			}),
			transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, filledTransparency),
				NumberSequenceKeypoint.new(0.499, filledTransparency),
				NumberSequenceKeypoint.new(0.5, unfilledTransparency),
				NumberSequenceKeypoint.new(1, unfilledTransparency),
			}),
		}
	end)

	return {
		color = function()
			return sequences().color
		end,
		transparency = function()
			return sequences().transparency
		end,
		offset = function()
			return getGradientOffset(animatedFraction())
		end,
	}
end

return useInputSliderFill
