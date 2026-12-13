local Vide = require("../../../Packages/Vide")

local ControlState = require("../../../Enums/ControlState")
local IconSize = require("../../../Enums/IconSize")
local MorphingRow = require("./MorphingRow")
local MorphingRowIndicator = require("./MorphingRowIndicator")
local NavigationRailItemContext = require("./NavigationRailItemContext")
local NavigationRailItemIcon = require("./NavigationRailItemIcon")
local NavigationRailTooltip = require("./NavigationRailTooltip")
local SectionHeader = require("./SectionHeader")
local Types = require("../../Types")
local View = require("../../View")
local getIndicatorRing = require("./getIndicatorRing")
local useTokens = require("../../../Providers/Style/useTokens")
local named = require("../../../Utility/named")
local withCommonProps = require("../../../Utility/withCommonProps")
local withDefaults = require("../../../Utility/withDefaults")

type ControlState = ControlState.ControlState
type ColorStyleValue = Types.ColorStyleValue
type ItemId = Types.ItemId

export type NavigationRailItemIcon = NavigationRailItemIcon.NavigationRailItemIcon
export type NavigationRailItemIndicator = MorphingRowIndicator.NavigationRailItemIndicator

export type NavigationRailItem = {
	-- Draws a divider above the row to start a new section.
	hasDivider: boolean?,
	-- BuilderIcons name, `{ name, variant }`, `{ type = "Image", image }`, or `{ type = AccessoryType.Avatar, userId }`.
	-- A BuilderIcons name uses the filled weight while selected; an asset path, an image, or an avatar is left as given.
	icon: NavigationRailItemIcon,
	-- Stable identifier, matched against `activeItemId` and passed to the rail's `onActivated`.
	id: ItemId,
	-- StatusIndicator overlaid on the icon. Omit for none, pass `{}` for a dot, or set `value` for a count.
	indicator: NavigationRailItemIndicator?,
	-- Called instead of the rail's `onActivated` when this row is activated, for rows that act rather than navigate.
	onActivated: (() -> ())?,
	-- Title drawn above the row to start a named section. Becomes a divider while collapsed, unless `hasDivider`
	-- already draws one. Both use the same padding.
	sectionTitle: string?,
	-- Drawn instead of `icon` while the row is selected. Accepts the same values as `icon`. Defaults to `icon`.
	selectedIcon: NavigationRailItemIcon?,
	-- Test id for the row. Defaults to `{rail testId}--item-{id}`. Read once, when the row is created.
	testId: string?,
	-- Label of the row. Tooltip title while collapsed, or the caption under the icon while `collapsedLabels` is set.
	text: string,
}

export type NavigationRailItemProps = {
	item: () -> NavigationRailItem,
	collapsedLabels: () -> boolean,
	isActive: () -> boolean,
	isCollapsed: () -> boolean,
	-- Called with the item's id when the row has no `onActivated`.
	onRailActivated: ((id: ItemId) -> ())?,
} & Types.CommonProps

local defaultProps = {
	testId = "--foundation-navigation-rail-item",
}

-- 256px expanded width in Size_100 (4px) steps.
local EXPANDED_SIZE_100_STEPS = 64

