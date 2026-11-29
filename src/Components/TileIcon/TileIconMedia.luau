local Vide = require("../../Packages/Vide")

local BuilderIcons = require("../../Packages/BuilderIcons")
local ControlState = require("../../Enums/ControlState")
local Icon = require("../Icon")
local Text = require("../Text")
local TileIconIndicator = require("./TileIconIndicator")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local View = require("../View")
local blendColors = require("../../Utility/blendColors")
local getStateLayerStyle = require("../Interactable/getStateLayerStyle")
local isBuilderIcon = require("../../Utility/isBuilderIcon")
local named = require("../../Utility/named")
local useTokens = require("../../Providers/Style/useTokens")

type ColorStyleValue = Types.ColorStyleValue
type ControlState = ControlState.ControlState
type FontStyle = Types.FontStyle
type IconVariant = BuilderIcons.IconVariant
type TileIconIndicator = TileIconIndicator.TileIconIndicator
type Value<T> = Types.Value<T>

export type TileIconMediaProps = {
	icon: () -> string,
	iconVariant: () -> IconVariant?,
	indicator: Value<TileIconIndicator?>?,
	controlState: (() -> ControlState)?,
	testId: string,
}

local ICON_RATIO = 0.4

--- TileIcon's circle: the icon at 40% of its width, tinted by the tile's hover and press, with the indicator.
local function TileIconMedia(props: TileIconMediaProps): GuiObject
	local tokens = useTokens()

	local width = Vide.source(0)
	local isCompact = Vide.source(false)
	local function onSizeChanged(instance: GuiObject)
		width(instance.AbsoluteSize.X)
		--* Matches the largest IconButton, so an indicator beside one is the same size.
		isCompact(instance.AbsoluteSize.X <= Vide.untrack(tokens).Size.Size_1200)
	end

	local controlState = props.controlState
	--* Tinted by the tile's hover and press, so hovering anywhere on the tile highlights the circle.
	local backgroundStyle = if controlState
		then function(): ColorStyleValue
			return blendColors(
				tokens().Color.Shift.Shift_200 :: ColorStyleValue,
				getStateLayerStyle(tokens(), nil, controlState())
			)
		end
		else function(): ColorStyleValue
			return tokens().Color.Shift.Shift_200 :: ColorStyleValue
		end

	local function iconSize(): number
		local current = tokens()
		return math.clamp(math.round(width() * ICON_RATIO), current.Size.Size_600, current.Size.Size_1000)
	end
	local function iconStyle(): ColorStyleValue
		return tokens().Color.Content.Emphasis :: ColorStyleValue
	end

	--! React's Icon renders a size binding as a TextScaled glyph with no font size. The port's Icon can't tell a
	--! binding from a reactive IconSize, so the Builder glyph is built here the way React's Icon builds it.
	local icon = if isBuilderIcon(Vide.untrack(props.icon))
		then Text({
			textStyle = iconStyle,
			Text = props.icon,
			fontStyle = function(): FontStyle
				return { Font = (BuilderIcons.Font :: any)[props.iconVariant() or BuilderIcons.IconVariant.Regular] }
			end,
			TextScaled = true,
			Size = function()
				local size = iconSize()
				return UDim2.fromOffset(size, size)
			end,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			testId = `{props.testId}--icon`,
		})
		else Icon({
			name = props.icon,
			variant = props.iconVariant :: any,
			size = iconSize,
			style = iconStyle,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			testId = `{props.testId}--icon`,
		})

	local indicator = props.indicator
	local indicatorView = if indicator ~= nil
		then Vide.show(function(): TileIconIndicator?
			return Value.read(indicator)
		end, function(current: () -> TileIconIndicator)
			return named(
				"Indicator",
				TileIconIndicator({
					indicator = current,
					isCompact = isCompact,
					testId = props.testId,
				})
			)
		end)
		else nil

	return View({
		tag = "size-full-full radius-circle",
		backgroundStyle = backgroundStyle,
		onAbsoluteSizeChanged = onSizeChanged,
		testId = `{props.testId}--circle`,
		children = {
			named("Icon", icon),
			indicatorView,
		},
	})
end

return TileIconMedia
