local foundation = require("../foundation")
local VF = foundation.VF
local Vide = foundation.Vide

local ButtonVariant = require("@game/ReplicatedStorage/Packages/VideFoundation/Enums/ButtonVariant")
local NavigationRail = require("@game/ReplicatedStorage/Packages/VideFoundation/Components/NavigationRail")
local Types = require("@game/ReplicatedStorage/Packages/VideFoundation/Components/Types")

type ItemId = Types.ItemId
type NavigationRailItem = NavigationRail.NavigationRailItem

local IconName = VF.Enums.IconName
local IconVariant = VF.Enums.IconVariant

type BoolSource = typeof(Vide.source(false))

local AVATAR_USER_ID = 156
local SAMPLE_IMAGE = Content.fromAssetId(78323814447735).Uri :: string

local function rows(chatCount: number): { NavigationRailItem }
	return {
		{ id = "home", text = "Home", icon = IconName.House },
		{ id = "discover", text = "Discover", icon = IconName.Compass },
		{
			id = "chat",
			text = "Chat",
			icon = IconName.SpeechBubbleRound,
			indicator = if chatCount > 0 then { value = chatCount } else nil,
		},
		{ id = "notifications", text = "Notifications", icon = IconName.Bell, indicator = {} },
		{ id = "marketplace", text = "Marketplace", icon = IconName.ShoppingBasket, sectionTitle = "Shop" },
		{ id = "robux", text = "Robux", icon = IconName.Robux },
		{ id = "settings", text = "Settings", icon = IconName.Gear, hasDivider = true },
	}
end

--- A rail with its own selection and a "Hide sidebar" row that toggles `collapsed`.
local function ControlledRail(props: {
	items: { NavigationRailItem } | () -> { NavigationRailItem },
	collapsed: BoolSource,
	collapsedLabels: (boolean | () -> boolean)?,
	header: any,
	footer: any,
	stickyHeader: (boolean | () -> boolean)?,
	stickyFooter: (boolean | () -> boolean)?,
	LayoutOrder: number?,
})
	local activeItemId = Vide.source("home" :: ItemId)
	return NavigationRail({
		items = props.items,
		activeItemId = activeItemId,
		onActivated = function(id: ItemId)
			activeItemId(id)
		end,
		isCollapsed = props.collapsed,
		collapsedLabels = props.collapsedLabels,
		header = props.header,
		footer = props.footer,
		stickyHeader = props.stickyHeader,
		stickyFooter = props.stickyFooter,
		LayoutOrder = props.LayoutOrder,
		footerItems = {
			{
				id = "toggle",
				text = "Hide sidebar",
				icon = IconName.Sidebar,
				onActivated = function()
					props.collapsed(not Vide.untrack(props.collapsed))
				end,
			},
		},
	})
end

--- Rails side by side, each under a caption.
local function Columns(columns: { { label: string, rail: () -> any } })
	local children = {}
	for index, column in columns do
		children[index] = VF.View({
			tag = "col gap-small size-0-full auto-x",
			LayoutOrder = index,
			children = {
				VF.Text({
					Text = column.label,
					tag = "auto-xy text-caption-small content-default",
					LayoutOrder = 1,
				}),
				VF.View({
					tag = "fill auto-x",
					LayoutOrder = 2,
					children = column.rail(),
				}),
			},
		})
	end
	return VF.View({
		tag = "row gap-xlarge size-full-full",
		children = children,
	})
end

local function PlaygroundStory(controls: { [string]: any })
	local collapsed = Vide.source(false)
	Vide.effect(function()
		collapsed(controls.isCollapsed() == true)
	end)

	return ControlledRail({
		items = function()
			return rows(controls.chatCount())
		end,
		collapsed = collapsed,
		collapsedLabels = controls.collapsedLabels,
		stickyHeader = controls.stickyHeader,
		stickyFooter = controls.stickyFooter,
		header = VF.Text({
			Text = "Logo",
			tag = "size-full-0 auto-y text-heading-small content-emphasis text-truncate-end",
		}),
	})
end

local function UsageStory()
	local activeItemId = Vide.source("home" :: ItemId)
	local isCollapsed = Vide.source(false)

	return NavigationRail({
		activeItemId = activeItemId,
		onActivated = function(id: ItemId)
			activeItemId(id)
		end,
		isCollapsed = isCollapsed,
		items = {
			{ id = "home", text = "Home", icon = IconName.House },
			{ id = "chat", text = "Chat", icon = IconName.SpeechBubbleRound, indicator = { value = 3 } },
			{ id = "marketplace", text = "Marketplace", icon = IconName.ShoppingBasket, sectionTitle = "Shop" },
		},
		footerItems = {
			{
				id = "toggle",
				text = "Hide sidebar",
				icon = IconName.Sidebar,
				onActivated = function()
					isCollapsed(not Vide.untrack(isCollapsed))
				end,
			},
		},
	})
end

