local Vide = require("../../Packages/Vide")

local BaseTileContent = require("./BaseTileContent")
local BaseTileMedia = require("./BaseTileMedia")
local BaseTileMediaClipping = require("../../Enums/BaseTileMediaClipping")
local TileAspectRatio = require("../../Enums/TileAspectRatio")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local create = require("../../Utility/create")
local getTestIdTag = require("../../Utility/getTestIdTag")
local named = require("../../Utility/named")
local tags = require("../../Utility/tags")
local useCursor = require("../../Providers/Cursor/useCursor")
local useGuiControlState = require("../../Utility/Control/useGuiControlState")
local useTokens = require("../../Providers/Style/useTokens")
local withDefaults = require("../../Utility/withDefaults")

type BaseTileMediaClipping = BaseTileMediaClipping.BaseTileMediaClipping
type ColorStyleValue = Types.ColorStyleValue
type StateChangedCallback = Types.StateChangedCallback
type TileAspectRatio = TileAspectRatio.TileAspectRatio
type Value<T> = Types.Value<T>

local DEFAULT_TILE_WIDTH_UNSCALED = 250

local function isHeightBounded(size: UDim2): boolean
	return size.Y.Scale ~= 0 or size.Y.Offset ~= 0
end

export type BaseTileProps = {
	-- Fills the tile with a surface and pads the content inside it
	isContained: Value<boolean>?,
	-- Surface behind a contained tile; defaults to Shift_200
	containedBackgroundStyle: Types.ColorStyle?,
	-- Element rendered in the media well; round it with BaseTileMediaCorner
	mediaContent: Types.Children?,
	-- How the well clips mediaContent: Default clips to its bounds, None doesn't clip, and Rounded clips to its rounded
	-- corners with a CanvasGroup, at a memory and render cost per tile
	mediaClippingStyle: BaseTileMediaClipping?,
	-- Width-to-height ratio of the media well
	mediaAspectRatio: Value<TileAspectRatio>?,
	-- Fill behind the media well; defaults to Shift_200
	mediaBackgroundStyle: Types.ColorStyle?,
	-- Primary text, the first line under the media
	title: Types.Children,
	-- Secondary text under the title: an instance, or a source of an instance or nil
	metadata: Types.Children?,
	-- Fixed-size slot beside the title and metadata
	contentAction: Types.Children?,
	-- Full-width slot under the title and metadata
	footer: Types.Children?,
	-- Called when the tile is activated; makes the tile selectable
	onActivated: (() -> ())?,
	-- Called with the tile's control state, including the initial state on mount
	onStateChanged: StateChangedCallback?,
	-- Called instead of onActivated for a right click, long touch, gamepad R3, or Alt+Enter; makes the tile selectable
	onSecondaryActivated: ((self: GuiObject, inputObject: InputObject) -> ())?,
	-- Tile size; a zero height hugs the content, and a bounded height shrinks the media to fit
	Size: Value<UDim2>?,
	-- Smallest tile size, applied with a UISizeConstraint
	minSize: Value<Vector2>?,
	-- Largest tile size, applied with a UISizeConstraint
	maxSize: Value<Vector2>?,
} & Types.CommonProps

local defaultProps = {
	mediaAspectRatio = TileAspectRatio.Ratio16x9 :: TileAspectRatio,
	mediaClippingStyle = BaseTileMediaClipping.Default :: BaseTileMediaClipping,
	isContained = false,
	testId = "--foundation-base-tile",
}

local function connectChange(property: string, callback: ((GuiObject) -> ())?): any
	if callback == nil then
		return nil
	end
	return Vide.action(function(instance: Instance)
		local guiObject = instance :: GuiObject
		Vide.cleanup(guiObject:GetPropertyChangedSignal(property):Connect(function()
			callback(guiObject)
		end))
	end)
end

