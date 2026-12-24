-- Raid Frame Grid
--
-- Blizzard's FlowContainer gives every raid group its own column, so a full
-- raid is 1x8. This re-anchors the groups after each Blizzard layout:
--
--     1 3 5 7
--     2 4 6 8
--
-- Raid frames are protected, so ordinary addon code cannot move them in combat,
-- yet Blizzard re-runs its layout in combat (roster changes, pets). The
-- positioning is therefore a secure snippet, run in two ways:
--   * out of combat, directly after Blizzard's layout;
--   * always, by a state driver. Blizzard's layout hides and re-shows each group,
--     a secure child of the group notices and sets "state-grid" to 0, and the
--     driver sets it back to 1 on its next pass, which runs the snippet.
--
-- Nothing is written to Blizzard's tables, which would taint the raid frames.

local GROUPS_PER_COLUMN = 2

-- Snippets may not contain the word "function" or curly braces, even in comments.
local ARRANGE = [[
	if not self:GetAttribute("gridactive") then return end

	local container = self:GetFrameRef("container")
	local children = container:GetChildList(newtable())
	local groups, extras = newtable(), newtable()
	for i = 1, #children do
		local child = children[i]
		local name = child:GetName()
		if name and child:IsShown() then
			local id = tonumber(strmatch(name, "^CompactRaidGroup(%d+)$"))
			if id then
				groups[id] = child
			elseif strmatch(name, "^CompactRaidFrame%d+$") then
				extras[#extras + 1] = child
			end
		end
	end

	-- Shown groups in order, without gaps for empty groups.
	local ordered = newtable()
	for id = 1, 8 do
		if groups[id] then
			ordered[#ordered + 1] = groups[id]
		end
	end
	if #ordered == 0 then return end

	-- The first group never moves; main tanks, if shown, are to its left.
	local _, _, _, left, top = ordered[1]:GetPoint(1)
	if not left then return end

	-- Every row is as tall as its tallest group, so the titles line up.
	local perColumn = self:GetAttribute("groupspercolumn")
	local rowHeights = newtable()
	for i = 1, #ordered do
		local row = (i - 1) % perColumn + 1
		rowHeights[row] = max(rowHeights[row] or 0, ordered[i]:GetHeight())
	end

	local x, y, columnWidth, bottom = left, top, 0, top
	for i = 1, #ordered do
		local row = (i - 1) % perColumn + 1
		if row == 1 and i > 1 then
			x, y, columnWidth = x + columnWidth, top, 0
		end
		local group = ordered[i]
		group:ClearAllPoints()
		group:SetPoint("TOPLEFT", "$parent", "TOPLEFT", x, y)
		y = y - rowHeights[row]
		bottom = min(bottom, y)
		columnWidth = max(columnWidth, group:GetWidth())
	end

	-- Pets come after the groups: close the space the groups left behind.
	local right, firstPetX = x + columnWidth, nil
	for i = 1, #extras do
		local _, _, _, petX = extras[i]:GetPoint(1)
		if petX and petX > left then
			firstPetX = min(firstPetX or petX, petX)
		end
	end
	if firstPetX and firstPetX ~= right then
		for i = 1, #extras do
			local _, _, _, petX, petY = extras[i]:GetPoint(1)
			if petX and petX > left then
				extras[i]:ClearAllPoints()
				extras[i]:SetPoint("TOPLEFT", "$parent", "TOPLEFT", petX - firstPetX + right, petY)
			end
		end
	end

	-- Blizzard may have measured the container while it was still 1x8. It is
	-- clamped to the screen, so a stale width could push the frames sideways.
	for i = 1, #extras do
		local _, _, _, extraX, extraY = extras[i]:GetPoint(1)
		if extraX then
			right = max(right, extraX + extras[i]:GetWidth())
			bottom = min(bottom, extraY - extras[i]:GetHeight())
		end
	end
	container:SetWidth(right)
	container:SetHeight(-bottom)
]]

local grid
local watchers = {}

-- Groups are created on demand, so this runs after every layout.
local function WatchGroups()
	for id = 1, MAX_RAID_GROUPS do
		local group = _G["CompactRaidGroup" .. id]
		if group and not watchers[id] then
			local watcher = CreateFrame("Frame", nil, group, "SecureHandlerShowHideTemplate")
			watcher:SetPoint("TOPLEFT")
			SecureHandlerSetFrameRef(watcher, "grid", grid)
			watcher:SetAttribute("_onshow", [[ self:GetFrameRef("grid"):SetAttribute("state-grid", 0) ]])
			watchers[id] = watcher
		end
	end
end

local function Update()
	if InCombatLockdown() then return end -- the state driver handles combat

	-- Only the "Separate Groups (Vertical)" Edit Mode setting, the one that is 1x8.
	local container = CompactRaidFrameContainer
	grid:SetAttribute("gridactive", container:GetGroupMode() == "discrete" and container.flowOrientation == "vertical")
	WatchGroups()
	SecureHandlerExecute(grid, ARRANGE)
end

local function Initialize()
	grid = CreateFrame("Frame", "RaidFrameGridHandler", UIParent, "SecureHandlerStateTemplate")
	grid:SetAttribute("groupspercolumn", GROUPS_PER_COLUMN)
	SecureHandlerSetFrameRef(grid, "container", CompactRaidFrameContainer)
	grid:SetAttribute("_onstate-grid", "if newstate ~= 1 then return end\n" .. ARRANGE)
	RegisterStateDriver(grid, "grid", "1")

	hooksecurefunc(CompactRaidFrameContainer, "LayoutFrames", Update)

	grid:RegisterEvent("PLAYER_REGEN_ENABLED")
	grid:SetScript("OnEvent", Update)

	Update()
end

EventUtil.ContinueOnAddOnLoaded("Blizzard_CompactRaidFrames", Initialize)
