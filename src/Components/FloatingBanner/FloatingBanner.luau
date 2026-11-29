local Vide = require("../../Packages/Vide")

local Banner = require("../Banner")
local BannerTypes = require("../Banner/Banner")
local InternalFloatingElement = require("../InternalFloatingElement")
local Types = require("../Types")
local Value = require("../../Utility/Value")
local View = require("../View")
local named = require("../../Utility/named")

local BannerSize = require("../../Enums/BannerSize")
local CardDensity = require("../../Enums/CardDensity")
local ElevationLayer = require("../../Enums/ElevationLayer")
local ScreenRegion = require("../../Providers/ScreenRegion/ScreenRegion")
local ScreenRegionKind = require("../../Providers/ScreenRegion/ScreenRegionKind")

local withCommonProps = require("../../Utility/withCommonProps")
local withDefaults = require("../../Utility/withDefaults")

type BannerThumbnail = BannerTypes.BannerThumbnail
type InternalFloatingElementProps = InternalFloatingElement.InternalFloatingElementProps
type Value<T> = Types.Value<T>

-- Floating banners always use the small, compact banner layout.
export type FloatingBannerProps = {
	-- Whether the banner is open. Switching to false plays the exit transition before the banner unmounts. Only one banner shows at the bottom of the screen at a time: the newest open banner shows, and the rest wait and return in turn. Pressing the close button or primary action takes the banner out of the queue; set this to false and back to true to show it again.
	isOpen: Value<boolean>,
	-- Called once the banner has closed and its exit transition has finished: closed by its owner or acted on by the user. Not called while it waits behind another banner.
	onCloseComplete: (() -> ())?,
	-- Primary heading of the banner.
	title: Value<string?>?,
	-- Supporting copy under the title.
	description: Value<string?>?,
	-- Leading thumbnail.
	thumbnail: Value<BannerThumbnail?>?,
	-- Optional primary action. Makes the whole banner pressable and shows a trailing chevron.
	actions: {
		-- Primary action. Activates the banner.
		primary: {
			-- Called when the primary action is activated.
			onActivated: () -> (),
		}?,
	}?,
	-- Shows a close button when there is no primary action. Called when the close button is pressed.
	onClose: (() -> ())?,
	-- Receives the banner's content column when it mounts and nil when it unmounts.
	ref: ((content: GuiObject?) -> ())?,
} & Types.CommonProps

local defaultProps = {
	testId = "--foundation-floating-banner",
}

--- A small, compact Banner pinned to the bottom of the screen, above page content and below drawers, sheets and
--- dialogs. It fades and rises in while `isOpen` is true, and fades and drops out before unmounting. `actions` and
--- `onClose` are read once. Returns the in-place content as a source, nil while it is in the overlay.
local function FloatingBanner(floatingBannerProps: FloatingBannerProps): () -> any
	local props = withDefaults(floatingBannerProps, defaultProps)
	local testId = props.testId

	local function isOpen(): boolean
		return Value.read(props.isOpen) == true
	end

	--* Pressing the close button or primary action takes the banner out of the screen region's queue, even if the
	--* owner keeps it open. Reopening it after a close puts it back.
	local hasActed = Vide.source(false)
	Vide.effect(function()
		if not isOpen() then
			hasActed(false)
		end
	end)

	local primary = if props.actions then props.actions.primary else nil
	local onPrimaryActivated = if primary
		then function()
			hasActed(true)
			primary.onActivated()
		end
		else nil
	local onClose = props.onClose
	local handleClose = if onClose
		then function()
			hasActed(true)
			onClose()
		end
		else nil

	local function Fill(): GuiObject
		local fill = View({
			LayoutOrder = 1,
			tag = "shadow-overlay-100 size-full-0 auto-y radius-medium bg-surface-200",
			testId = `{testId}--fill`,
			children = named(
				"Banner",
				Banner({
					size = BannerSize.Small,
					density = CardDensity.Compact,
					title = props.title,
					description = props.description,
					thumbnail = props.thumbnail,
					actions = if onPrimaryActivated then { primary = { onActivated = onPrimaryActivated } } else nil,
					onClose = handleClose,
					testId = `{testId}--banner`,
				})
			),
		})
		fill.Name = "Fill"
		return fill
	end

	return InternalFloatingElement(withCommonProps(
		props,
		{
			isOpen = function()
				return isOpen() and not hasActed()
			end,
			onCloseComplete = props.onCloseComplete,
			layer = ElevationLayer.Floating,
			queue = { region = ScreenRegion.Bottom, kind = ScreenRegionKind.FloatingBanner },
			ref = props.ref,
			children = Fill,
		} :: InternalFloatingElementProps
	))
end

return FloatingBanner
