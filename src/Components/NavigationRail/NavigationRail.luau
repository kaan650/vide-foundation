local Vide = require("../../Packages/Vide")

local Divider = require("../Divider")
local Motion = require("../../Utility/Motion")
local NavigationRailItemContext = require("./NavigationRailItem/NavigationRailItemContext")
local NavigationRailTab = require("./NavigationRailItem")
local Orientation = require("../../Enums/Orientation")
local ScrollView = require("../ScrollView")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local View = require("../View")
local Visibility = require("../../Enums/Visibility")
local useNavigationRailVariants = require("./useNavigationRailVariants")
local usePreferences = require("../../Providers/Preferences/usePreferences")
local useTokens = require("../../Providers/Style/useTokens")
local withCommonProps = require("../../Utility/withCommonProps")
local withDefaults = require("../../Utility/withDefaults")

type ColorStyleValue = Types.ColorStyleValue
type ItemId = Types.ItemId
type Value<T> = Types.Value<T>

export type NavigationRailItem = NavigationRailTab.NavigationRailItem

export type NavigationRailProps = {
	-- Id of the selected row. Leave it out when no row should be selected.
	activeItemId: Value<ItemId?>?,
	-- Draws a caption under each icon while collapsed. Expanding crossfades that caption with the side label and eases
	-- the selected box from the square to the wide row. Defaults to false, which keeps tooltips.
	collapsedLabels: Value<boolean>?,
	-- Content at the bottom, above `footerItems`, such as a promo card. The consumer adapts it to `isCollapsed`.
	footer: Types.Children?,
	-- Rows at the bottom, below `footer`, such as a "Hide sidebar" toggle.
	footerItems: Value<{ NavigationRailItem }?>?,
	-- Content at the top, such as a logo, a "New" button, or a menu toggle. The consumer adapts it to `isCollapsed`.
	header: Types.Children?,
	-- Narrows the rail from 256px with icon and label to 72px icons with tooltips. An elevated Studio plugin omits
	-- those tooltips. Width eases between them, and snaps when reduced motion is on. Defaults to false.
	isCollapsed: Value<boolean>?,
	-- Rows in the body.
	items: Value<{ NavigationRailItem }>,
	-- Called with the row id when a row without its own `onActivated` is activated.
	onActivated: ((id: ItemId) -> ())?,
	-- Pins `footer` and `footerItems` to the bottom instead of scrolling them with the rows. Defaults to false.
	stickyFooter: Value<boolean>?,
	-- Pins `header` to the top instead of scrolling it with the rows. Defaults to false.
	stickyHeader: Value<boolean>?,
} & Types.CommonProps

local defaultProps = {
	collapsedLabels = false,
	isCollapsed = false,
	stickyFooter = false,
	stickyHeader = false,
	testId = "--foundation-navigation-rail",
}

type CollapseState = "Expanded" | "Collapsing" | "Collapsed" | "Expanding"

type Entry = { item: NavigationRailItem, index: number }

