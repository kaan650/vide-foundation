local Vide = require("../../../Packages/Vide")

local Divider = require("../../Divider")
local SectionHeaderFade = require("./SectionHeaderFade")
local Text = require("../../Text")
local Types = require("../../Types")
local View = require("../../View")
local useSectionHeaderLayout = require("./useSectionHeaderLayout")

type ColorStyleValue = Types.ColorStyleValue

export type SectionHeaderProps = {
	collapseProgress: () -> number,
	hasDivider: () -> boolean,
	heldWidth: () -> number?,
	isCompact: () -> boolean,
	isHeld: () -> boolean,
	isResizing: () -> boolean,
	isTargetCollapsed: () -> boolean,
	sectionTitle: () -> string?,
	testId: string,
}

type DividerKind = "Line" | "Reveal"

--- The boundary above a rail row: a divider, a section title, or both. A compact title becomes the divider, eased in
--- as the rail collapses. Returns a source of the header, nil while the row starts no section.
--* Foundation's section padding and animated sizes are always on inside a NavigationRail, the only place rows exist,
--* so their off branches are not ported.
local function SectionHeader(props: SectionHeaderProps): () -> any
	local testId = props.testId
	local incomingTransparency, titleSize, dividerRevealSize =
		useSectionHeaderLayout(props.collapseProgress, props.isHeld, props.heldWidth)

	--* One line for the boundary above the row. A compact title is that line, so `hasDivider` does not add a second.
	local function getSectionBreak(): (boolean, string?)
		local sectionTitle = props.sectionTitle()
		if props.isCompact() and sectionTitle ~= nil then
			return true, nil
		end
		return props.hasDivider(), sectionTitle
	end

	--* A title-only section has no divider until the rail collapses. It mounts as soon as the collapse starts, so it
	--* fades in with the width, and stays through the expand back so its height eases to zero before it leaves.
	local function isReplacementDivider(): boolean
		return props.sectionTitle() ~= nil and not props.hasDivider()
	end

	local dividerKind = Vide.derive(function(): DividerKind?
		local showDivider = getSectionBreak()
		local replacement = isReplacementDivider()
		if showDivider or (replacement and (props.isTargetCollapsed() or props.isResizing())) then
			return if replacement then "Reveal" else "Line"
		end
		return nil
	end)
	local shownTitle = Vide.derive(function(): string?
		local _, sectionTitle = getSectionBreak()
		return sectionTitle
	end)
	local isPresent = Vide.derive(function()
		return dividerKind() ~= nil or shownTitle() ~= nil
	end)

	local function Line(): GuiObject
		local line = Divider({
			LayoutOrder = 1,
			testId = `{testId}--divider`,
		})
		line.Name = "Line"

		local padded = View({
			LayoutOrder = 1,
			tag = "size-full-0 auto-y padding-y-small",
			testId = `{testId}--divider-padding`,
			children = line,
		})
		padded.Name = "Divider"
		return padded
	end

	--* The clip frame's height follows the rail width, from nothing up to the padded line.
	local function Reveal(): GuiObject
		local line = Divider({
			LayoutOrder = 1,
			testId = `{testId}--section-divider`,
		})
		line.Name = "Content"

		local clip = View({
			LayoutOrder = 1,
			Size = dividerRevealSize,
			tag = "clip",
			testId = `{testId}--divider-clip`,
			children = SectionHeaderFade({
				contentSize = Enum.AutomaticSize.Y,
				isFading = props.isResizing,
				tag = "size-full-0 auto-y padding-y-small",
				testId = `{testId}--divider-padding`,
				transparency = incomingTransparency,
				children = line,
			}),
		})
		clip.Name = "Divider"
		return clip
	end

	local function Title(): GuiObject
		local lastTitle = Vide.untrack(shownTitle) or ""
		local text = Text({
			tag = "size-full-0 auto-y text-caption-medium text-align-x-left text-truncate-end content-muted",
			testId = `{testId}--section-title`,
			Text = function()
				lastTitle = shownTitle() or lastTitle
				return lastTitle
			end,
			textStyle = function(): ColorStyleValue
				return { Transparency = props.collapseProgress() }
			end,
		})
		text.Name = "Text"

		--* auto-y would hold the line height, so the title uses the eased height and clips.
		local row = View({
			LayoutOrder = 2,
			Size = titleSize,
			tag = "row align-y-center padding-left-medium padding-right-small clip",
			testId = `{testId}--section-title-row`,
			children = text,
		})
		row.Name = "Title"
		return row
	end

	return Vide.show(isPresent, function()
		return View({
			tag = function()
				return {
					["col size-full-0 auto-y padding-bottom-xxsmall clip"] = true,
					[`data-testid={testId}--section`] = props.sectionTitle() ~= nil,
				}
			end,
			LayoutOrder = 1,
			children = {
				Vide.switch(dividerKind)({
					Line = Line,
					Reveal = Reveal,
				}),
				Vide.show(function()
					return shownTitle() ~= nil
				end, Title),
			},
		})
	end)
end

return SectionHeader
