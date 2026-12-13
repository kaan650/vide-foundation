local ColorNamespace = require("../../Enums/ColorNamespace")
local InputSize = require("../../Enums/InputSize")
local Knob = require("../Knob")
local PresentationContext = require("../../Providers/Style/PresentationContext")
local Types = require("../Types")
local blendTransparencies = require("../../Utility/blendTransparencies")
local useSliderVariants = require("./useSliderVariants")

type InputSize = InputSize.InputSize
type ColorStyleValue = Types.ColorStyleValue
type Stroke = Types.Stroke
type Value<T> = Types.Value<T>
type SliderKnobVariant = useSliderVariants.SliderKnobVariant

export type SliderKnobProps = {
	size: Value<InputSize>,
	variant: () -> SliderKnobVariant,
	isVisible: () -> boolean,
	isDragging: () -> boolean,
	testId: string,
}

local IS_INVERSE: PresentationContext.PresentationContextValue = {
	isIconSize = false,
	colorNamespace = ColorNamespace.Inverse,
}

--- The default knob drawn on each slider thumb.
local function SliderKnob(props: SliderKnobProps): GuiObject
	local knob = PresentationContext.context(IS_INVERSE, function()
		return Knob({
			size = props.size,
			style = function(): ColorStyleValue
				local variant = props.variant()
				if not props.isVisible() then
					return { Color3 = variant.style.Color3, Transparency = 1 }
				elseif props.isDragging() then
					return variant.dragStyle
				end
				return variant.style
			end,
			stroke = function(): Stroke?
				local stroke = props.variant().stroke
				if stroke == nil then
					return nil
				end
				local transparency = stroke.Transparency
				return {
					Color = stroke.Color,
					Thickness = stroke.Thickness,
					Transparency = blendTransparencies(
						if typeof(transparency) == "number" then transparency else nil,
						if props.isVisible() then 0 else 1
					),
				}
			end,
			hasShadow = function()
				return props.variant().hasShadow ~= false
			end,
			testId = props.testId,
		})
	end)
	knob.Name = "Knob"
	return knob
end

return SliderKnob