--- The primary vertical navigation for landscape viewports: rows of icons and labels that narrow to icons with
--- tooltips (or captions) while collapsed, between an optional header and footer.
local function NavigationRail(navigationRailProps: NavigationRailProps): GuiObject
	local props = withDefaults(navigationRailProps, defaultProps)
	local tokens = useTokens()
	local preferences = usePreferences()
	local testId = props.testId

	local function isCollapsed(): boolean
		return Value.read(props.isCollapsed) == true
	end
	local function collapsedLabels(): boolean
		return Value.read(props.collapsedLabels) == true
	end
	local function variants(): useNavigationRailVariants.NavigationRailVariantProps
		return useNavigationRailVariants(tokens(), isCollapsed())
	end
	local function backgroundStyle(): ColorStyleValue
		return tokens().Color.Common.NavigationBar :: ColorStyleValue
	end

	local initialWidth = Vide.untrack(variants).container.width
	local goalWidth = initialWidth
	local goalCount = 0
	local settledGoal = Vide.source(0)
	local width, setWidthGoal = Motion.useAnimatedBinding(initialWidth, function()
		settledGoal(goalCount)
	end)

	--* Rows keep the expanded layout until the width settles, then switch to icons or captions. A reverse can aim at
	--* the last settled width while the width is still between the two sizes, so resizing tracks goals, not widths.
	--! One derive holds the whole state: Vide updates are not glitch-free, and rows reading the collapse target and
	--! the resize from separate nodes would rebuild once with a mixed state.
	local collapseState = Vide.derive(function(): CollapseState
		local collapsed = isCollapsed()
		local target = useNavigationRailVariants(tokens(), collapsed).container.width
		if target ~= goalWidth then
			goalWidth = target
			goalCount += 1
		end
		local isResizing = settledGoal() ~= goalCount and not preferences().reducedMotion
		if collapsed then
			return if isResizing then "Collapsing" else "Collapsed"
		end
		return if isResizing then "Expanding" else "Expanded"
	end)
	local function isResizing(): boolean
		local state = collapseState()
		return state == "Collapsing" or state == "Expanding"
	end
	local function isTargetCollapsed(): boolean
		local state = collapseState()
		return state == "Collapsing" or state == "Collapsed"
	end
	local function areItemsCollapsed(): boolean
		return collapseState() == "Collapsed"
	end

	Vide.effect(function()
		local target = variants().container.width
		local reducedMotion = preferences().reducedMotion
		local current = tokens()
		Vide.untrack(function()
			if reducedMotion then
				setWidthGoal(Motion.instant(target))
				settledGoal(goalCount)
			else
				setWidthGoal(Motion.ease(target, {
					easingStyle = current.Ease.StandardOut,
					duration = current.Time.Time_200,
				}))
			end
		end)
	end)

	--* Expanded-only content fades in step with the width, so it has fully faded out by the time rows collapse.
	local collapseProgress = Vide.derive(function(): number
		local widths = variants().widths
		return 1 - math.clamp((width() - widths.collapsed) / (widths.expanded - widths.collapsed), 0, 1)
	end)

	local itemContext: NavigationRailItemContext.NavigationRailItemContext = {
		backgroundStyle = backgroundStyle,
		collapseProgress = collapseProgress,
		heldWidth = function(): number?
			return if isResizing() and not collapsedLabels() then variants().items.heldWidth else nil
		end,
		isResizing = isResizing,
		isTargetCollapsed = isTargetCollapsed,
		railWidth = width,
	}

	local function renderItems(list: () -> { NavigationRailItem }?): () -> any
		--* Keyed by id like Foundation's rows, so a row keeps its instance when the list changes.
		local entries = Vide.derive(function(): { [ItemId]: Entry }
			local byId: { [ItemId]: Entry } = {}
			for index, item in list() or {} do
				byId[item.id] = { item = item, index = index }
			end
			return byId
		end)

		return Vide.indexes(entries :: () -> { [ItemId]: Entry }, function(entry: () -> Entry, id: ItemId)
			local itemTestId = Vide.untrack(entry).item.testId
			local row = NavigationRailTab({
				item = function()
					return entry().item
				end,
				isActive = function()
					return Value.read(props.activeItemId) == id
				end,
				isCollapsed = areItemsCollapsed,
				collapsedLabels = collapsedLabels,
				onRailActivated = props.onActivated,
				LayoutOrder = function()
					return entry().index
				end,
				testId = itemTestId or `{testId}--item-{id}`,
			})
			row.Name = tostring(id)
			return row
		end)
	end

	local function items(): { NavigationRailItem }?
		return Value.read(props.items)
	end
	local function footerItems(): { NavigationRailItem }?
		return Value.read(props.footerItems)
	end
	local hasFooterItems = Vide.derive(function()
		local list = footerItems()
		return list ~= nil and #list > 0
	end)

	local function Content(): GuiObject
		--* Header, rows, and footer keep this inset in both layouts. The button width eases inside it, so collapse
		--* does not jump the padding. Captions position a 56px box from the rail edge, so their column does not add a
		--* second inset.
		local itemsView = View({
			tag = function()
				local current = variants()
				return if collapsedLabels() then current.labeledList.tag else current.items.tag
			end,
			LayoutOrder = 2,
			testId = `{testId}--items`,
			children = renderItems(items),
		})
		itemsView.Name = "Items"

		local top = View({
			tag = function()
				return variants().block.tag
			end,
			LayoutOrder = 1,
			children = itemsView,
		})
		top.Name = "Top"

		--* The scrolled column is at least as tall as the viewport, so a scrolled footer still sits at the bottom.
		local viewportHeight = Vide.source(0)
		local column = View({
			tag = function()
				return variants().column.tag
			end,
			Size = function()
				return UDim2.new(1, 0, 0, viewportHeight())
			end,
			testId = `{testId}--column`,
			children = top,
		})
		column.Name = "Column"

		local body = ScrollView({
			tag = function()
				return variants().body.tag
			end,
			LayoutOrder = 2,
			selection = {
				Selectable = false,
			},
			scroll = {
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				CanvasSize = UDim2.fromScale(1, 0),
				ScrollingDirection = Enum.ScrollingDirection.Y,
				scrollBarVisibility = function()
					return if isCollapsed() then Visibility.None else Visibility.Auto
				end,
			},
			onAbsoluteWindowSizeChanged = function(rbx: ScrollingFrame)
				viewportHeight(rbx.AbsoluteWindowSize.Y)
			end,
			testId = `{testId}--body`,
			children = column,
		})
		body.Name = "Body"

		local content = View({
			tag = function()
				return variants().content.tag
			end,
			children = body,
		})
		content.Name = "Content"

		--* The header and footer move between the pinned slots in `content` and the scrolled column, so they are
		--* parented by hand instead of through Vide's children.
		if props.header ~= nil then
			local header = View({
				tag = function()
					return variants().header.tag
				end,
				LayoutOrder = 1,
				testId = `{testId}--header`,
				children = props.header,
			})
			header.Name = "Header"
			Vide.effect(function()
				header.Parent = if Value.read(props.stickyHeader) == true then content else top
			end)
		end

		local hasFooter = Vide.derive(function()
			return props.footer ~= nil or hasFooterItems()
		end)
		local footerBlock = Vide.show(hasFooter, function()
			local footer = if props.footer ~= nil
				then View({
					tag = function()
						return variants().footerItems.tag
					end,
					LayoutOrder = 1,
					testId = `{testId}--footer`,
					children = props.footer,
				})
				else nil
			if footer then
				footer.Name = "Footer"
			end

			local footerItemsView = Vide.show(hasFooterItems, function()
				local view = View({
					tag = function()
						local current = variants()
						return if collapsedLabels() then current.labeledList.tag else current.footerItems.tag
					end,
					LayoutOrder = 2,
					testId = `{testId}--footer-items`,
					children = renderItems(footerItems),
				})
				view.Name = "FooterItems"
				return view
			end)

			local block = View({
				tag = function()
					return variants().block.tag
				end,
				LayoutOrder = 3,
				testId = `{testId}--footer-block`,
				children = { footer, footerItemsView },
			})
			Vide.cleanup(function()
				block.Parent = nil
			end)
			return block
		end)
		Vide.effect(function()
			local block: GuiObject? = footerBlock() :: any
			local sticky = Value.read(props.stickyFooter) == true
			if block then
				block.Name = if sticky then "Footer" else "Bottom"
				block.Parent = if sticky then content else column
			end
		end)

		return content
	end

	local edge = Divider({
		orientation = Orientation.Vertical,
		AnchorPoint = function()
			return variants().edge.AnchorPoint
		end,
		Position = function()
			return variants().edge.Position
		end,
		testId = `{testId}--edge`,
	})
	edge.Name = "Edge"

	return View(withCommonProps(props, {
		tag = function()
			return variants().container.tag
		end,
		backgroundStyle = backgroundStyle,
		Size = function()
			return UDim2.new(0, width(), 1, 0)
		end,
		selectionGroup = true,
		children = {
			NavigationRailItemContext(itemContext, Content),
			edge,
		},
	}) :: any)
end

return NavigationRail