--- A tile: a media well over a title, optional metadata, content action and footer. Interactive when it has an
--- activation or state handler.
local function BaseTile(tileProps: BaseTileProps): GuiObject
	local props = withDefaults(tileProps, defaultProps)
	local tokens = useTokens()
	local testId = props.testId

	local sizeProp = props.Size
	local tileSize: Value<UDim2> = sizeProp
		or function()
			return UDim2.fromOffset(DEFAULT_TILE_WIDTH_UNSCALED * tokens().Config.UI.Scale, 0)
		end
	--* The default width only follows the UI scale, so it lays out like a plain UDim2, as in React.
	local isStaticSize = type(sizeProp) ~= "function"
	local needsHeightMeasurement = not isStaticSize or (sizeProp ~= nil and isHeightBounded(sizeProp :: UDim2))

	local onAbsoluteSizeChanged = props.onAbsoluteSizeChanged
	local onTileSizeChanged = onAbsoluteSizeChanged
	local onContentSizeChanged: ((GuiObject) -> ())? = nil
	local mediaMaxHeight: (() -> number?)? = nil
	if needsHeightMeasurement then
		local tileHeight = Vide.source(0)
		local contentHeight = Vide.source(0)
		mediaMaxHeight = function(): number?
			return if isHeightBounded(Value.read(tileSize)) then math.max(tileHeight() - contentHeight(), 0) else nil
		end
		onTileSizeChanged = function(instance: GuiObject)
			tileHeight(instance.AbsoluteSize.Y)
			if onAbsoluteSizeChanged ~= nil then
				onAbsoluteSizeChanged(instance)
			end
		end
		onContentSizeChanged = function(instance: GuiObject)
			contentHeight(instance.AbsoluteSize.Y)
		end
	end

	local onActivated = props.onActivated
	local onSecondaryActivated = props.onSecondaryActivated
	local onStateChanged = props.onStateChanged
	local isActivatable = onActivated ~= nil or onSecondaryActivated ~= nil
	local isSizeConstrained = props.minSize ~= nil or props.maxSize ~= nil
	local isInteractive = isActivatable or onStateChanged ~= nil

	local function backgroundStyle(): ColorStyleValue?
		if not Value.read(props.isContained) then
			return nil
		end
		return if props.containedBackgroundStyle ~= nil
			then Value.read(props.containedBackgroundStyle)
			else tokens().Color.Shift.Shift_200 :: ColorStyleValue
	end

	local properties: { [any]: any } = {
		AnchorPoint = props.AnchorPoint,
		AutomaticSize = function(): Enum.AutomaticSize
			return if isHeightBounded(Value.read(tileSize)) then Enum.AutomaticSize.None else Enum.AutomaticSize.Y
		end,
		Value.bindProperty("BackgroundColor3", function(): Color3?
			local style = backgroundStyle()
			return if style then style.Color3 else nil
		end),
		Value.bindProperty("BackgroundTransparency", function(): number
			local style = backgroundStyle()
			return if style then style.Transparency or 0 else 1
		end),
		BorderSizePixel = 0,
		LayoutOrder = props.LayoutOrder,
		Position = props.Position,
		Size = tileSize,
		Visible = props.Visible,
		ZIndex = props.ZIndex,
		tags(getTestIdTag(testId)),
		connectChange("AbsoluteSize", onTileSizeChanged),
		connectChange("AbsolutePosition", props.onAbsolutePositionChanged),
	}

	if isInteractive then
		local cursor = useCursor(function(): Types.Cursor
			return {
				radius = UDim.new(0, tokens().Radius.Medium),
				offset = tokens().Size.Size_200,
				borderWidth = tokens().Stroke.Thicker,
			}
		end)
		local instance: GuiObject? = nil
		properties.Active = isActivatable
		properties.AutoButtonColor = false
		properties.Selectable = isActivatable
		properties.Text = ""
		table.insert(properties, Value.bindProperty("SelectionImageObject", cursor))
		if onActivated then
			properties.Activated = function()
				onActivated()
			end
		end
		if onSecondaryActivated then
			properties.SecondaryActivated = function(inputObject: InputObject)
				if instance then
					onSecondaryActivated(instance, inputObject)
				end
			end
		end
		table.insert(
			properties,
			Vide.action(function(created: Instance)
				instance = created :: GuiObject
				if onStateChanged then
					useGuiControlState(created :: GuiObject, onStateChanged)
				end
			end)
		)
	end

	table.insert(
		properties,
		create("UICorner")({
			Name = "Corner",
			CornerRadius = function()
				return UDim.new(0, tokens().Radius.Medium)
			end,
		})
	)
	if isSizeConstrained then
		table.insert(
			properties,
			create("UISizeConstraint")({
				Name = "SizeConstraint",
				Value.bindProperty("MinSize", props.minSize :: any),
				Value.bindProperty("MaxSize", props.maxSize :: any),
			})
		)
	end
	table.insert(
		properties,
		create("UIListLayout")({
			Name = "Layout",
			FillDirection = Enum.FillDirection.Vertical,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
		})
	)
	table.insert(
		properties,
		named(
			"Media",
			BaseTileMedia({
				content = props.mediaContent,
				clippingStyle = props.mediaClippingStyle,
				aspectRatio = props.mediaAspectRatio,
				backgroundStyle = props.mediaBackgroundStyle or function(): ColorStyleValue
					return tokens().Color.Shift.Shift_200 :: ColorStyleValue
				end,
				isSizeConstrained = isSizeConstrained,
				isContained = props.isContained,
				tileSize = tileSize,
				isStaticSize = isStaticSize,
				maxHeight = mediaMaxHeight,
				LayoutOrder = 1,
				testId = `{testId}--media`,
			})
		)
	)
	table.insert(
		properties,
		named(
			"Content",
			BaseTileContent({
				title = props.title,
				metadata = props.metadata,
				contentAction = props.contentAction,
				footer = props.footer,
				isContained = props.isContained,
				onAbsoluteSizeChanged = onContentSizeChanged,
				LayoutOrder = 2,
				testId = testId,
			})
		)
	)

	return (create :: any)(if isInteractive then "TextButton" else "Frame")(properties)
end

return BaseTile
