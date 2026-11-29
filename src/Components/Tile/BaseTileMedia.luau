local BaseTileMediaClipping = require("../../Enums/BaseTileMediaClipping")
local TileAspectRatio = require("../../Enums/TileAspectRatio")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local create = require("../../Utility/create")
local getBaseTileMediaCorners = require("./getBaseTileMediaCorners")
local getTestIdTag = require("../../Utility/getTestIdTag")
local named = require("../../Utility/named")
local tags = require("../../Utility/tags")
local useTokens = require("../../Providers/Style/useTokens")

type BaseTileMediaClipping = BaseTileMediaClipping.BaseTileMediaClipping
type TileAspectRatio = TileAspectRatio.TileAspectRatio
type Value<T> = Types.Value<T>

export type BaseTileMediaProps = {
	content: Types.Children?,
	clippingStyle: BaseTileMediaClipping,
	aspectRatio: Value<TileAspectRatio>,
	backgroundStyle: Types.ColorStyle,
	isSizeConstrained: boolean,
	isContained: Value<boolean>,
	tileSize: Value<UDim2>,
	-- Whether `tileSize` keeps its shape: a plain UDim2, or the default width that only follows the UI scale.
	isStaticSize: boolean,
	maxHeight: (() -> number?)?,
	LayoutOrder: number,
	testId: string,
}

local ASPECT_RATIO: { [TileAspectRatio]: number } = {
	[TileAspectRatio.Ratio1x1] = 1,
	[TileAspectRatio.Ratio16x9] = 16 / 9,
	[TileAspectRatio.Ratio2x3] = 2 / 3,
}

local FILL = UDim2.fromScale(1, 1)

--- The media well at the top of a tile: a fill, rounded corners, and the content sized to the aspect ratio.
local function BaseTileMedia(props: BaseTileMediaProps): GuiObject
	local tokens = useTokens()

	local function aspectRatio(): number
		return ASPECT_RATIO[Value.read(props.aspectRatio) :: TileAspectRatio]
	end
	local function tileSize(): UDim2
		return Value.read(props.tileSize)
	end

	local initialSize: UDim2 = tileSize()
	local hasOffsetWidth = props.isStaticSize and initialSize.X.Scale == 0 and not props.isSizeConstrained
	local function hugSize(): UDim2
		if not hasOffsetWidth then
			return FILL
		end
		local offsetWidth = tileSize().X.Offset
		return UDim2.fromOffset(offsetWidth, offsetWidth / aspectRatio())
	end

	local maxHeight = props.maxHeight
	local size: Value<UDim2> = if maxHeight
		then function()
			local height = maxHeight()
			return if height ~= nil then UDim2.new(1, 0, 0, height) else hugSize()
		end
		else hugSize

	local function corners()
		return getBaseTileMediaCorners(tokens(), Value.read(props.isContained))
	end

	local class = if props.clippingStyle == BaseTileMediaClipping.Rounded and props.content ~= nil
		then "CanvasGroup"
		else "Frame"

	return (create :: any)(class)({
		Value.bindProperty("BackgroundColor3", Value.index(props.backgroundStyle, "Color3")),
		Value.bindProperty("BackgroundTransparency", Value.index(props.backgroundStyle, "Transparency")),
		BorderSizePixel = 0,
		ClipsDescendants = props.clippingStyle ~= BaseTileMediaClipping.None,
		LayoutOrder = props.LayoutOrder,
		Size = size,
		tags(getTestIdTag(props.testId)),
		create("UICorner")({
			Name = "Corner",
			TopLeftRadius = function()
				return corners().TopLeftRadius
			end,
			TopRightRadius = function()
				return corners().TopRightRadius
			end,
			BottomLeftRadius = function()
				return corners().BottomLeftRadius
			end,
			BottomRightRadius = function()
				return corners().BottomRightRadius
			end,
			tags(getTestIdTag(props.testId, "corner")),
		}),
		if not hasOffsetWidth or maxHeight ~= nil
			then create("UIAspectRatioConstraint")({
				Name = "AspectRatio",
				AspectRatio = aspectRatio,
				AspectType = Enum.AspectType.FitWithinMaxSize,
				DominantAxis = Enum.DominantAxis.Width,
			})
			else nil,
		if props.content ~= nil then named("Content", props.content) else nil,
	})
end

return BaseTileMedia
