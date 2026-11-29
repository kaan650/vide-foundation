local Vide = require("../../Packages/Vide")

local BaseTile = require("../Tile/BaseTile")
local BaseTileMediaClipping = require("../../Enums/BaseTileMediaClipping")
local BuilderIcons = require("../../Packages/BuilderIcons")
local ControlState = require("../../Enums/ControlState")
local Metadata = require("../Metadata")
local MetadataSize = require("../../Enums/MetadataSize")
local Text = require("../Text")
local TileAspectRatio = require("../../Enums/TileAspectRatio")
local TileIconIndicator = require("./TileIconIndicator")
local TileIconMedia = require("./TileIconMedia")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local View = require("../View")
local named = require("../../Utility/named")
local useTokens = require("../../Providers/Style/useTokens")
local withCommonProps = require("../../Utility/withCommonProps")
local withDefaults = require("../../Utility/withDefaults")

type ColorStyleValue = Types.ColorStyleValue
type ControlState = ControlState.ControlState
type IconVariant = BuilderIcons.IconVariant
type MetadataItem = Metadata.MetadataItem
type Value<T> = Types.Value<T>

export type TileIconIndicator = TileIconIndicator.TileIconIndicator

export type TileIconProps = {
	-- Builder icon name or icon config drawn in the center of the circle. Sized at 40% of the circle, between 24 and 40.
	icon: Value<Types.IconConfig>,
	-- The tile's label, centered on one line and truncated when too long.
	label: Value<string>,
	-- Secondary line under the label, drawn with [[Metadata]]. Centered and truncated when too long.
	metadata: Value<(MetadataItem | { MetadataItem })?>?,
	-- A status indicator at the circle's top right, numeric when it has a `value`. Omit for none.
	indicator: Value<TileIconIndicator?>?,
	-- Called when the tile is activated. Without it, the tile is not interactive.
	onActivated: (() -> ())?,
	-- Width of the tile, up to the Pictogram size. Fills the parent by default; the height hugs the content.
	Size: Value<UDim2>?,
} & Types.CommonProps

local defaultProps = {
	Size = UDim2.fromScale(1, 0),
	testId = "--foundation-tile-icon",
}

local function MetadataView(text: Value<MetadataItem | { MetadataItem }>, testId: string): GuiObject
	return View({
		tag = "col align-x-center size-full-0 auto-y",
		children = named(
			"Metadata",
			Metadata({
				text = text,
				size = MetadataSize.Small,
				testId = `{testId}--metadata`,
			})
		),
	})
end

--- One action as a tile: an icon in a circle, a label, optional metadata and a status indicator.
local function TileIcon(tileIconProps: TileIconProps): GuiObject
	local props = withDefaults(tileIconProps, defaultProps)
	local tokens = useTokens()
	local testId = props.testId
	local controlState = Vide.source(ControlState.Default :: ControlState)

	local function icon(): Types.IconConfig
		return Value.read(props.icon)
	end

	local metadata = props.metadata
	local metadataView: Types.Children? = if type(metadata) == "function"
		then Vide.show(metadata, function(current: () -> MetadataItem | { MetadataItem })
			return MetadataView(current, testId)
		end)
		elseif metadata ~= nil then MetadataView(metadata, testId)
		else nil

	return BaseTile(withCommonProps(props, {
		mediaAspectRatio = TileAspectRatio.Ratio1x1,
		mediaBackgroundStyle = function(): ColorStyleValue
			return tokens().Color.None :: ColorStyleValue
		end,
		mediaClippingStyle = BaseTileMediaClipping.None,
		mediaContent = TileIconMedia({
			icon = function(): string
				local current = icon()
				return if type(current) == "table" then current.name else current
			end,
			iconVariant = function(): IconVariant?
				local current = icon()
				return if type(current) == "table" then current.variant else nil
			end,
			indicator = props.indicator,
			controlState = if props.onActivated then controlState else nil,
			testId = testId,
		}),
		title = Text({
			Text = props.label,
			tag = "size-full-0 auto-y text-title-small text-align-x-center text-truncate-split content-emphasis",
			testId = `{testId}--label`,
		}),
		metadata = metadataView,
		onActivated = props.onActivated,
		onStateChanged = if props.onActivated
			then function(state: ControlState)
				controlState(state)
			end
			else nil,
		Size = props.Size,
		maxSize = function(): Vector2
			return Vector2.new(tokens().Size.Size_2400, math.huge)
		end,
	}) :: any)
end

return TileIcon
