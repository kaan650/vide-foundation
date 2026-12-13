local Vide = require("../../Packages/Vide")

local SliderType = require("../../Enums/SliderType")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local useSliderThumbs = require("./useSliderThumbs")

type InternalSliderThumbConfig = useSliderThumbs.InternalSliderThumbConfig
type SliderType = SliderType.SliderType
type Value<T> = Types.Value<T>

export type SliderValueProps = {
	-- `SliderType.Range` makes `value` a NumberRange with a thumb for each end. Fixed for the life of the slider.
	type: SliderType?,
	value: Value<number> | Value<NumberRange>,
	onValueChanged: ((newValue: any) -> ())?,
}

export type SliderValue = {
	thumbs: { InternalSliderThumbConfig },
	onValueChanged: (thumbIndex: number, newValue: number) -> (),
	-- A single slider's value before it is clamped to the range, for drawing its fill. Always 0 for a range slider.
	singleValue: () -> number,
}

--- Maps a slider's value onto InternalSlider's thumbs: one thumb for a single value, or one for each end of a range.
local function useSliderValue(valueProps: SliderValueProps, range: () -> NumberRange, testId: string): SliderValue
	local isRange = valueProps.type == SliderType.Range

	local function rangeValue(): NumberRange
		return Value.read(valueProps.value) :: NumberRange
	end
	local function singleValue(): number
		return if isRange then 0 else Value.read(valueProps.value) :: number
	end

	local thumbs: { InternalSliderThumbConfig } = if isRange
		then {
			{
				value = function()
					return rangeValue().Min
				end,
				testId = `{testId}--min`,
			},
			{
				value = function()
					return rangeValue().Max
				end,
				testId = `{testId}--max`,
			},
		}
		else {
			{
				value = function()
					local current = range()
					return math.clamp(singleValue(), current.Min, current.Max)
				end,
				testId = `{testId}--thumb`,
			},
		}

	local function onValueChanged(thumbIndex: number, newValue: number)
		local callback = valueProps.onValueChanged
		if not callback then
			return
		end
		if isRange then
			local current = Vide.untrack(rangeValue)
			callback(
				if thumbIndex == 1
					then NumberRange.new(newValue, current.Max)
					else NumberRange.new(current.Min, newValue)
			)
		else
			callback(newValue)
		end
	end

	return {
		thumbs = thumbs,
		onValueChanged = onValueChanged,
		singleValue = singleValue,
	}
end

return useSliderValue
