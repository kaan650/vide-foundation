local Vide = require("../../../Packages/Vide")

local MorphingRowIndicator = require("./MorphingRowIndicator")
local StateLayerAffordance = require("../../../Enums/StateLayerAffordance")
local StatusIndicatorSize = require("../../../Enums/StatusIndicatorSize")
local Text = require("../../Text")
local Types = require("../../Types")
local View = require("../../View")
local blendTransparencies = require("../../../Utility/blendTransparencies")
local useTokens = require("../../../Providers/Style/useTokens")

type ColorStyleValue = Types.ColorStyleValue
type NavigationRailItemIndicator = MorphingRowIndicator.NavigationRailItemIndicator
type StatusIndicatorSize = StatusIndicatorSize.StatusIndicatorSize

export type MorphingRowProps = {
	collapseProgress: () -> number,
	-- The glyph, as a Vide child.
	icon: any,
	indicator: () -> NavigationRailItemIndicator?,
	indicatorMask: () -> ColorStyleValue,
	indicatorPlate: () -> ColorStyleValue?,
	isActive: () -> boolean,
	isResizing: () -> boolean,
	-- Whether the row acts on activation. Without an action it paints no state layer and is not selectable.
	hasAction: () -> boolean,
	onActivated: () -> (),
	onStateChanged: Types.StateChangedCallback,
	railWidth: () -> number,
	-- Receives the selectable box once it is created.
	rowRef: ((row: GuiObject) -> ())?,
	showCaption: () -> boolean,
	showSideLabel: () -> boolean,
	testId: string,
	text: () -> string,
}

type Layout = {
	iconSlotSize: number,
	iconGlyphSize: number,
	rowPadding: number,
	captionBoxWidth: number,
	collapsedBoxWidth: number,
	captionHeight: number,
	glyphInset: number,
	captionY: number,
}

--* The glyph stays on the expanded icon center. The box width eases around it.
type RowMetrics = {
	progress: number,
	flowWidth: number,
	boxWidth: number,
	boxLeft: number,
	height: number,
	slotLeft: number,
	glyphRight: number,
	trailingRight: number,
}

--* A label finishes fading within this fraction of the width span, so the middle of a resize shows neither
--* placement.
local LABEL_FADE_FRACTION = 0.25

local function getLabelTransparency(distance: number): number
	return math.clamp(distance / LABEL_FADE_FRACTION, 0, 1)
end

