local Types = require("../Types")
type ColorStyleValue = Types.ColorStyleValue

local composeStyleVariant = require("../../Utility/composeStyleVariant")
type VariantProps = composeStyleVariant.VariantProps

local getDisabledStyle = require("../../Utility/getDisabledStyle")

local Tokens = require("../../Providers/Style/Tokens")
type Tokens = Tokens.Tokens

local VariantsContext = require("../../Providers/Style/VariantsContext")

--! Foundation: a transparency of 0 lets the style rules override this background.
local FIELD_BACKGROUND_TRANSPARENCY = 0.001

export type InputSliderVariantProps = {
	container: { tag: string },
	field: {
		tag: string,
		backgroundStyle: ColorStyleValue,
		cursor: Types.CursorConfig,
	},
	textBox: {
		tag: string,
		TextColor3: Color3?,
		TextTransparency: number?,
	},
	suffix: {
		tag: string,
		textStyle: ColorStyleValue?,
	},
	fill: {
		filledStyle: ColorStyleValue,
		unfilledStyle: ColorStyleValue,
	},
}

local function variantsFactory(tokens: Tokens)
	local common: VariantProps = {
		container = { tag = "col gap-small auto-y" },
		field = {
			tag = "size-full-600 radius-small",
			backgroundStyle = {
				Color3 = tokens.Color.Extended.White.White_100.Color3,
				Transparency = FIELD_BACKGROUND_TRANSPARENCY,
			},
			cursor = {
				radius = UDim.new(0, tokens.Radius.Small),
				offset = tokens.Stroke.Thick,
				borderWidth = tokens.Stroke.Thick,
			},
		},
		textBox = { tag = "text-body-small text-align-x-left text-align-y-center gui-object-defaults" },
		suffix = { tag = "auto-xy text-body-small" },
		fill = {
			filledStyle = tokens.Color.Shift.Shift_300,
			unfilledStyle = tokens.Color.Shift.Shift_200,
		},
	}

	local stroke: { [boolean]: VariantProps } = {
		[true] = { field = { tag = "stroke-standard stroke-position-inner stroke-system-emphasis" } },
		[false] = {},
	}

	local content: { [boolean]: VariantProps } = {
		[true] = {
			textBox = { tag = "content-emphasis" },
			suffix = { tag = "content-default" },
		},
		[false] = {
			textBox = { tag = "content-default" },
			suffix = { tag = "content-muted" },
		},
	}

	local disabledValueStyle = getDisabledStyle(tokens.Color.Content.Default :: ColorStyleValue, true)
	local disabled: VariantProps = {
		textBox = {
			TextColor3 = disabledValueStyle.Color3,
			TextTransparency = disabledValueStyle.Transparency,
		},
		suffix = { textStyle = getDisabledStyle(tokens.Color.Content.Muted :: ColorStyleValue, true) },
		fill = {
			filledStyle = getDisabledStyle(tokens.Color.Shift.Shift_300 :: ColorStyleValue, true),
			unfilledStyle = getDisabledStyle(tokens.Color.Shift.Shift_200 :: ColorStyleValue, true),
		},
	}

	return { common = common, stroke = stroke, content = content, disabled = disabled }
end

return function(tokens: Tokens, isActive: boolean, isDisabled: boolean): InputSliderVariantProps
	local props = VariantsContext.useVariants("InputSlider", variantsFactory, tokens)
	local content = if isDisabled then props.disabled else props.content[isActive]
	return composeStyleVariant(props.common, props.stroke[isActive], content)
end
