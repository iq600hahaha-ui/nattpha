-- ====================================================================
-- MM2 Main Game System (สคริปต์หลักคุมเกม MM2)
-- วางสคริปต์นี้ไว้ใน: ServerScriptService
-- ====================================================================

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

-- --------------------------------------------------------------------
-- 1. การตั้งค่าระบบ (Configuration)
-- --------------------------------------------------------------------
local INTERMISSION_TIME = 10 -- เวลาพักรอในล็อบบี้ (วินาที)
local GAME_TIME = 120        -- เวลาเล่นในแมพ (วินาที)
local MAX_COINS = 40         -- จำนวนเหรียญที่เก็บได้มากสุดต่อรอบ

local ROLE_COLORS = {
	Murderer = Color3.fromRGB(255, 0, 0),   -- สีแดง
	Sheriff = Color3.fromRGB(0, 100, 255),  -- สีน้ำเงิน
	Innocent = Color3.fromRGB(0, 255, 0)    -- สีเขียว
}

-- --------------------------------------------------------------------
-- 2. ระบบข้อมูลผู้เล่นและเหรียญ (Leaderstats & Coins)
-- --------------------------------------------------------------------
Players.PlayerAdded:Connect(function(player)
	-- บันทึกเหรียญสะสมรวม
	local leaderstats = Instance.new("Folder")
	leaderstats.Name = "leaderstats"
	leaderstats.Parent = player

	local totalCoins = Instance.new("IntValue")
	totalCoins.Name = "Coins"
	totalCoins.Value = 0
	totalCoins.Parent = leaderstats

	-- บันทึกเหรียญที่เก็บในรอบปัจจุบัน
	local roundCoins = Instance.new("IntValue")
	roundCoins.Name = "RoundCoins"
	roundCoins.Value = 0
	roundCoins.Parent = player
end)

-- ฟังก์ชันจัดการเมื่อผู้เล่นชนเหรียญ (CoinPart)
local function onCoinTouched(coinPart, hit)
	local character = hit.Parent
	local player = Players:GetPlayerFromCharacter(character)

	if player then
		local roundCoins = player:FindFirstChild("RoundCoins")
		local totalCoins = player.leaderstats:FindFirstChild("Coins")

		if roundCoins and roundCoins.Value < MAX_COINS then
			roundCoins.Value = roundCoins.Value + 1
			if totalCoins then
				totalCoins.Value = totalCoins.Value + 1
			end

			-- ซ่อนเหรียญชั่วคราว
			coinPart.Transparency = 1
			coinPart.CanCollide = false
			
			task.wait(10) -- รอ 10 วินาทีให้เหรียญกลับมา
			coinPart.Transparency = 0
			coinPart.CanCollide = true
		end
	end
end

-- ผูกฟังก์ชันเก็บเหรียญกับวัตถุชื่อ "CoinPart" ใน Workspace
for _, item in ipairs(Workspace:GetDescendants()) do
	if item.Name == "CoinPart" and item:IsA("BasePart") then
		item.Touched:Connect(function(hit)
			onCoinTouched(item, hit)
		end)
	end
end

-- --------------------------------------------------------------------
-- 3. ฟังก์ชันเสริม (Helper Functions)
-- --------------------------------------------------------------------
local function applyHighlight(character, color)
	if not character then return end
	local existing = character:FindFirstChild("RoleHighlight")
	if existing then existing:Destroy() end

	local highlight = Instance.new("Highlight")
	highlight.Name = "RoleHighlight"
	highlight.FillColor = color
	highlight.FillTransparency = 0.5
	highlight.Parent = character
end

local function clearHighlight(character)
	if character and character:FindFirstChild("RoleHighlight") then
		character.RoleHighlight:Destroy()
	end
end

-- --------------------------------------------------------------------
-- 4. ลูปหลักของเกม (Main Game Loop)
-- --------------------------------------------------------------------
task.spawn(function()
	while true do
		-- 1. พักรอในล็อบบี้
		print("[MM2] พักรอผู้เล่น...")
		task.wait(INTERMISSION_TIME)

		local activePlayers = Players:GetPlayers()

		-- ตรวจสอบว่าผู้เล่นครบ 2 คนขึ้นไปหรือไม่
		if #activePlayers >= 2 then
			print("[MM2] ผู้เล่นครบ เริ่มเกม!")

			local lobbySpawn = Workspace:WaitForChild("LobbySpawn")
			local mapSpawnsFolder = Workspace:WaitForChild("MapSpawns")
			local mapSpawns = mapSpawnsFolder:GetChildren()

			-- 2. สุ่มบทบาท
			table.sort(activePlayers, function() return math.random() > 0.5 end)
			local murderer = activePlayers[1]
			local sheriff = activePlayers[2]

			-- 3. ย้ายผู้เล่นไปแมพ + ใส่สีออร่า
			for _, player in ipairs(activePlayers) do
				-- รีเซ็ตเหรียญในรอบนี้
				if player:FindFirstChild("RoundCoins") then
					player.RoundCoins.Value = 0
				end

				if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
					-- สุ่มจุดวาร์ปในแมพ
					local randomSpawn = mapSpawns[math.random(1, #mapSpawns)]
					player.Character:PivotTo(randomSpawn.CFrame + Vector3.new(0, 3, 0))

					-- กำหนดสีออร่าตามบทบาท
					if player == murderer then
						applyHighlight(player.Character, ROLE_COLORS.Murderer)
					elseif player == sheriff then
						applyHighlight(player.Character, ROLE_COLORS.Sheriff)
					else
						applyHighlight(player.Character, ROLE_COLORS.Innocent)
					end
				end
			end

			-- 4. นับเวลาเล่น
			for t = GAME_TIME, 1, -1 do
				task.wait(1)
			end

			-- 5. จบรอบ ย้ายกลับล็อบบี้
			print("[MM2] จบรอบ! พาผู้เล่นกลับล็อบบี้")
			for _, player in ipairs(Players:GetPlayers()) do
				if player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
					clearHighlight(player.Character)
					player.Character:PivotTo(lobbySpawn.CFrame + Vector3.new(0, 3, 0))
				end
			end
		else
			print("[MM2] ผู้เล่นไม่พอ (ต้องการอย่างน้อย 2 คน)")
			task.wait(5)
		end
	end
end)