--- A rail row whose box, icon, side label and caption move with the rail width, so collapsing morphs the row
--- instead of swapping layouts. Indicators sit outside the clipped box.
local function MorphingRow(props: MorphingRowProps): GuiObject
	local tokens = useTokens()
	local testId = props.testId

	local layout = Vide.derive(function(): Layout
		local current = tokens()
		local iconSlotSize = current.Size.Size_1000
		local iconGlyphSize = current.Size.Size_600
		local captionBoxWidth = current.Size.Size_1400
		local captionSmall = current.Typography.CaptionSmall
		local glyphInset = (iconSlotSize - iconGlyphSize) / 2
		return {
			iconSlotSize = iconSlotSize,
			iconGlyphSize = iconGlyphSize,
			rowPadding = current.Size.Size_200,
			captionBoxWidth = captionBoxWidth,
			collapsedBoxWidth = if props.showCaption() then captionBoxWidth else iconSlotSize,
			captionHeight = captionSmall.FontSize * captionSmall.LineHeight,
			glyphInset = glyphInset,
			captionY = glyphInset + iconGlyphSize + current.Size.Size_100,
		}
	end)

	local function count(): number?
		local indicator = props.indicator()
		return if indicator then indicator.value else nil
	end
	local function isCount(): boolean
		return count() ~= nil
	end
	local function isWideCount(): boolean
		local value = count()
		return value ~= nil and value >= 10
	end
	local function indicatorStroke(): number
		return tokens().Stroke.Thicker
	end
	--* The heights include the mask stroke, which is drawn outside the indicator; auto-xy would follow the count
	--* text, which is taller.
	local function collapsedIndicatorHeight(): number
		local size = tokens().Size
		return if isCount() then size.Size_400 else size.Size_200
	end
	local function expandedIndicatorHeight(): number
		return if isCount() then tokens().Size.Size_500 else collapsedIndicatorHeight()
	end
	local function expandedCountSize(): StatusIndicatorSize?
		return if isCount() then StatusIndicatorSize.Large else nil
	end
	local function expandedBadgeLayoutHeight(): number
		return expandedIndicatorHeight() + indicatorStroke() * 2
	end

	local expandedBadgeWidth = Vide.source(0)
	local function onExpandedBadgeSizeChanged(instance: GuiObject)
		local width = instance.AbsoluteSize.X
		local absoluteHeight = instance.AbsoluteSize.Y
		--* AbsoluteSize includes a UIScale on the rail or its ancestors, but the label reservation is a layout
		--* offset: recover the width from this wrapper's offset height, which scales by the same factor.
		local layoutHeight = Vide.untrack(expandedBadgeLayoutHeight)
		if layoutHeight > 0 and absoluteHeight > 0 then
			width = width * layoutHeight / absoluteHeight
		end
		expandedBadgeWidth(width)
	end
	Vide.effect(function()
		if props.indicator() == nil then
			Vide.untrack(function()
				expandedBadgeWidth(0)
			end)
		end
	end)

	local rowMetrics = Vide.derive(function(): RowMetrics
		local current = layout()
		local size = tokens().Size
		local showCaption = props.showCaption()
		local railWidth = props.railWidth()
		local progress = props.collapseProgress()

		local expandedInset = size.Size_300
		local collapsedInset = size.Size_100
		local iconSlotSize = current.iconSlotSize
		local collapsedBoxWidth = current.collapsedBoxWidth
		local expandedGlyphCenter = expandedInset + collapsedInset + iconSlotSize / 2
		local expandedHeight = iconSlotSize
		local collapsedHeight = if showCaption
			then current.captionY + current.captionHeight + current.rowPadding
			else iconSlotSize
		--* Captions are positioned from the rail edge. Icon-only rows sit inside the padded column.
		local expandedSlotLeft = expandedGlyphCenter - iconSlotSize / 2

		local contentWidth = railWidth - 2 * expandedInset
		local boxWidth = collapsedBoxWidth + (1 - progress) * (contentWidth - collapsedBoxWidth)
		local boxLeft = if showCaption
			then (expandedGlyphCenter - collapsedBoxWidth / 2) * progress + expandedInset * (1 - progress)
			else collapsedInset * progress
		local slotLeft = if showCaption then expandedSlotLeft - boxLeft else collapsedInset * (1 - progress)
		return {
			progress = progress,
			flowWidth = if showCaption then railWidth else contentWidth,
			boxWidth = boxWidth,
			boxLeft = boxLeft,
			height = expandedHeight + progress * (collapsedHeight - expandedHeight),
			slotLeft = slotLeft,
			glyphRight = slotLeft + current.glyphInset + current.iconGlyphSize,
			trailingRight = boxWidth - current.rowPadding,
		}
	end)

	local sideTransparency = Vide.derive(function()
		return getLabelTransparency(rowMetrics().progress)
	end)
	local captionTransparency = Vide.derive(function()
		return getLabelTransparency(1 - rowMetrics().progress)
	end)

	local function textTag(base: string): () -> { [string]: boolean }
		return function()
			local isActive = props.isActive()
			return {
				[base] = true,
				["content-emphasis"] = isActive,
				["content-default"] = not isActive,
			}
		end
	end

	local caption = Vide.show(props.showCaption, function()
		local text = Text({
			Text = props.text,
			textStyle = function(): ColorStyleValue
				return { Transparency = captionTransparency() }
			end,
			tag = textTag("size-full-0 auto-y text-caption-small text-align-x-center text-truncate-end"),
			testId = `{testId}--caption`,
		})
		text.Name = "Text"

		local view = View({
			AnchorPoint = Vector2.new(0.5, 0),
			Position = function()
				local current = layout()
				return UDim2.fromOffset(rowMetrics().slotLeft + current.iconSlotSize / 2, current.captionY)
			end,
			Size = function()
				local current = layout()
				return UDim2.fromOffset(current.captionBoxWidth, current.captionHeight)
			end,
			children = text,
		})
		view.Name = "Caption"
		return view
	end)

	local icon = View({
		Position = function()
			return UDim2.fromOffset(rowMetrics().slotLeft, 0)
		end,
		tag = "row align-x-center align-y-center size-1000-1000",
		children = props.icon,
	})
	icon.Name = "Icon"

	local label = Vide.show(props.showSideLabel, function()
		local text = Text({
			Text = props.text,
			textStyle = function(): ColorStyleValue
				return { Transparency = sideTransparency() }
			end,
			tag = textTag("size-full-0 auto-y text-label-medium text-align-x-left text-truncate-end"),
			testId = `{testId}--text`,
		})
		text.Name = "Text"

		local view = View({
			Position = function()
				return UDim2.fromOffset(rowMetrics().slotLeft + layout().iconSlotSize, 0)
			end,
			Size = function()
				local metrics = rowMetrics()
				local current = layout()
				local badgeWidth = expandedBadgeWidth()
				--* Right padding on the label is the gap in front of the badge. The stroke sits outside the badge
				--* body.
				local reserved = if badgeWidth > 0 then badgeWidth + current.rowPadding - indicatorStroke() else 0
				return UDim2.fromOffset(
					math.max(0, metrics.boxWidth - (metrics.slotLeft + current.iconSlotSize) - reserved),
					current.iconSlotSize
				)
			end,
			tag = "row align-y-center padding-x-small",
			children = text,
		})
		view.Name = "Label"
		return view
	end)

	local box = View({
		Position = function()
			return UDim2.fromOffset(rowMetrics().boxLeft, 0)
		end,
		Size = function()
			local metrics = rowMetrics()
			return UDim2.fromOffset(metrics.boxWidth, metrics.height)
		end,
		tag = function()
			return {
				["radius-medium clip"] = true,
				["bg-shift-200"] = props.isActive(),
			}
		end,
		ZIndex = 2,
		onActivated = function()
			if Vide.untrack(props.hasAction) then
				props.onActivated()
			end
		end,
		onStateChanged = props.onStateChanged,
		selection = {
			Selectable = props.hasAction,
		},
		stateLayer = {
			affordance = function()
				return if props.hasAction() then nil else StateLayerAffordance.None
			end :: any,
		},
		testId = `{testId}--row`,
		children = { caption, icon, label },
	})
	box.Name = "Box"
	if props.rowRef then
		props.rowRef(box)
	end

	local function hasIndicator(): boolean
		return props.indicator() ~= nil
	end
	local showExpandedIndicator = Vide.derive(function()
		return hasIndicator() and (props.isResizing() or sideTransparency() < 1)
	end)
	local showCollapsedIndicator = Vide.derive(function()
		return hasIndicator() and (props.isResizing() or captionTransparency() < 1)
	end)

	--- The row's indicator, keeping the last one while the wrapper that shows it is being removed.
	local function shownIndicator(): () -> NavigationRailItemIndicator
		local last: NavigationRailItemIndicator = Vide.untrack(props.indicator) or {}
		return function()
			local current = props.indicator()
			if current ~= nil then
				last = current
			end
			return last
		end
	end

	local expandedIndicator = Vide.show(showExpandedIndicator, function()
		local badge = MorphingRowIndicator({
			indicator = shownIndicator(),
			size = expandedCountSize,
			transparency = sideTransparency,
			testId = `{testId}--expanded-badge`,
		})
		badge.Name = "Badge"

		local view = View({
			AnchorPoint = Vector2.new(1, 0.5),
			Position = function()
				local metrics = rowMetrics()
				return UDim2.fromOffset(
					metrics.boxLeft + metrics.trailingRight + indicatorStroke(),
					layout().iconSlotSize / 2
				)
			end,
			onAbsoluteSizeChanged = onExpandedBadgeSizeChanged,
			ZIndex = 3,
			Size = function()
				return UDim2.fromOffset(0, expandedBadgeLayoutHeight())
			end,
			padding = function()
				return UDim.new(0, indicatorStroke())
			end,
			tag = "auto-x",
			testId = `{testId}--indicator-expanded`,
			children = badge,
		})
		view.Name = "ExpandedIndicator"
		return view
	end)

	local collapsedIndicator = Vide.show(showCollapsedIndicator, function()
		local badge = MorphingRowIndicator({
			indicator = shownIndicator(),
			mask = props.indicatorMask,
			size = function(): StatusIndicatorSize?
				return nil
			end,
			transparency = captionTransparency,
			testId = `{testId}--collapsed-badge`,
		})
		badge.Name = "Badge"

		local view = View({
			AnchorPoint = function()
				return if not isCount()
					then Vector2.new(0.5, 0.5)
					elseif isWideCount() then Vector2.new(1, 0)
					else Vector2.new(0.5, 0)
			end,
			Position = function()
				local metrics = rowMetrics()
				local current = layout()
				local size = tokens().Size
				local stroke = indicatorStroke()
				local glyphRightEdge = metrics.boxLeft + metrics.glyphRight
				if isCount() then
					local countTop = if props.showCaption() then current.glyphInset - (size.Size_200 - stroke) else 0
					local wrapperTop = countTop - stroke
					if isWideCount() then
						return UDim2.fromOffset(glyphRightEdge + size.Size_250 + stroke * 2, wrapperTop)
					end
					return UDim2.fromOffset(glyphRightEdge + size.Size_50, wrapperTop)
				end
				local cornerInset = size.Size_50
				return UDim2.fromOffset(glyphRightEdge - cornerInset, current.glyphInset + cornerInset)
			end,
			ZIndex = 3,
			Size = function()
				return UDim2.fromOffset(0, collapsedIndicatorHeight() + indicatorStroke() * 2)
			end,
			backgroundStyle = function(): ColorStyleValue?
				local plate = props.indicatorPlate()
				if plate == nil then
					return nil
				end
				return {
					Color3 = plate.Color3,
					Transparency = blendTransparencies(plate.Transparency, captionTransparency()),
				}
			end :: any,
			tag = "auto-x radius-circle",
			testId = `{testId}--indicator-collapsed`,
			children = badge,
		})
		view.Name = "CollapsedIndicator"
		return view
	end)

	return View({
		Size = function()
			local metrics = rowMetrics()
			return UDim2.fromOffset(metrics.flowWidth, metrics.height)
		end,
		LayoutOrder = 3,
		children = { box, expandedIndicator, collapsedIndicator },
	})
end

return MorphingRow
