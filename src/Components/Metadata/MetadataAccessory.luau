local Vide = require("../../Packages/Vide")

local AccessoryType = require("../../Enums/AccessoryType")
local AvatarIcon = require("../AvatarIcon")
local Icon = require("../Icon")
local Types = require("../Types")
local View = require("../View")
local named = require("../../Utility/named")
local useMetadataVariants = require("./useMetadataVariants")

type MetadataAccessoryVariant = useMetadataVariants.MetadataAccessoryVariant
type IconAccessoryConfig = Types.IconAccessoryConfig
type AvatarAccessoryConfig = Types.AvatarAccessoryConfig
type MetadataAccessory = IconAccessoryConfig | AvatarAccessoryConfig

export type MetadataAccessoryProps = {
	-- Icon name, icon config or avatar config; nothing shows while it reads nil.
	config: () -> (string | MetadataAccessory)?,
	variant: () -> MetadataAccessoryVariant,
	LayoutOrder: number,
	testId: string,
}

type AccessoryKind = "Avatar" | "Icon"

local function toAccessory(config: (string | MetadataAccessory)?): MetadataAccessory?
	if config == nil then
		return nil
	end
	return if type(config) == "string" then { iconName = config } :: MetadataAccessory else config
end

local function kindOf(accessory: MetadataAccessory?): AccessoryKind?
	if accessory == nil then
		return nil
	end
	return if accessory.type == AccessoryType.Avatar then "Avatar" else "Icon"
end

--- An icon or avatar beside a metadata item. Returns a source of the instance, rebuilt when the accessory changes
--- kind; name it with `named`.
local function MetadataAccessoryElement(props: MetadataAccessoryProps): () -> any
	local accessory = Vide.derive(function()
		return toAccessory(props.config())
	end)

	--! Bindings can read a new accessory once before the switch removes their branch, so each branch keeps the
	--! last accessory of its own kind.
	local function latest(kind: AccessoryKind): () -> any
		local last: any = Vide.untrack(accessory)
		return function()
			local current = accessory()
			if kindOf(current) == kind then
				last = current
			end
			return last
		end
	end

	return Vide.switch(function(): AccessoryKind?
		return kindOf(accessory())
	end)({
		Avatar = function()
			local config = latest("Avatar")
			return View({
				tag = function()
					return props.variant().avatarTag
				end,
				LayoutOrder = props.LayoutOrder,
				children = named(
					"Avatar",
					AvatarIcon({
						userId = function(): number
							return (config() :: AvatarAccessoryConfig).userId
						end,
						size = function()
							return props.variant().avatarSize
						end,
						testId = props.testId,
					})
				),
			})
		end,
		Icon = function()
			local config = latest("Icon")
			return Icon({
				name = function(): string
					return (config() :: IconAccessoryConfig).iconName
				end,
				variant = function()
					return (config() :: IconAccessoryConfig).iconVariant :: any
				end,
				size = function()
					return props.variant().iconSize
				end,
				style = function()
					return props.variant().style
				end,
				LayoutOrder = props.LayoutOrder,
				testId = props.testId,
			})
		end,
	})
end

return MetadataAccessoryElement
