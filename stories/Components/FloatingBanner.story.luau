local Vide = require("@game/ReplicatedStorage/Packages/Vide")

local foundation = require("../foundation")
local VF = foundation.VF
local UILabs = foundation.UILabs

local UserPresence = require("@game/ReplicatedStorage/Packages/VideFoundation/Enums/UserPresence")

local IconName = VF.Enums.IconName

local SAMPLE_IMAGE = Content.fromAssetId(78323814447735).Uri :: string
local SAMPLE_USER_ID = 156

local THUMBNAIL_OPTIONS = { "None", "Avatar", "Image", "Icon", "Slot" }

local TITLE = "Title"
local DESCRIPTION = "Description"

local function thumbnail(kind: string): any
	if kind == "Avatar" then
		return { type = "Avatar", userId = SAMPLE_USER_ID, userPresence = UserPresence.InExperience }
	elseif kind == "Image" then
		return { type = "Image", image = SAMPLE_IMAGE }
	elseif kind == "Icon" then
		return { type = "Icon", icon = IconName.Diamond }
	elseif kind == "Slot" then
		return {
			type = "Slot",
			children = VF.Text({
				Text = "99+",
				tag = "auto-xy text-title-large content-emphasis",
			}),
		}
	end
	return nil
end

local function ToggleButton(isOpen: Vide.Source<boolean>)
	return VF.Button({
		text = function()
			return if isOpen() then "Close banner" else "Open banner"
		end,
		onActivated = function()
			isOpen(not Vide.untrack(isOpen))
		end,
	})
end

local function PlaygroundStory(controls: { [string]: any })
	local isOpen = Vide.source(true)

	local function optional(control: () -> string): () -> string?
		return function()
			local value = control()
			return if value ~= "" then value else nil
		end
	end

	--* The actions and the thumbnail (a Slot holds an instance) are read once, so changing one builds the banner again.
	local key = function(): string
		return `{controls.primary()}|{controls.close()}|{controls.thumbnail()}`
	end

	return {
		ToggleButton(isOpen),
		foundation.rebuildOn(key, function()
			--* FloatingBanner returns its in-place content as a source, which is a valid child.
			return VF.FloatingBanner({
				isOpen = isOpen,
				title = optional(controls.title),
				description = optional(controls.description),
				thumbnail = thumbnail(controls.thumbnail()),
				actions = if controls.primary()
					then { primary = { onActivated = foundation.action("primary") } }
					else nil,
				onClose = if controls.close()
					then function()
						isOpen(false)
					end
					else nil,
				onCloseComplete = foundation.action("onCloseComplete"),
			}) :: any
		end),
	}
end

local function UsageStory()
	local isOpen = Vide.source(true)

	return {
		ToggleButton(isOpen),
		VF.FloatingBanner({
			isOpen = isOpen,
			title = TITLE,
			description = DESCRIPTION,
			onClose = function()
				isOpen(false)
			end,
		}),
	}
end

local function ThumbnailsStory()
	local selected = Vide.source("Avatar")
	local buttons = {}
	local banners = {}
	for index, kind in THUMBNAIL_OPTIONS do
		buttons[index] = VF.Button({
			LayoutOrder = index,
			text = kind,
			onActivated = function()
				selected(kind)
			end,
		})
		banners[index] = VF.FloatingBanner({
			isOpen = function()
				return selected() == kind
			end,
			title = TITLE,
			description = `{kind} thumbnail`,
			thumbnail = thumbnail(kind),
			onClose = function()
				selected("")
			end,
		})
	end

	return {
		VF.View({
			tag = "row gap-small auto-xy",
			children = buttons,
		}),
		banners,
	}
end

local function ActionsStory()
	local selected = Vide.source("Close")

	local function open(kind: string)
		return VF.Button({
			text = kind,
			onActivated = function()
				selected(kind)
			end,
		})
	end
	local function close()
		selected("")
	end
	local function isSelected(kind: string): () -> boolean
		return function()
			return selected() == kind
		end
	end

	return {
		VF.View({
			tag = "row gap-small auto-xy",
			children = {
				open("Close"),
				open("Primary action"),
				open("Primary action and close"),
			},
		}),
		VF.FloatingBanner({
			isOpen = isSelected("Close"),
			title = TITLE,
			description = "Shows a close button.",
			thumbnail = thumbnail("Icon"),
			onClose = close,
		}),
		VF.FloatingBanner({
			isOpen = isSelected("Primary action"),
			title = TITLE,
			description = "The whole banner is pressable and shows a chevron.",
			thumbnail = thumbnail("Icon"),
			actions = { primary = { onActivated = foundation.action("primary") } },
		}),
		VF.FloatingBanner({
			isOpen = isSelected("Primary action and close"),
			title = TITLE,
			description = "The primary action hides the close button.",
			thumbnail = thumbnail("Icon"),
			actions = { primary = { onActivated = foundation.action("primary") } },
			onClose = close,
		}),
	}
end

return foundation.sections({
	summary = "FloatingBanner pins a small, compact Banner to the bottom of the screen. It fades and rises in on open, "
		.. "and fades and drops out on close.",
	controls = {
		title = TITLE,
		description = DESCRIPTION,
		primary = false,
		close = true,
		thumbnail = UILabs.Choose(THUMBNAIL_OPTIONS),
	},
	sections = {
		{ name = "Playground", story = PlaygroundStory },
		{
			name = "Usage",
			summary = "Controlled: keep it mounted and toggle `isOpen`, so the exit transition can play.",
			story = UsageStory,
		},
		{ name = "Thumbnails", story = ThumbnailsStory },
		{
			name = "Actions",
			summary = "Pressing the close button or the primary action closes the banner until `isOpen` is set to false "
				.. "and back to true.",
			story = ActionsStory,
		},
	},
})
