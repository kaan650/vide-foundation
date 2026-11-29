local Vide = require("../../Packages/Vide")

local BaseTile = require("../Tile/BaseTile")
local ControlState = require("../../Enums/ControlState")
local Metadata = require("../Metadata")
local MetadataSize = require("../../Enums/MetadataSize")
local Text = require("../Text")
local TileAspectRatio = require("../../Enums/TileAspectRatio")
local TilePlayerAvatar = require("./TilePlayerAvatar")
local Types = require("../Types")
local UserPresence = require("../../Enums/UserPresence")
local View = require("../View")
local named = require("../../Utility/named")
local useTokens = require("../../Providers/Style/useTokens")
local withCommonProps = require("../../Utility/withCommonProps")
local withDefaults = require("../../Utility/withDefaults")

type ColorStyleValue = Types.ColorStyleValue
type ControlState = ControlState.ControlState
type MetadataItem = Metadata.MetadataItem
type UserPresence = UserPresence.UserPresence
type Value<T> = Types.Value<T>

export type TilePlayerProps = {
	-- Roblox user id of the player to show.
	userId: Value<number>,
	-- Presence shown on the avatar. Active and Away draw a status indicator that scales with the avatar; InExperience draws the avatar's ring. Defaults to `UserPresence.None`.
	userPresence: Value<UserPresence?>?,
	-- When true, composites the player's equipped profile frame into the headshot.
	includeProfileFrame: Value<boolean?>?,
	-- Fill behind the headshot when the image has transparency. Defaults to `Shift_200`.
	backgroundStyle: Types.ColorStyle?,
	-- The player's display name, centered on one line and truncated when too long.
	title: Value<string>,
	-- Secondary line under the title, such as `@username`, drawn with [[Metadata]]. Centered and truncated when too long.
	metadata: Value<(MetadataItem | { MetadataItem })?>?,
	-- Called when the tile is activated. Without it, the tile is not interactive.
	onActivated: (() -> ())?,
	-- Width of the tile, up to the Pictogram size. Fills the parent by default; the height hugs the content.
	Size: Value<UDim2>?,
} & Types.CommonProps

local defaultProps = {
	Size = UDim2.fromScale(1, 0),
	testId = "--foundation-tile-player",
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

--- One player as a tile: a circular avatar with presence, the display name and an optional metadata line.
local function TilePlayer(tilePlayerProps: TilePlayerProps): GuiObject
	local props = withDefaults(tilePlayerProps, defaultProps)
	local tokens = useTokens()
	local testId = props.testId
	local controlState = Vide.source(ControlState.Default :: ControlState)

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
		mediaContent = TilePlayerAvatar({
			userId = props.userId,
			userPresence = props.userPresence,
			includeProfileFrame = props.includeProfileFrame,
			backgroundStyle = props.backgroundStyle,
			controlState = if props.onActivated then controlState else nil,
			testId = testId,
		}),
		title = Text({
			Text = props.title,
			tag = "size-full-0 auto-y text-title-small text-align-x-center text-truncate-split content-emphasis",
			testId = `{testId}--title`,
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

return TilePlayer
