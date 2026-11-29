local Vide = require("@game/ReplicatedStorage/Packages/Vide")

local foundation = require("../foundation")
local VF = foundation.VF
local UILabs = foundation.UILabs

local OnCloseCallbackReason = require("@game/ReplicatedStorage/Packages/VideFoundation/Enums/OnCloseCallbackReason")
local SwipeBehavior = require("@game/ReplicatedStorage/Packages/VideFoundation/Enums/SwipeBehavior")

type OnCloseCallbackReason = OnCloseCallbackReason.OnCloseCallbackReason

local IconName = VF.Enums.IconName

local NAV_ITEMS: { { title: string, icon: string } } = {
	{ title = "Home", icon = IconName.House },
	{ title = "Discover", icon = IconName.Compass },
	{ title = "Avatar", icon = IconName.Person },
	{ title = "Friends", icon = IconName.TwoPeople },
	{ title = "Marketplace", icon = IconName.ShoppingCart },
	{ title = "Notifications", icon = IconName.Bell },
}

local function Header(close: () -> ())
	return VF.View({
		tag = "row align-y-center gap-small padding-medium size-full-0 auto-y",
		children = {
			VF.Text({
				LayoutOrder = 1,
				Text = "Navigation",
				tag = "fill auto-y text-heading-small text-align-x-left content-emphasis",
			}),
			VF.IconButton({
				LayoutOrder = 2,
				icon = IconName.X,
				onActivated = close,
			}),
		},
	})
end

local function Footer(close: () -> ())
	return VF.View({
		tag = "col padding-medium size-full-0 auto-y",
		children = VF.Button({
			text = "Settings",
			icon = IconName.Gear,
			onActivated = close,
		}),
	})
end

local function NavList(count: number, select: (title: string) -> ())
	return VF.List.Root({
		children = function()
			local items = {}
			for i = 1, count do
				local entry = NAV_ITEMS[(i - 1) % #NAV_ITEMS + 1]
				local title = if count > #NAV_ITEMS then `{entry.title} {i}` else entry.title
				table.insert(
					items,
					VF.List.Item({
						LayoutOrder = i,
						leading = entry.icon,
						title = title,
						onActivated = function()
							select(title)
						end,
					})
				)
			end
			return items
		end,
	})
end

local function Drawer(props: {
	isOpen: Vide.Source<boolean>,
	swipe: any,
	width: any,
	items: number?,
	hasHeader: boolean?,
	hasFooter: boolean?,
})
	local function close()
		props.isOpen(false)
	end

	return VF.NavigationDrawer({
		isOpen = function()
			return props.isOpen()
		end,
		swipe = props.swipe,
		width = props.width,
		onOpen = function()
			props.isOpen(true)
		end,
		onClose = function(reason: OnCloseCallbackReason)
			print(`[Story] NavigationDrawer onClose: {reason}`)
			close()
		end,
		onOpenComplete = foundation.action("NavigationDrawer onOpenComplete"),
		onCloseComplete = foundation.action("NavigationDrawer onCloseComplete"),
		header = if props.hasHeader ~= false
			then function()
				return Header(close)
			end
			else nil,
		footer = if props.hasFooter ~= false
			then function()
				return Footer(close)
			end
			else nil,
		children = function()
			return NavList(props.items or #NAV_ITEMS, function(title: string)
				print(`[Story] NavigationDrawer item: {title}`)
				close()
			end)
		end,
	})
end

local function OpenButton(text: string, isOpen: Vide.Source<boolean>, layoutOrder: number?)
	return VF.Button({
		LayoutOrder = layoutOrder,
		text = text,
		onActivated = function()
			isOpen(true)
		end,
	})
end

return foundation.sections({
	summary = "A NavigationDrawer is a left-edge overlay for app navigation. `header`, `footer`, and `children` are full bleed, so put any padding on the slot content. It sits on the Drawer elevation layer, so a Sheet or Dialog opened over it covers it.",
	controls = {
		swipe = UILabs.Choose({
			SwipeBehavior.OpenAndDismiss,
			SwipeBehavior.Open,
			SwipeBehavior.Dismiss,
			foundation.NONE,
		}),
		width = 320,
	},
	sections = {
		{
			name = "Playground",
			story = function(controls)
				local isOpen = Vide.source(false)
				return {
					OpenButton("Open Navigation Drawer", isOpen),
					Drawer({
						isOpen = isOpen,
						swipe = foundation.orNil(controls.swipe),
						width = controls.width,
					}),
				}
			end,
		},
		{
			name = "Scrolling Body",
			summary = "The body scrolls between the pinned header and footer.",
			story = function(controls)
				local isOpen = Vide.source(false)
				return {
					OpenButton("Open Navigation Drawer", isOpen),
					Drawer({
						isOpen = isOpen,
						swipe = foundation.orNil(controls.swipe),
						width = controls.width,
						items = 24,
					}),
				}
			end,
		},
		{
			name = "Body Only",
			summary = "Without a header or footer the body fills the drawer.",
			story = function(controls)
				local isOpen = Vide.source(false)
				return {
					OpenButton("Open Navigation Drawer", isOpen),
					Drawer({
						isOpen = isOpen,
						swipe = foundation.orNil(controls.swipe),
						width = controls.width,
						hasHeader = false,
						hasFooter = false,
					}),
				}
			end,
		},
		{
			name = "Widths",
			summary = "Width is in design pixels and scales with the UI scale. A narrow screen keeps a strip of the backdrop.",
			story = function(controls)
				local isOpen = Vide.source(false)
				local width = Vide.source(320)
				local buttons = {}
				for i, value in { 240, 320, 400 } do
					table.insert(
						buttons,
						VF.Button({
							LayoutOrder = i,
							text = `Width {value}`,
							onActivated = function()
								width(value)
								isOpen(true)
							end,
						})
					)
				end
				return {
					VF.View({
						tag = "row gap-medium auto-xy",
						children = buttons,
					}),
					Drawer({
						isOpen = isOpen,
						swipe = foundation.orNil(controls.swipe),
						width = function()
							return width()
						end,
					}),
				}
			end,
		},
	},
})
