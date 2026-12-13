local ColorSliderType = require("../../Enums/ColorSliderType")
local Image = require("../Image")
local InputSize = require("../../Enums/InputSize")
local InternalSlider = require("../InternalSlider")
local Knob = require("../Knob")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local View = require("../View")
local Visibility = require("../../Enums/Visibility")
local create = require("../../Utility/create")
local useTokens = require("../../Providers/Style/useTokens")
local withCommonProps = require("../../Utility/withCommonProps")
local withDefaults = require("../../Utility/withDefaults")

type ColorSliderType = ColorSliderType.ColorSliderType
type ColorStyleValue = Types.ColorStyleValue
type Value<T> = Types.Value<T>

export type ColorSliderProps = {
	-- Which color channel the slider edits. Defaults to `ColorSliderType.Hue`. Fixed for the life of the slider.
	type: ColorSliderType?,
	-- Current value of the slider, from `0` to `1`.
	value: Value<number>,
	-- Called when the value changes.
	onValueChanged: ((newValue: number) -> ())?,
	-- Called when a drag or keyboard/gamepad capture starts.
	onDragStarted: (() -> ())?,
	-- Called when a drag or keyboard/gamepad capture ends.
	onDragEnded: (() -> ())?,
	-- Color shown at full opacity on an alpha slider. Defaults to white.
	baseColor: Value<Color3>?,
	-- Dims the gradient, hides the thumb, and ignores input. Defaults to `false`.
	isDisabled: Value<boolean>?,
} & Types.CommonProps

local RAINBOW_GRADIENT = ColorSequence.new({
	ColorSequenceKeypoint.new(0, Color3.new(1, 0, 0)),
	ColorSequenceKeypoint.new(1 / 6, Color3.new(1, 1, 0)),
	ColorSequenceKeypoint.new(2 / 6, Color3.new(0, 1, 0)),
	ColorSequenceKeypoint.new(3 / 6, Color3.new(0, 1, 1)),
	ColorSequenceKeypoint.new(4 / 6, Color3.new(0, 0, 1)),
	ColorSequenceKeypoint.new(5 / 6, Color3.new(1, 0, 1)),
	ColorSequenceKeypoint.new(1, Color3.new(1, 0, 0)),
})

local ALPHA_GRADIENT_TRANSPARENCY = NumberSequence.new({
	NumberSequenceKeypoint.new(0, 1),
	NumberSequenceKeypoint.new(1, 0),
})

local CHECKERBOARD_IMAGE = "component_assets/checkerboard_12"
local TRACK_TAG = "size-full-400 position-center-center anchor-center-center radius-circle"
local WHITE = Color3.new(1, 1, 1)

local defaultProps = {
	type = ColorSliderType.Hue,
	baseColor = WHITE,
	isDisabled = false,
	testId = "--foundation-color-slider",
}

--- Picks a hue or an alpha value from 0 to 1 along a color gradient track, for color tools outside ColorPicker.
local function ColorSlider(colorSliderProps: ColorSliderProps): GuiObject
	local props = withDefaults(colorSliderProps, defaultProps)
	local tokens = useTokens()
	local testId: string = props.testId
	local isAlpha = props.type == ColorSliderType.Alpha

	local function value(): number
		return Value.read(props.value)
	end
	local function baseColor(): Color3
		return Value.read(props.baseColor)
	end

	local knobStyle: () -> ColorStyleValue = if isAlpha
		then function()
			return {
				Color3 = baseColor(),
				Transparency = 1 - value(),
			}
		end
		else function()
			return {
				Color3 = Color3.fromHSV(value(), 1, 1),
				Transparency = 0,
			}
		end

	local thumbs: { InternalSlider.InternalSliderThumbConfig } = {
		{
			value = function()
				return math.clamp(value(), 0, 1)
			end,
			testId = `{testId}--thumb`,
		},
	}

	local function onValueChanged(_thumbIndex: number, newValue: number)
		if props.onValueChanged then
			props.onValueChanged(newValue)
		end
	end

	local function renderThumb(_thumbIndex: number, _state: InternalSlider.ThumbRenderState): Types.Children?
		local knob = Knob({
			size = InputSize.Medium,
			style = knobStyle,
			stroke = function(): Types.Stroke
				local current = tokens()
				return {
					Color = current.Color.System.Contrast.Color3,
					Thickness = current.Stroke.Thicker,
					Transparency = current.Color.System.Contrast.Transparency,
				}
			end,
			hasShadow = true,
			--* Foundation passes the style as a binding.
			isStyleBinding = true,
			testId = `{testId}--knob`,
		})
		knob.Name = "Children"
		return knob
	end

	local track: GuiObject
	if isAlpha then
		local checkerboard = Image({
			Image = CHECKERBOARD_IMAGE,
			ScaleType = Enum.ScaleType.Tile,
			TileSize = function()
				local size = tokens().Size.Size_400
				return UDim2.fromOffset(size, size)
			end,
			cornerRadius = UDim.new(1, 0),
			tag = "size-full",
			ZIndex = 1,
		})
		checkerboard.Name = "Checkerboard"

		local gradientOverlay = View({
			tag = "size-full",
			backgroundStyle = {
				Color3 = WHITE,
				Transparency = 0,
			},
			cornerRadius = UDim.new(1, 0),
			ZIndex = 2,
			children = create("UIGradient")({
				Name = "Gradient",
				Color = function()
					local color = baseColor()
					return ColorSequence.new({
						ColorSequenceKeypoint.new(0, color),
						ColorSequenceKeypoint.new(1, color),
					})
				end,
				Transparency = ALPHA_GRADIENT_TRANSPARENCY,
			}),
		})
		gradientOverlay.Name = "GradientOverlay"

		track = View({
			tag = TRACK_TAG,
			ClipsDescendants = true,
			testId = `{testId}--track`,
			children = { checkerboard, gradientOverlay },
		})
	else
		track = View({
			tag = TRACK_TAG,
			backgroundStyle = function()
				return tokens().Color.Extended.White.White_100 :: ColorStyleValue
			end,
			testId = `{testId}--track`,
			children = create("UIGradient")({
				Name = "Gradient",
				Color = RAINBOW_GRADIENT,
			}),
		})
	end

	return InternalSlider(withCommonProps(props, {
		thumbs = thumbs,
		onValueChanged = onValueChanged,
		renderThumb = renderThumb,
		size = InputSize.Medium,
		isDisabled = props.isDisabled,
		isContained = true,
		knobVisibility = Visibility.Always,
		onDragStarted = props.onDragStarted,
		onDragEnded = props.onDragEnded,
		children = track,
	}) :: any)
end

return ColorSlider
