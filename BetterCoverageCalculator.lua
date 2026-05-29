local function BetterCoverageCalculator()
	local self = {}
	self.version = "1.1"
	self.name = "Better Coverage Calculator"
	self.author = "Yukisaka"
	self.description = "Adds a Delta mode to the Coverage Calculator: pick a replacement type and see, per original type, how coverage would change."

	self.requiredExtKeys = { "RoguemonExpansion" }
	self.github = "yukisaka0/better-coverage-calculator-extension"
	self.url = string.format("https://github.com/%s", self.github)

	local LABEL_ADD = "Add"
	local LABEL_CLEAR = "Clear"
	local LABEL_DELTA = "Delta"

	local DELTA_MIN_TYPES = 2
	local DELTA_MAX_TYPES = 4

	local VIEW_DELTA_PICK = 101
	local VIEW_DELTA_RESULT = 102

	local deltaOriginalTypes = {}
	local deltaChosenType = nil
	local deltaBaselineCounts = {}
	local deltaSwapCounts = {}
	local deltaResultPage = 1
	local DELTA_RESULT_COLS_PER_PAGE = 2

	local buildDeltaButtons

	local function totalResultPages()
		local n = #deltaOriginalTypes
		if n <= 0 then return 1 end
		return math.ceil(n / DELTA_RESULT_COLS_PER_PAGE)
	end

	local function isDeltaView()
		return CoverageCalcScreen.currentView == VIEW_DELTA_PICK
			or CoverageCalcScreen.currentView == VIEW_DELTA_RESULT
	end

	local function countsForTypes(typeList)
		local data = CoverageCalcScreen.calculateCoverageTable(typeList,
			CoverageCalcScreen.Buttons.OptionOnlyFullyEvolved.toggleState)
		local counts = {}
		for _, tab in pairs(CoverageCalcScreen.Tabs) do
			counts[tab] = #(data[tab] or {})
		end
		return counts
	end

	local function enterDeltaMode()
		deltaOriginalTypes = {}
		deltaChosenType = nil
		for _, moveType in ipairs(CoverageCalcScreen.addedTypesOrdered or {}) do
			if type(moveType) ~= "table" then
				table.insert(deltaOriginalTypes, moveType)
			end
		end
		CoverageCalcScreen.currentView = VIEW_DELTA_PICK
		buildDeltaButtons()
		CoverageCalcScreen.refreshButtons()
		Program.redraw(true)
	end

	local function showDeltaResult()
		deltaBaselineCounts = countsForTypes(deltaOriginalTypes)
		deltaSwapCounts = {}
		for i = 1, #deltaOriginalTypes do
			local swappedSet = {}
			for j, moveType in ipairs(deltaOriginalTypes) do
				if j ~= i then
					table.insert(swappedSet, moveType)
				end
			end
			table.insert(swappedSet, deltaChosenType)
			deltaSwapCounts[i] = countsForTypes(swappedSet)
		end
		deltaResultPage = 1
		CoverageCalcScreen.currentView = VIEW_DELTA_RESULT
		CoverageCalcScreen.refreshButtons()
		Program.redraw(true)
	end

	local function layoutTopButtons()
		local baseX = Constants.SCREEN.WIDTH + Constants.SCREEN.MARGIN + 4
		local y = Constants.SCREEN.MARGIN + 22
		local w, gap = 42, 3
		local add = CoverageCalcScreen.Buttons.AddMoveType
		local clear = CoverageCalcScreen.Buttons.ClearMoveTypes
		if add then
			add.box = { baseX, y, w, 12 }
			add.getText = function() return LABEL_ADD end
		end
		if clear then
			clear.box = { baseX + (w + gap), y, w, 12 }
			clear.getText = function() return LABEL_CLEAR end
		end
	end

	buildDeltaButtons = function()
		layoutTopButtons()

		local SCREEN = CoverageCalcScreen
		local baseX = Constants.SCREEN.WIDTH + Constants.SCREEN.MARGIN + 4
		local w, gap = 42, 3

		local function countSingleTypes()
			local count = 0
			for _, moveType in ipairs(SCREEN.addedTypesOrdered or {}) do
				if type(moveType) ~= "table" then
					count = count + 1
				end
			end
			return count
		end

		SCREEN.Buttons.BCC_Delta = {
			type = Constants.ButtonTypes.FULL_BORDER,
			getText = function() return LABEL_DELTA end,
			box = { baseX + 2 * (w + gap), Constants.SCREEN.MARGIN + 22, w, 12 },
			textColor = "Default text",
			boxColors = { "Upper box border", "Upper box background" },
			isVisible = function()
				if SCREEN.currentView ~= SCREEN.Views.Main then return false end
				local n = countSingleTypes()
				return n >= DELTA_MIN_TYPES and n <= DELTA_MAX_TYPES
			end,
			onClick = function() enterDeltaMode() end,
		}

		local TYPE_W, TYPE_H = 30, 12
		local COL_GAP, ROW_GAP = 2, 6
		local COLS = 4
		local BREAK_EXTRA_GAP = 12

		local currentSet = {}
		for _, moveType in ipairs(deltaOriginalTypes) do
			currentSet[moveType] = true
		end
		local currentTypes, pickableTypes = {}, {}
		for _, typeKey in ipairs(SCREEN.OrderedTypeKeys or {}) do
			local moveType = PokemonData.Types[typeKey]
			if currentSet[moveType] then
				table.insert(currentTypes, moveType)
			else
				table.insert(pickableTypes, moveType)
			end
		end

		local gridWidth = COLS * TYPE_W + (COLS - 1) * COL_GAP
		local contentLeft = Constants.SCREEN.WIDTH + Constants.SCREEN.MARGIN
		local contentWidth = Constants.SCREEN.RIGHT_GAP - 2 * Constants.SCREEN.MARGIN
		local startX = contentLeft + math.floor((contentWidth - gridWidth) / 2) + 1
		local startY = Constants.SCREEN.MARGIN + 24

		local currentCount = #currentTypes
		local rowAfterBreak = (currentCount > 0) and math.ceil(currentCount / COLS) or 0

		for i, moveType in ipairs(currentTypes) do
			local index0 = i - 1
			local row = math.floor(index0 / COLS)
			local col = index0 % COLS
			local x = startX + col * (TYPE_W + COL_GAP)
			local y = startY + row * (TYPE_H + ROW_GAP)
			local button = {
				type = Constants.ButtonTypes.NO_BORDER,
				moveType = moveType,
				dimensions = { width = TYPE_W, height = TYPE_H },
				box = { x, y, TYPE_W, TYPE_H },
				isVisible = function() return SCREEN.currentView == VIEW_DELTA_PICK end,
				draw = function(btn, shadowcolor)
					local bx, by = btn.box[1], btn.box[2]
					local bw, bh = btn.box[3], btn.box[4]
					gui.drawRectangle(bx, by, bw + 1, bh + 1, shadowcolor)
					gui.drawRectangle(bx - 1, by - 1, bw + 1, bh + 1, Theme.COLORS["Upper box border"], shadowcolor)
					Drawing.drawTypeIcon(btn.moveType, bx, by)
				end,
			}
			SCREEN.Buttons["BCC_DeltaType" .. moveType] = button
		end

		for i, moveType in ipairs(pickableTypes) do
			local index0 = (rowAfterBreak * COLS) + (i - 1)
			local row = math.floor(index0 / COLS)
			local col = index0 % COLS
			local x = startX + col * (TYPE_W + COL_GAP)
			local y = startY + row * (TYPE_H + ROW_GAP)
			if currentCount > 0 then
				y = y + BREAK_EXTRA_GAP
			end
			local button = {
				type = Constants.ButtonTypes.NO_BORDER,
				moveType = moveType,
				dimensions = { width = TYPE_W, height = TYPE_H },
				box = { x, y, TYPE_W, TYPE_H },
				isVisible = function() return SCREEN.currentView == VIEW_DELTA_PICK end,
				draw = function(btn, shadowcolor)
					local bx, by = btn.box[1], btn.box[2]
					local bw, bh = btn.box[3], btn.box[4]
					gui.drawRectangle(bx, by, bw + 1, bh + 1, shadowcolor)
					gui.drawRectangle(bx - 1, by - 1, bw + 1, bh + 1, Theme.COLORS["Upper box border"], shadowcolor)
					Drawing.drawTypeIcon(btn.moveType, bx, by)
				end,
				onClick = function(btn)
					deltaChosenType = btn.moveType
					showDeltaResult()
				end,
			}
			SCREEN.Buttons["BCC_DeltaType" .. moveType] = button
		end

		local fairyKey = "BCC_DeltaType" .. PokemonData.Types.FAIRY
		local fairyButton = SCREEN.Buttons[fairyKey]
		if fairyButton then
			fairyButton.isVisible = function()
				return SCREEN.currentView == VIEW_DELTA_PICK and CustomCode.RomHacks.isPlayingNatDex()
			end
		end

		local pagerY = Constants.SCREEN.HEIGHT - Constants.SCREEN.MARGIN - 14
		local pagerCenterX = Constants.SCREEN.WIDTH + Constants.SCREEN.MARGIN
			+ math.floor((Constants.SCREEN.RIGHT_GAP - 2 * Constants.SCREEN.MARGIN) / 2)
		local pagerVisible = function()
			return SCREEN.currentView == VIEW_DELTA_RESULT and totalResultPages() > 1
		end

		SCREEN.Buttons.BCC_DeltaPrevPage = {
			type = Constants.ButtonTypes.PIXELIMAGE,
			image = Constants.PixelImages.LEFT_ARROW,
			box = { pagerCenterX - 24, pagerY + 1, 10, 10 },
			boxColors = { "Upper box border", "Upper box background" },
			isVisible = pagerVisible,
			onClick = function()
				local total = totalResultPages()
				deltaResultPage = ((deltaResultPage - 2 + total) % total) + 1
				Program.redraw(true)
			end,
		}
		SCREEN.Buttons.BCC_DeltaPageLabel = {
			type = Constants.ButtonTypes.NO_BORDER,
			getText = function() return string.format("%d/%d", deltaResultPage, totalResultPages()) end,
			box = { pagerCenterX - 8, pagerY, 16, 10 },
			textColor = "Default text",
			boxColors = { "Upper box border", "Upper box background" },
			isVisible = pagerVisible,
		}
		SCREEN.Buttons.BCC_DeltaNextPage = {
			type = Constants.ButtonTypes.PIXELIMAGE,
			image = Constants.PixelImages.RIGHT_ARROW,
			box = { pagerCenterX + 14, pagerY + 1, 10, 10 },
			boxColors = { "Upper box border", "Upper box background" },
			isVisible = pagerVisible,
			onClick = function()
				local total = totalResultPages()
				deltaResultPage = (deltaResultPage % total) + 1
				Program.redraw(true)
			end,
		}
	end

	local RESULT_LAYOUT = {
		{ key = "Immune",  label = "0x",   color = "Intermediate text" },
		{ key = "Quarter", label = "1/4x", color = "Intermediate text" },
		{ key = "Half",    label = "1/2x", color = "Intermediate text" },
		{ key = "Neutral", label = "1x",   color = "Intermediate text" },
		{ key = "Super",   label = "2x",   color = "Intermediate text" },
		{ key = "Quad",    label = "4x",   color = "Intermediate text" },
	}

	local function drawDeltaResult(canvas)
		local LABEL_COL_W = 22
		local BASE_COL_W = 22
		local BASE_GAP = 6
		local SWAP_COL_W = 32
		local ICON_W, ICON_H = 30, 12
		local rowH = 14
		local y0 = canvas.y + 26
		local labelX = canvas.x + 4
		local baseColX = labelX + LABEL_COL_W
		local firstSwapColX = baseColX + BASE_COL_W + BASE_GAP
		local headerY = y0 - rowH

		local pageStart = (deltaResultPage - 1) * DELTA_RESULT_COLS_PER_PAGE + 1
		local pageEnd = math.min(pageStart + DELTA_RESULT_COLS_PER_PAGE - 1, #deltaOriginalTypes)

		Drawing.drawText(baseColX + 2, headerY + 2, "Base", Theme.COLORS["Header text"], canvas.shadow)
		local colIdx = 0
		for i = pageStart, pageEnd do
			local cx = firstSwapColX + colIdx * SWAP_COL_W
			local iconPath = Drawing.getImagePath("PokemonType", deltaOriginalTypes[i])
			if iconPath then
				Drawing.drawImage(iconPath, cx, headerY + 1, ICON_W, ICON_H)
			end
			colIdx = colIdx + 1
		end

		for rowIdx, row in ipairs(RESULT_LAYOUT) do
			local rowY = y0 + (rowIdx - 1) * rowH
			local tab = CoverageCalcScreen.Tabs[row.key]
			Drawing.drawText(labelX, rowY, row.label, Theme.COLORS[row.color], canvas.shadow)
			Drawing.drawText(baseColX + 2, rowY, tostring(deltaBaselineCounts[tab] or 0),
				Theme.COLORS["Default text"], canvas.shadow)
			local baseVal = deltaBaselineCounts[tab] or 0
			colIdx = 0
			for i = pageStart, pageEnd do
				local cx = firstSwapColX + colIdx * SWAP_COL_W + 2
				local val = (deltaSwapCounts[i] or {})[tab] or 0
				local colorKey = "Default text"
				if val > baseVal then
					colorKey = "Positive text"
				elseif val < baseVal then
					colorKey = "Negative text"
				end
				Drawing.drawText(cx, rowY, tostring(val), Theme.COLORS[colorKey], canvas.shadow)
				colIdx = colIdx + 1
			end
		end

		if deltaChosenType then
			local indicatorY = y0 + #RESULT_LAYOUT * rowH - 2
			Drawing.drawText(labelX, indicatorY + 2, "New type",
				Theme.COLORS["Header text"], canvas.shadow)
			local iconPath = Drawing.getImagePath("PokemonType", deltaChosenType)
			if iconPath then
				Drawing.drawImage(iconPath, labelX + 50, indicatorY + 1, ICON_W, ICON_H)
			end
		end
	end

	function self.startup()
		if not CoverageCalcScreen or not CoverageCalcScreen.createButtons then
			return
		end
		local SCREEN = CoverageCalcScreen

		SCREEN.Views.DeltaPick = VIEW_DELTA_PICK
		SCREEN.Views.DeltaResult = VIEW_DELTA_RESULT

		local originalCreateButtons = SCREEN.createButtons
		SCREEN.createButtons = function(...)
			local result = originalCreateButtons(...)
			buildDeltaButtons()
			return result
		end

		local backButton = SCREEN.Buttons.Back
		if backButton and backButton.onClick then
			local originalBackClick = backButton.onClick
			backButton.onClick = function(btn)
				if isDeltaView() then
					CoverageCalcScreen.currentView = CoverageCalcScreen.Views.Main
					CoverageCalcScreen.refreshButtons()
					Program.redraw(true)
				else
					originalBackClick(btn)
				end
			end
		end

		local originalDrawScreen = SCREEN.drawScreen
		SCREEN.drawScreen = function(...)
			if not isDeltaView() then
				return originalDrawScreen(...)
			end

			Drawing.drawBackgroundAndMargins()
			local canvas = {
				x = Constants.SCREEN.WIDTH + Constants.SCREEN.MARGIN,
				y = Constants.SCREEN.MARGIN + 10,
				width = Constants.SCREEN.RIGHT_GAP - (Constants.SCREEN.MARGIN * 2),
				height = Constants.SCREEN.HEIGHT - (Constants.SCREEN.MARGIN * 2) - 10,
			}
			canvas.fill = Theme.COLORS[SCREEN.Colors.boxFill]
			canvas.border = Theme.COLORS[SCREEN.Colors.border]
			canvas.text = Theme.COLORS[SCREEN.Colors.text]
			canvas.shadow = Utils.calcShadowColor(Theme.COLORS[SCREEN.Colors.boxFill])

			gui.defaultTextBackground(canvas.fill)
			gui.drawRectangle(canvas.x, canvas.y, canvas.width, canvas.height, canvas.border, canvas.fill)

			local headerShadow = Utils.calcShadowColor(Theme.COLORS["Main background"])
			local title = (SCREEN.currentView == VIEW_DELTA_PICK) and "DELTA: PICK A TYPE" or "DELTA: SWAP RESULTS"
			Drawing.drawText(canvas.x, Constants.SCREEN.MARGIN - 2, title, Theme.COLORS["Header text"], headerShadow)

			if SCREEN.currentView == VIEW_DELTA_RESULT then
				drawDeltaResult(canvas)
			end

			for _, button in pairs(SCREEN.Buttons) do
				Drawing.drawButton(button, canvas.shadow)
			end
			if SCREEN.Buttons.Back then
				Drawing.drawButton(SCREEN.Buttons.Back, canvas.shadow)
			end
			if SCREEN.currentView == VIEW_DELTA_RESULT then
				if SCREEN.Buttons.BCC_DeltaPrevPage then Drawing.drawButton(SCREEN.Buttons.BCC_DeltaPrevPage, canvas.shadow) end
				if SCREEN.Buttons.BCC_DeltaPageLabel then Drawing.drawButton(SCREEN.Buttons.BCC_DeltaPageLabel, canvas.shadow) end
				if SCREEN.Buttons.BCC_DeltaNextPage then Drawing.drawButton(SCREEN.Buttons.BCC_DeltaNextPage, canvas.shadow) end
			end
		end

		buildDeltaButtons()
	end

	return self
end

return BetterCoverageCalculator
