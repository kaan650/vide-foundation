local composeStyleVariant = require("../../Utility/composeStyleVariant")
type VariantProps = composeStyleVariant.VariantProps

local Tokens = require("../../Providers/Style/Tokens")
type Tokens = Tokens.Tokens

local VariantsContext = require("../../Providers/Style/VariantsContext")

-- 256px expanded width in Size_100 (4px) steps.
local EXPANDED_SIZE_100_STEPS = 64

export type NavigationRailVariantProps = {
	block: { tag: string },
	body: { tag: string },
	column: { tag: string },
	container: { tag: string, width: number },
	content: { tag: string },
	edge: { AnchorPoint: Vector2, Position: UDim2 },
	footerItems: { tag: string },
	header: { tag: string },
	items: { heldWidth: number, tag: string },
	labeledList: { tag: string },
	widths: { collapsed: number, expanded: number },
}

local function variantsFactory(tokens: Tokens)
	local expandedWidth = tokens.Size.Size_100 * EXPANDED_SIZE_100_STEPS
	local collapsedWidth = tokens.Size.Size_1800

	local common: VariantProps = {
		block = {
			tag = "col size-full-0 auto-y",
		},
		body = {
			tag = "fill size-full-0",
		},
		--* Spreads the rows and the scrolled footer apart when they are shorter than the viewport.
		column = {
			tag = "col flex-y-between auto-y",
		},
		container = {
			tag = "clip",
		},
		content = {
			tag = "col size-full-full",
		},
		edge = {
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.fromScale(1, 0),
		},
		footerItems = {
			tag = "col gap-xxsmall size-full-0 auto-y padding-x-medium padding-bottom-small padding-top-xxsmall",
		},
		header = {
			tag = "col size-full-0 auto-y padding-x-medium padding-y-small",
		},
		--* heldWidth is an expanded row's width while the rail animates, so the label does not reflow. It matches the
		--* padding-x-medium inset of the expanded body and footer.
		items = {
			heldWidth = expandedWidth - 2 * tokens.Size.Size_300,
			tag = "col gap-xxsmall size-full-0 auto-y padding-x-medium",
		},
		labeledList = {
			tag = "col gap-small size-full-0 auto-y",
		},
		widths = {
			collapsed = collapsedWidth,
			expanded = expandedWidth,
		},
	}

	local collapsed: { [boolean]: VariantProps } = {
		[false] = {
			container = {
				width = expandedWidth,
			},
		},
		[true] = {
			container = {
				width = collapsedWidth,
			},
		},
	}

	return { common = common, collapsed = collapsed }
end

return function(tokens: Tokens, isCollapsed: boolean): NavigationRailVariantProps
	local props = VariantsContext.useVariants("NavigationRail", variantsFactory, tokens)
	return composeStyleVariant(props.common, props.collapsed[isCollapsed])
end
