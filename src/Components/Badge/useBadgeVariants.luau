local BadgeVariant = require("../../Enums/BadgeVariant")
type BadgeVariant = BadgeVariant.BadgeVariant
local BadgeShape = require("../../Enums/BadgeShape")
type BadgeShape = BadgeShape.BadgeShape
local BadgeSize = require("../../Enums/BadgeSize")
type BadgeSize = BadgeSize.BadgeSize
local IconPosition = require("../../Enums/IconPosition")
type IconPosition = IconPosition.IconPosition
local IconSize = require("../../Enums/IconSize")
type IconSize = IconSize.IconSize

local Types = require("../Types")
type ColorStyleValue = Types.ColorStyleValue
type ColorToken = { Color3: Color3, Transparency: number }

local composeStyleVariant = require("../../Utility/composeStyleVariant")
type VariantProps = composeStyleVariant.VariantProps

local Tokens = require("../../Providers/Style/Tokens")
type Tokens = Tokens.Tokens

local VariantsContext = require("../../Providers/Style/VariantsContext")

export type BadgeVariantProps = {
	container: { tag: string, backgroundStyle: ColorStyleValue, stroke: Types.Stroke? },
	text: { tag: string },
	content: { style: ColorStyleValue },
	icon: { style: ColorStyleValue, size: IconSize },
}

type Placement = IconPosition | "None"

local function variantsFactory(tokens: Tokens)
	local common: VariantProps = {
		container = { tag = "row align-x-center align-y-center auto-xy" },
		text = { tag = "auto-xy text-align-x-left text-truncate-split" },
	}

	local function variant(background: ColorToken, content: ColorToken, icon: ColorToken): VariantProps
		return {
			container = { backgroundStyle = background },
			content = { style = content },
			icon = { style = icon },
		}
	end

	--* Foundation tints the system colors itself: the spec's tokens are not in Luau yet.
	local function tint(system: ColorToken): ColorToken
		return { Color3 = system.Color3, Transparency = 0.8 }
	end

	local function overMedia(): VariantProps
		local props = variant(
			tokens.LightMode.Surface.Surface_100,
			tokens.LightMode.Content.Emphasis,
			tokens.LightMode.Content.Emphasis
		)
		props.container.stroke = {
			Color = tokens.LightMode.Stroke.Default.Color3,
			Transparency = tokens.LightMode.Stroke.Default.Transparency,
		}
		return props
	end

	local system = tokens.Color.System
	local variants: { [BadgeVariant]: VariantProps } = {
		[BadgeVariant.Alert] = variant(tint(system.Alert), tokens.Color.Content.Emphasis, system.Alert),
		[BadgeVariant.Success] = variant(tint(system.Success), tokens.Color.Content.Emphasis, system.Success),
		[BadgeVariant.Warning] = variant(tint(system.Warning), tokens.Color.Content.Emphasis, system.Warning),
		[BadgeVariant.Contrast] = variant(
			system.Contrast,
			tokens.Inverse.Content.Emphasis,
			tokens.Inverse.Content.Emphasis
		),
		[BadgeVariant.Standard] = variant(
			tokens.Color.ActionStandard.Background,
			tokens.Color.ActionStandard.Foreground,
			tokens.Color.ActionStandard.Foreground
		),
		[BadgeVariant.OverMedia] = overMedia(),
		[BadgeVariant.OverMediaWhite] = overMedia(),
		[BadgeVariant.Emphasis] = variant(
			system.Emphasis,
			tokens.DarkMode.Content.Emphasis,
			tokens.DarkMode.Content.Emphasis
		),
	}

	local small: VariantProps = {
		container = { tag = "gap-xsmall size-0-600 padding-x-small" },
		text = { tag = "text-caption-medium" },
		icon = { size = IconSize.XSmall },
	}
	local sizes: { [BadgeSize]: VariantProps } = {
		[BadgeSize.XSmall] = {
			container = { tag = "gap-xxsmall size-0-400 padding-x-xsmall" },
			text = { tag = "text-caption-small" },
			icon = { size = IconSize.XSmall },
		},
		[BadgeSize.Small] = small,
		-- DEPRECATED Medium looks like Small.
		[BadgeSize.Medium] = small,
	}

	local shapes: { [BadgeShape]: VariantProps } = {
		[BadgeShape.Pill] = { container = { tag = "radius-circle" } },
		[BadgeShape.Box] = { container = { tag = "radius-small" } },
	}

	local iconPlacement: { [Placement]: VariantProps } = {
		[IconPosition.Left :: Placement] = { text = { tag = "padding-right-xsmall" } },
		[IconPosition.Right] = { text = { tag = "padding-left-xsmall" } },
		None = { text = { tag = "padding-x-xsmall" } },
	}

	return {
		common = common,
		variants = variants,
		shapes = shapes,
		sizes = sizes,
		iconPlacement = iconPlacement,
	}
end

return function(
	tokens: Tokens,
	variant: BadgeVariant,
	shape: BadgeShape,
	size: BadgeSize,
	iconPlacement: IconPosition?
): BadgeVariantProps
	local props = VariantsContext.useVariants("Badge", variantsFactory, tokens)
	local placement: Placement = iconPlacement or "None"
	return composeStyleVariant(
		props.common,
		props.variants[variant],
		props.shapes[shape],
		props.sizes[size],
		props.iconPlacement[placement]
	) :: any
end
