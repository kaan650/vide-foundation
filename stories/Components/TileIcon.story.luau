local foundation = require("../foundation")
local VF = foundation.VF
local UILabs = foundation.UILabs
local VideFoundation = require("@game/ReplicatedStorage/Packages/VideFoundation")

type TileIconIndicator = VideFoundation.TileIconIndicator

local IconName = VF.Enums.IconName

local USER_ID = 24813339
local TILE_WIDTH = 80
local SIZES = { 40, 48, 64, 80, 96 }

local INDICATOR_NONE = "None"
local INDICATOR_REGULAR = "Regular"
local INDICATOR_NUMERIC = "Numeric"

local function Labeled(props: { label: string, LayoutOrder: number, width: number, children: any })
	return VF.View({
		tag = "col gap-small auto-y",
		Size = UDim2.fromOffset(props.width, 0),
		LayoutOrder = props.LayoutOrder,
		children = {
			VF.View({
				tag = "size-full-0 auto-y",
				LayoutOrder = 1,
				children = props.children,
			}),
			VF.Text({
				Text = props.label,
				tag = "size-full-0 auto-y text-caption-small text-align-x-center content-muted",
				LayoutOrder = 2,
			}),
		},
	})
end

local function Row(children: { any })
	return VF.View({
		tag = "row gap-large auto-xy align-y-top",
		children = children,
	})
end

local function PlaygroundStory(controls: { [string]: any })
	local function indicator(): TileIconIndicator?
		local kind = controls.indicator()
		if kind == INDICATOR_REGULAR then
			return {}
		elseif kind == INDICATOR_NUMERIC then
			return { value = controls.value(), max = controls.max() }
		end
		return nil
	end

	--* Whether the tile has onActivated decides its root class, so toggling it builds the tile again.
	return foundation.rebuildOn(controls.interactive, function(interactive: boolean)
		return VF.TileIcon({
			icon = function()
				return { name = controls.icon(), variant = controls.iconVariant() }
			end,
			label = controls.label,
			metadata = function(): string?
				local text: string = controls.metadata()
				return if text == "" then nil else text
			end,
			indicator = indicator,
			onActivated = if interactive then foundation.action("TileIcon activated") else nil,
			Size = function()
				return UDim2.fromOffset(controls.width(), 0)
			end,
		})
	end)
end

local function IndicatorsStory()
	local examples: { { label: string, indicator: TileIconIndicator? } } = {
		{ label = "None", indicator = nil },
		{ label = "Regular", indicator = {} },
		{ label = "Numeric", indicator = { value = 3 } },
		{ label = "Capped", indicator = { value = 120, max = 99 } },
	}
	local tiles = {}
	for index, example in examples do
		tiles[index] = Labeled({
			label = example.label,
			LayoutOrder = index,
			width = TILE_WIDTH,
			children = VF.TileIcon({
				icon = IconName.Diamond,
				label = "Label",
				indicator = example.indicator,
				onActivated = foundation.action(example.label),
			}),
		})
	end
	return Row(tiles)
end

local function SizesStory()
	local tiles = {}
	for index, width in SIZES do
		tiles[index] = Labeled({
			label = `{width}px`,
			LayoutOrder = index,
			width = width,
			children = VF.TileIcon({
				icon = IconName.Diamond,
				label = "Label",
				indicator = { value = 3, max = 99 },
				onActivated = foundation.action(`{width}px`),
			}),
		})
	end
	return Row(tiles)
end

local function MetadataStory()
	return Row({
		Labeled({
			label = "Text",
			LayoutOrder = 1,
			width = TILE_WIDTH,
			children = VF.TileIcon({
				icon = IconName.Diamond,
				label = "Label",
				metadata = "Metadata",
			}),
		}),
		Labeled({
			label = "Icon",
			LayoutOrder = 2,
			width = TILE_WIDTH,
			children = VF.TileIcon({
				icon = IconName.Diamond,
				label = "Label",
				metadata = { text = "12", leading = IconName.Person },
			}),
		}),
		Labeled({
			label = "Truncated",
			LayoutOrder = 3,
			width = TILE_WIDTH,
			children = VF.TileIcon({
				icon = IconName.Diamond,
				label = "A label that is too long",
				metadata = "Metadata that is too long",
			}),
		}),
	})
end

--* TileIcon's height hugs its content like TilePlayer's, so both line up at the same width.
local function BesidePlayersStory()
	local tiles = {
		Labeled({
			label = "TileIcon",
			LayoutOrder = 1,
			width = TILE_WIDTH,
			children = VF.TileIcon({
				icon = IconName.PersonPlus,
				label = "Add Friends",
				indicator = { value = 3 },
				onActivated = foundation.action("Add Friends"),
			}),
		}),
		Labeled({
			label = "TileIcon",
			LayoutOrder = 2,
			width = TILE_WIDTH,
			children = VF.TileIcon({
				icon = IconName.SquaresGridQr,
				label = "Share QR code",
				onActivated = foundation.action("Share QR code"),
			}),
		}),
		Labeled({
			label = "TilePlayer",
			LayoutOrder = 3,
			width = TILE_WIDTH,
			children = VF.TilePlayer({
				userId = USER_ID,
				userPresence = VF.Enums.UserPresence.Active,
				title = "DisplayName",
				metadata = "@username",
				onActivated = foundation.action("TilePlayer"),
			}),
		}),
	}
	return Row(tiles)
end

return foundation.sections({
	summary = "TileIcon shows one action as a tile: an icon in a circle, a label below it, and an optional status indicator.",
	controls = {
		icon = UILabs.Choose({ IconName.Diamond, IconName.PersonPlus, IconName.SquaresGridQr, IconName.Heart }),
		iconVariant = UILabs.Choose({ "Regular", "Filled" }),
		label = "Label",
		metadata = "",
		indicator = UILabs.Choose({ INDICATOR_NUMERIC, INDICATOR_REGULAR, INDICATOR_NONE }),
		value = 3,
		max = 99,
		width = 96,
		interactive = true,
	},
	sections = {
		{ name = "Playground", story = PlaygroundStory },
		{ name = "Indicators", story = IndicatorsStory },
		{
			name = "Sizes",
			summary = "A numeric indicator switches to a smaller size once the circle is 48 wide or less",
			story = SizesStory,
		},
		{ name = "Metadata", story = MetadataStory },
		{ name = "Beside TilePlayer", story = BesidePlayersStory },
	},
})
