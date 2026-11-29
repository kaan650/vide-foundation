local Vide = require("../../Packages/Vide")

local BuilderIcons = require("../../Packages/BuilderIcons")

local Badge = require("../Badge")
local Icon = require("../Icon")
local IconSize = require("../../Enums/IconSize")
local Image = require("../Image")
local StatusIndicator = require("../StatusIndicator")
local StatusIndicatorShape = require("../../Enums/StatusIndicatorShape")
local StatusIndicatorVariant = require("../../Enums/StatusIndicatorVariant")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local getIconScale = require("../../Utility/getIconScale")
local iconMigrationUtils = require("../../Utility/iconMigrationUtils")

type IconSize = IconSize.IconSize
type IconVariant = BuilderIcons.IconVariant
type StatusIndicatorShape = StatusIndicatorShape.StatusIndicatorShape
type StatusIndicatorVariant = StatusIndicatorVariant.StatusIndicatorVariant
type ColorStyleValue = Types.ColorStyleValue
type Value<T> = Types.Value<T>

export type TabsAccessory = Types.IconAccessoryConfig | Types.BadgeAccessoryConfig | Types.StatusIndicatorAccessoryConfig

type LegacyIcon = {
	name: string,
	variant: IconVariant?,
}

type LegacyIndicator = {
	variant: StatusIndicatorVariant?,
	shape: StatusIndicatorShape?,
	value: Value<number?>?,
	max: number?,
}

export type TabItemAccessoryProps = {
	-- The resolved accessory; nil renders nothing.
	accessory: () -> TabsAccessory?,
	-- Foreground color for an icon accessory.
	contentStyle: () -> ColorStyleValue,
	-- Icon size, cascaded from the tab.
	iconSize: () -> IconSize,
	LayoutOrder: number,
	testId: string,
}

type Kind = "Badge" | "StatusIndicator" | "Glyph" | "Image"

local function iconAccessory(name: string, variant: IconVariant?): TabsAccessory
	return { iconName = name, iconVariant = variant } :: Types.IconAccessoryConfig
end

--- The tab's leading and trailing accessories. The deprecated `icon` and `indicator` win over `leading` and
--- `trailing`; a string is an icon name.
local function resolve(
	leading: (string | TabsAccessory)?,
	trailing: (string | TabsAccessory)?,
	icon: (string | LegacyIcon)?,
	indicator: LegacyIndicator?
): (TabsAccessory?, TabsAccessory?)
	local resolvedLeading: TabsAccessory? = if icon ~= nil
		then if typeof(icon) == "string" then iconAccessory(icon) else iconAccessory(icon.name, icon.variant)
		elseif typeof(leading) == "string" then iconAccessory(leading)
		else leading

	local resolvedTrailing: TabsAccessory? = if indicator ~= nil
		then {
			type = "StatusIndicator",
			variant = indicator.variant,
			shape = indicator.shape,
			value = indicator.value :: any,
			max = indicator.max,
		}
		elseif typeof(trailing) == "string" then iconAccessory(trailing)
		else trailing

	return resolvedLeading, resolvedTrailing
end

--- What the accessory renders as; nil when it is an image with no intrinsic size, which renders nothing.
local function kindOf(accessory: TabsAccessory?, iconSize: IconSize): Kind?
	if accessory == nil then
		return nil
	elseif accessory.type == "Badge" then
		return "Badge"
	elseif accessory.type == "StatusIndicator" then
		return "StatusIndicator"
	elseif iconMigrationUtils.isBuilderOrMigratedIcon(accessory.iconName) then
		return "Glyph"
	end
	return if getIconScale(accessory.iconName, iconSize) then "Image" else nil
end

--- One accessory of a tab: an icon, an image, a badge or a status indicator. Returns a source of the instance (nil
--- without one), rebuilt when the accessory changes kind. Name it with `named`.
local function TabItemAccessory(props: TabItemAccessoryProps): () -> any
	local accessory = props.accessory

	local function kind(): Kind?
		return kindOf(accessory(), props.iconSize())
	end

	--! Bindings can read a new accessory once before the switch removes their branch, so each branch keeps the
	--! last accessory of its own kind.
	local function latest(ownKind: Kind): () -> any
		local last: any = Vide.untrack(accessory)
		return function()
			local current = accessory()
			if kindOf(current, props.iconSize()) == ownKind then
				last = current
			end
			return last
		end
	end

	local function field(current: () -> any, key: string): () -> any
		return function()
			return Value.read(current()[key])
		end
	end

	return Vide.switch(kind)({
		Badge = function()
			local current = latest("Badge")
			return Badge({
				text = field(current, "text"),
				icon = field(current, "icon"),
				variant = field(current, "variant"),
				LayoutOrder = props.LayoutOrder,
				testId = props.testId,
			})
		end,
		StatusIndicator = function()
			local current = latest("StatusIndicator")
			return StatusIndicator({
				value = field(current, "value"),
				variant = field(current, "variant"),
				shape = field(current, "shape"),
				max = field(current, "max"),
				LayoutOrder = props.LayoutOrder,
				testId = props.testId,
			})
		end,
		Glyph = function()
			local current = latest("Glyph")
			local function normalized(): iconMigrationUtils.NormalizedIconName
				local config: Types.IconAccessoryConfig = current()
				return if iconMigrationUtils.isMigrated(config.iconName)
					then iconMigrationUtils.normalizeIconName(config.iconName)
					else { name = config.iconName, variant = config.iconVariant }
			end
			return Icon({
				name = function()
					return normalized().name
				end,
				variant = function()
					return normalized().variant :: any
				end,
				size = props.iconSize,
				style = props.contentStyle,
				LayoutOrder = props.LayoutOrder,
				testId = props.testId,
			})
		end,
		Image = function()
			local current = latest("Image")
			local function scale(): (Vector2?, number)
				return getIconScale(current().iconName, props.iconSize())
			end
			return Image({
				Image = function()
					return current().iconName
				end,
				Size = function()
					local intrinsicSize = scale()
					return if intrinsicSize then UDim2.fromOffset(intrinsicSize.X, intrinsicSize.Y) else UDim2.new()
				end,
				imageStyle = props.contentStyle,
				scale = function()
					local _, iconScale = scale()
					return iconScale
				end,
				LayoutOrder = props.LayoutOrder,
				testId = props.testId,
			})
		end,
	})
end

return {
	resolve = resolve,
	TabItemAccessory = TabItemAccessory,
}
