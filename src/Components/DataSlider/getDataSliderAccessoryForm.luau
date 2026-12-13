export type DataSliderAccessoryForm = "Text" | "Icon" | "Hidden"

export type MeasuredDataSliderAccessory = {
	hasText: boolean,
	hasIcon: boolean,
	-- Width of the accessory's text, or nil until it has been measured.
	textWidth: number?,
}

type DataSliderAccessoryFormParams = {
	-- Width available to the track and any Sides accessories, in the same layout units as `gap` and `iconWidth`.
	width: number,
	-- Under this track width, accessories that have an icon show it instead of their text.
	textMinTrackWidth: number,
	-- Under this track width, the accessories hide.
	accessoryMinTrackWidth: number,
	-- Sides accessories share the track's row and shorten it; Bottom and Top ones leave it full width.
	isSides: boolean,
	gap: number,
	iconWidth: number,
	accessories: { MeasuredDataSliderAccessory },
}

local function getTrackWidth(params: DataSliderAccessoryFormParams, isIconPreferred: boolean): number?
	if not params.isSides then
		return params.width
	end

	local trackWidth = params.width
	for _, accessory in params.accessories do
		local isIconShown = accessory.hasIcon and (isIconPreferred or not accessory.hasText)
		local accessoryWidth = if isIconShown then params.iconWidth else accessory.textWidth
		if accessoryWidth == nil then
			return nil
		end
		trackWidth -= accessoryWidth + params.gap
	end
	return trackWidth
end

--- How a DataSlider's accessories render at its current width: text while the track keeps `textMinTrackWidth`, icons
--- while it keeps `accessoryMinTrackWidth`, hidden below that. Text until every text width it needs is measured.
local function getDataSliderAccessoryForm(params: DataSliderAccessoryFormParams): DataSliderAccessoryForm
	local textTrackWidth = getTrackWidth(params, false)
	if textTrackWidth == nil or textTrackWidth >= params.textMinTrackWidth then
		return "Text"
	end

	local iconTrackWidth = getTrackWidth(params, true)
	if iconTrackWidth and iconTrackWidth >= params.accessoryMinTrackWidth then
		return "Icon"
	end
	return "Hidden"
end

return getDataSliderAccessoryForm