local function SectionsStory()
	local items: { NavigationRailItem } = {
		{ id = "home", text = "Home", icon = IconName.House },
		{ id = "discover", text = "Discover", icon = IconName.Compass },
		{ id = "marketplace", text = "Marketplace", icon = IconName.ShoppingBasket, sectionTitle = "Shop" },
		{ id = "robux", text = "Robux", icon = IconName.Robux },
		{ id = "friends", text = "Friends", icon = IconName.ThreePeople, hasDivider = true },
		{
			id = "groups",
			text = "Groups",
			icon = IconName.TwoPeople,
			hasDivider = true,
			sectionTitle = "Social",
		},
	}
	return Columns({
		{
			label = "Expanded: section titles and dividers",
			rail = function()
				return ControlledRail({ items = items, collapsed = Vide.source(false) })
			end,
		},
		{
			label = "Collapsed: a title becomes a divider",
			rail = function()
				return ControlledRail({ items = items, collapsed = Vide.source(true) })
			end,
		},
	})
end

local function IndicatorsStory()
	local items: { NavigationRailItem } = {
		{ id = "home", text = "Home", icon = IconName.House, indicator = {} },
		{ id = "chat", text = "Chat", icon = IconName.SpeechBubbleRound, indicator = { value = 3 } },
		{ id = "friends", text = "Friends", icon = IconName.ThreePeople, indicator = { value = 12 } },
		{ id = "inbox", text = "Inbox", icon = IconName.Envelope, indicator = { value = 150 } },
	}
	return Columns({
		{
			label = "Expanded",
			rail = function()
				return ControlledRail({ items = items, collapsed = Vide.source(false) })
			end,
		},
		{
			label = "Collapsed",
			rail = function()
				return ControlledRail({ items = items, collapsed = Vide.source(true) })
			end,
		},
		{
			label = "Collapsed with labels",
			rail = function()
				return ControlledRail({ items = items, collapsed = Vide.source(true), collapsedLabels = true })
			end,
		},
	})
end

local function CollapsedLabelsStory()
	return Columns({
		{
			label = "collapsedLabels, expanded",
			rail = function()
				return ControlledRail({ items = rows(3), collapsed = Vide.source(false), collapsedLabels = true })
			end,
		},
		{
			label = "collapsedLabels, collapsed",
			rail = function()
				return ControlledRail({ items = rows(3), collapsed = Vide.source(true), collapsedLabels = true })
			end,
		},
	})
end

local function HeaderFooterStory(controls: { [string]: any })
	local function rail(collapsed: boolean): any
		return ControlledRail({
			items = rows(3),
			collapsed = Vide.source(collapsed),
			stickyHeader = controls.stickyHeader,
			stickyFooter = controls.stickyFooter,
			header = VF.Button({
				text = if collapsed then "" else "New",
				icon = IconName.PlusLarge,
				variant = ButtonVariant.Emphasis,
				onActivated = foundation.action("New"),
			}),
			footer = VF.View({
				tag = "col gap-xsmall size-full-0 auto-y padding-small radius-medium bg-shift-200",
				children = VF.Text({
					Text = if collapsed then "Pro" else "Upgrade to Pro",
					tag = "size-full-0 auto-y text-body-small content-emphasis text-truncate-end",
				}),
			}),
		})
	end
	return Columns({
		{
			label = "Expanded (sticky header and footer follow the controls)",
			rail = function()
				return rail(false)
			end,
		},
		{
			label = "Collapsed",
			rail = function()
				return rail(true)
			end,
		},
	})
end

local function IconsStory()
	local items: { NavigationRailItem } = {
		{ id = "home", text = "Selected icon", icon = IconName.House, selectedIcon = IconName.Star },
		{ id = "image", text = "Image", icon = { type = "Image", image = SAMPLE_IMAGE } },
		{ id = "avatar", text = "Avatar", icon = { type = "Avatar", userId = AVATAR_USER_ID }, indicator = {} },
		{
			id = "variant",
			text = "Icon variant",
			icon = { name = IconName.Heart, variant = IconVariant.Filled } :: any,
		},
	}
	return Columns({
		{
			label = "Expanded",
			rail = function()
				return ControlledRail({ items = items, collapsed = Vide.source(false) })
			end,
		},
		{
			label = "Collapsed",
			rail = function()
				return ControlledRail({ items = items, collapsed = Vide.source(true) })
			end,
		},
	})
end

return foundation.sections({
	summary = "NavigationRail is the primary vertical navigation for landscape viewports. It is controlled: pass activeItemId and isCollapsed, and handle navigation in onActivated.",
	controls = {
		isCollapsed = false,
		collapsedLabels = false,
		stickyHeader = false,
		stickyFooter = false,
		chatCount = 3,
	},
	sections = {
		{ name = "Playground", story = PlaygroundStory },
		{ name = "Usage", story = UsageStory },
		{
			name = "Sections",
			summary = "sectionTitle starts a named section and becomes a divider while collapsed; hasDivider draws a line.",
			story = SectionsStory,
		},
		{
			name = "Indicators",
			summary = "A dot (indicator = {}) or a count; counts above 99 show as 99+.",
			story = IndicatorsStory,
		},
		{
			name = "Collapsed labels",
			summary = "collapsedLabels draws a caption under each icon while collapsed, instead of tooltips.",
			story = CollapsedLabelsStory,
		},
		{ name = "Header and footer", story = HeaderFooterStory },
		{ name = "Icons", story = IconsStory },
	},
})
