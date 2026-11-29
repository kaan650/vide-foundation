local foundation = require("../foundation")
local VF = foundation.VF
local Dash = foundation.Dash
local UILabs = foundation.UILabs

local UserPresence = require("@game/ReplicatedStorage/Packages/VideFoundation/Enums/UserPresence")

type UserPresence = UserPresence.UserPresence

local IconName = VF.Enums.IconName

local USER_ID = 24813339
local TILE_WIDTH = 80
local SIZES = { 40, 48, 64, 80, 96 }

local PRESENCE_ORDER: { UserPresence } = {
	UserPresence.None,
	UserPresence.Away,
	UserPresence.Active,
	UserPresence.InExperience,
}

local function Labeled(props: { label: string, LayoutOrder: number, width: number, children: any })
	return VF.View({
		tag = "col gap-small auto-y",
		Size = UDim2.fromOffset(props.width, 0),
		LayoutOrder = props.LayoutOrder,
		children = {
			VF.View({
				tag = "size-full-0 auto-y",
				LayoutOrder = 1,
				children = props.children,
			}),
			VF.Text({
				Text = props.label,
				tag = "size-full-0 auto-y text-caption-small text-align-x-center content-muted",
				LayoutOrder = 2,
			}),
		},
	})
end

local function Row(children: { any })
	return VF.View({
		tag = "row gap-large auto-xy align-y-top",
		children = children,
	})
end

local function PlaygroundStory(controls: { [string]: any })
	--* Whether the tile has onActivated decides its root class, so toggling it builds the tile again.
	return foundation.rebuildOn(controls.interactive, function(interactive: boolean)
		return VF.TilePlayer({
			userId = controls.userId,
			userPresence = controls.userPresence,
			includeProfileFrame = controls.includeProfileFrame,
			title = controls.title,
			metadata = function(): string?
				local text: string = controls.metadata()
				return if text == "" then nil else text
			end,
			onActivated = if interactive then foundation.action("TilePlayer activated") else nil,
			Size = function()
				return UDim2.fromOffset(controls.width(), 0)
			end,
		})
	end)
end

local function PresenceStory()
	local tiles = {}
	for index, userPresence in PRESENCE_ORDER do
		tiles[index] = Labeled({
			label = userPresence,
			LayoutOrder = index,
			width = TILE_WIDTH,
			children = VF.TilePlayer({
				userId = USER_ID,
				userPresence = userPresence,
				title = "DisplayName",
				metadata = "@username",
				onActivated = foundation.action(userPresence),
			}),
		})
	end
	return Row(tiles)
end

local function SizesStory()
	local tiles = {}
	for index, width in SIZES do
		tiles[index] = Labeled({
			label = `{width}px`,
			LayoutOrder = index,
			width = width,
			children = VF.TilePlayer({
				userId = USER_ID,
				userPresence = UserPresence.Active,
				title = "DisplayName",
				onActivated = foundation.action(`{width}px`),
			}),
		})
	end
	return Row(tiles)
end

--* A friends carousel: TileIcon's height hugs its content like TilePlayer's, so both line up at the same width.
local function CarouselStory()
	local tiles = {
		Labeled({
			label = "TileIcon",
			LayoutOrder = 1,
			width = TILE_WIDTH,
			children = VF.TileIcon({
				icon = IconName.PersonPlus,
				label = "Add Friends",
				onActivated = foundation.action("Add Friends"),
			}),
		}),
	}
	for index, userPresence in PRESENCE_ORDER do
		table.insert(
			tiles,
			Labeled({
				label = "TilePlayer",
				LayoutOrder = index + 1,
				width = TILE_WIDTH,
				children = VF.TilePlayer({
					userId = USER_ID,
					userPresence = userPresence,
					title = "DisplayName",
					metadata = if userPresence == UserPresence.InExperience then "Experience name" else "@username",
					onActivated = foundation.action(`Player {index}`),
				}),
			})
		)
	end
	return Row(tiles)
end

return foundation.sections({
	summary = "TilePlayer shows one player as a tile: a circular avatar with presence, the player's display name, and an optional metadata line.",
	controls = {
		userId = USER_ID,
		userPresence = UILabs.Choose(Dash.values(UserPresence :: any)),
		includeProfileFrame = false,
		title = "DisplayName",
		metadata = "@username",
		width = 96,
		interactive = true,
	},
	sections = {
		{ name = "Playground", story = PlaygroundStory },
		{ name = "Presence", story = PresenceStory },
		{ name = "Sizes", story = SizesStory },
		{ name = "Carousel", story = CarouselStory },
	},
})