--- One row of a NavigationRail: an optional section header, the morphing row, and the tooltip shown while collapsed.
local function NavigationRailItem(navigationRailItemProps: NavigationRailItemProps): GuiObject
	local props = withDefaults(navigationRailItemProps, defaultProps)
	local tokens = useTokens()
	local itemContext = NavigationRailItemContext()
	local rowControlState = Vide.source(ControlState.Default :: ControlState)
	local testId = props.testId
	local item = props.item

	local function isCollapsed(): boolean
		return props.isCollapsed()
	end
	local function heldWidth(): number?
		return if itemContext.heldWidth then itemContext.heldWidth() else nil
	end

	local railWidth = itemContext.railWidth
		or function(): number
			local size = tokens().Size
			return if isCollapsed() then size.Size_1800 else size.Size_100 * EXPANDED_SIZE_100_STEPS
		end
	local collapseProgress = itemContext.collapseProgress
		or function(): number
			return if isCollapsed() then 1 else 0
		end
	local function isResizing(): boolean
		return if itemContext.isResizing then itemContext.isResizing() else false
	end

	local function hasRowAction(): boolean
		return item().onActivated ~= nil or props.onRailActivated ~= nil
	end
	local function onRowActivated()
		local current = Vide.untrack(item)
		local activate = current.onActivated
		if activate ~= nil then
			activate()
			return
		end
		local onRailActivated = props.onRailActivated
		if onRailActivated ~= nil then
			onRailActivated(current.id)
		end
	end

	local function count(): number?
		local indicator = item().indicator
		return if indicator then indicator.value else nil
	end

	local icon = NavigationRailItemIcon({
		icon = function()
			local current = item()
			return if props.isActive() and current.selectedIcon then current.selectedIcon else current.icon
		end,
		isActive = props.isActive,
		size = IconSize.Medium,
		style = function(): ColorStyleValue
			local color = tokens().Color.Content
			return (if props.isActive() then color.Emphasis else color.Default) :: ColorStyleValue
		end,
		testId = `{testId}--icon`,
	})

	local indicatorRing = Vide.derive(function()
		local current = tokens()
		local background: ColorStyleValue = if itemContext.backgroundStyle
			then itemContext.backgroundStyle()
			else current.Color.Common.NavigationBar :: ColorStyleValue
		local mask, plate = getIndicatorRing(
			current,
			background,
			count(),
			props.collapsedLabels(),
			props.isActive(),
			--* Without an action the row paints no state layer, so the ring stays idle.
			if hasRowAction() then rowControlState() else ControlState.Default
		)
		return { mask = mask, plate = plate }
	end)

	local section = SectionHeader({
		hasDivider = function()
			return item().hasDivider == true
		end,
		sectionTitle = function()
			return item().sectionTitle
		end,
		isCompact = isCollapsed,
		isTargetCollapsed = function()
			return if itemContext.isTargetCollapsed then itemContext.isTargetCollapsed() else false
		end,
		testId = testId,
		isHeld = function()
			return heldWidth() ~= nil and not isCollapsed()
		end,
		heldWidth = heldWidth,
		isResizing = isResizing,
		collapseProgress = collapseProgress,
	})

	local rowBox: GuiObject? = nil
	local row = MorphingRow({
		railWidth = railWidth,
		collapseProgress = collapseProgress,
		showCaption = props.collapsedLabels,
		showSideLabel = function()
			return props.collapsedLabels() or not isCollapsed()
		end,
		rowRef = function(box: GuiObject)
			rowBox = box
		end,
		text = function()
			return item().text
		end,
		icon = icon,
		indicator = function()
			return item().indicator
		end,
		indicatorMask = function()
			return indicatorRing().mask
		end,
		indicatorPlate = function()
			return indicatorRing().plate
		end,
		onStateChanged = function(state: ControlState)
			rowControlState(state)
		end,
		isActive = props.isActive,
		isResizing = isResizing,
		hasAction = hasRowAction,
		onActivated = onRowActivated,
		testId = testId,
	})
	row.Name = "Row"

	--* Anchored to the row rather than wrapping it, so collapsing does not rebuild the row, and kept mounted so a
	--* collapse toggle does not create and destroy the panel.
	local tooltip = NavigationRailTooltip({
		title = function()
			return item().text
		end,
		anchor = rowBox :: GuiObject,
		noLabel = function()
			return isCollapsed() and not props.collapsedLabels()
		end,
		isHovered = function()
			return rowControlState() == ControlState.Hover
		end,
		testId = `{testId}--tooltip`,
	})

	return View(withCommonProps(props, {
		tag = "col size-full-0 auto-y",
		children = {
			named("SectionHeader", section),
			row,
			tooltip,
		},
	}) :: any)
end

return NavigationRailItem
