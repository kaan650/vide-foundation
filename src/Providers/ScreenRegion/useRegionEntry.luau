local ScreenRegion = require("./ScreenRegion")
local ScreenRegionKind = require("./ScreenRegionKind")
local Types = require("../../Components/Types")
local Value = require("../../Utility/Value")

type ScreenRegion = ScreenRegion.ScreenRegion
type ScreenRegionKind = ScreenRegionKind.ScreenRegionKind
type Value<T> = Types.Value<T>

export type RegionEntryState = {
	-- The entry may be shown now.
	isVisible: () -> boolean,
	-- The entry was displaced for good and should ask its owner to close it.
	isDismissed: () -> boolean,
}

export type RegionEntryOptions = {
	-- Kind the region policy applies to the entry.
	kind: ScreenRegionKind,
	-- Whether the owner wants the entry shown.
	isOpen: Value<boolean>,
}

local function never(): boolean
	return false
end

--- Registers one item with a screen region and returns whether the region lets it show. Without a region or a
--- provider, the item shows whenever it is open.
local function useRegionEntry(_region: ScreenRegion?, options: RegionEntryOptions): RegionEntryState
	--* ScreenRegionProvider is never mounted (FoundationScreenRegionProvider is off), so every entry takes the
	--* no-provider path and the manager's options (presence, claim key, priority) are not ported.
	local isOpen = options.isOpen
	return {
		isVisible = function()
			return Value.read(isOpen) == true
		end,
		isDismissed = never,
	}
end

return useRegionEntry
