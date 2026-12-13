local Vide = require("../../../Packages/Vide")

local BuilderIcons = require("../../../Packages/BuilderIcons")

local AccessoryType = require("../../../Enums/AccessoryType")
local Avatar = require("../../Avatar")
local AvatarSize = require("../../../Enums/AvatarSize")
local ColorNamespace = require("../../../Enums/ColorNamespace")
local Icon = require("../../Icon")
local IconSize = require("../../../Enums/IconSize")
local Image = require("../../Image")
local PresentationContext = require("../../../Providers/Style/PresentationContext")
local Types = require("../../Types")
local iconMigrationUtils = require("../../../Utility/iconMigrationUtils")

local IconVariant = BuilderIcons.IconVariant

type IconSize = IconSize.IconSize
type IconVariant = BuilderIcons.IconVariant
type ColorStyleValue = Types.ColorStyleValue

--* Foundation's BuilderIcons config also declares `type: nil`, which makes the solver reject a `{ name, variant }`
--* literal, so it is left out here.
export type NavigationRailItemIcon = string | {
	-- BuilderIcons name.
	name: string,
	-- BuilderIcons weight. Defaults to filled while selected and regular otherwise.
	variant: IconVariant?,
} | {
	-- Asset id or Foundation image key, drawn at the icon size.
	image: string,
	-- Selects an image for the leading slot.
	type: "Image",
} | Types.AvatarAccessoryConfig

type NavigationRailItemIconProps = {
	icon: () -> NavigationRailItemIcon,
	isActive: () -> boolean,
	size: IconSize,
	style: () -> ColorStyleValue,
	testId: string,
}

type Kind = "Image" | "Avatar" | "Icon"

local ICON_PRESENTATION: PresentationContext.PresentationContextValue = {
	isIconSize = true,
	colorNamespace = ColorNamespace.Color,
}

local function kindOf(icon: NavigationRailItemIcon): Kind?
	if typeof(icon) == "table" then
		local iconType = (icon :: any).type
		if iconType == "Image" then
			return "Image"
		elseif iconType == AccessoryType.Avatar then
			return "Avatar"
		end
		return if (icon :: any).name ~= nil then "Icon" else nil
	elseif typeof(icon) == "string" then
		return "Icon"
	end
	return nil
end

--- A rail row's glyph: a BuilderIcons icon (filled while selected), an image, or an avatar. Returns a source of the
--- instance, rebuilt when the icon changes kind.
local function NavigationRailItemIcon(props: NavigationRailItemIconProps): () -> any
	--! Bindings can read a new icon once before the switch removes their branch, so each branch keeps the last icon
	--! of its own kind.
	local function latest(kind: Kind): () -> any
		local last: any = Vide.untrack(props.icon)
		return function()
			local current = props.icon()
			if kindOf(current) == kind then
				last = current
			end
			return last
		end
	end

	return Vide.switch(function(): Kind?
		return kindOf(props.icon())
	end)({
		Image = function()
			local icon = latest("Image")
			local image = Image({
				Image = function(): string
					return icon().image
				end,
				ScaleType = Enum.ScaleType.Crop,
				tag = "size-600-600 radius-small",
				testId = props.testId,
			})
			image.Name = "Children"
			return image
		end,
		Avatar = function()
			local icon = latest("Avatar")
			local avatar = PresentationContext.context(ICON_PRESENTATION, function()
				return Avatar({
					userId = function(): number
						return icon().userId
					end,
					size = AvatarSize.Large,
					testId = props.testId,
				})
			end)
			avatar.Name = "Avatar"
			return avatar
		end,
		Icon = function()
			local icon = latest("Icon")
			local function name(): string
				local current = icon()
				return if typeof(current) == "string" then current else current.name
			end
			local glyph = Icon({
				name = name,
				variant = function(): IconVariant?
					local current = icon()
					local variant = if typeof(current) == "table" then current.variant else nil
					return variant
						or if props.isActive() and iconMigrationUtils.isBuilderOrMigratedIcon(name())
							then IconVariant.Filled
							else nil
				end :: any,
				size = props.size,
				style = props.style,
				testId = props.testId,
			})
			--* Unkeyed children of a View render under its "Children" key in React.
			glyph.Name = "Children"
			return glyph
		end,
	})
end

return NavigationRailItemIcon
