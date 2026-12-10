--[[
    Blackout Hub - universal script hub (Work.ink key required) (Roblox / Xeno)
    Tabs: Player, Combat, ESP, Visuals, Teleport, Server, Timebomb Duels, Murder Mystery 2, Troll, Scripts, Settings
    Settings reset to defaults on every execution; waypoints are saved per game in workspace/BlackoutHub/.
    Requires executor support for: Drawing (ESP/FOV circle), hookmetamethod (Silent Aim),
    writefile/readfile (saving), setclipboard, mouse1click (Triggerbot).
    Mobile: the window shrinks to fit the screen and a round "B" button shows/hides the menu.
    Missing executor functions only disable the feature that needs them.
]]

local env = (getgenv and getgenv()) or _G
if env.BlackoutUnload then pcall(env.BlackoutUnload) end

----------------------------------------------------------------------
-- KEY SYSTEM (Work.ink): the hub only loads after a valid key
----------------------------------------------------------------------
local function gate(initialMsg)
	local GET_KEY_LINK = "https://work.ink/3dRG/key-system"
	local LINK_ID = 0      -- your Work.ink link ID (0 = don't check which link made the key)
	local SAVE_KEY = true  -- remember a valid key and re-check it on the next run
	local TRIAL_SECONDS = 300      -- length of the free trial
	local TRIAL_COOLDOWN = 86400   -- one trial per 24 hours (stored in workspace/BlackoutHub/trial.txt)
	env.BlackoutTrialEnd = nil

	local HttpService = game:GetService("HttpService")
	local CoreGui = game:GetService("CoreGui")
	local KLP = game:GetService("Players").LocalPlayer
	local KFOLDER = "BlackoutHub"
	local KEY_FILE = KFOLDER .. "/key.txt"
	local TRIAL_FILE = KFOLDER .. "/trial.txt"
	local kfs = (writefile and readfile and isfile and makefolder) and true or false
	if kfs and not (isfolder and isfolder(KFOLDER)) then pcall(makefolder, KFOLDER) end

	local function httpGet(url)
		local ok, res = pcall(function() return game:HttpGet(url) end)
		if ok and type(res) == "string" then return res end
		local req = (syn and syn.request) or request or http_request
		if req then
			local ok2, r = pcall(req, { Url = url, Method = "GET" })
			if ok2 and r and r.Body then return r.Body end
		end
	end

	local function checkKey(key)
		key = (key or ""):gsub("%s", "")
		if not key:match("^%x+%-%x+%-%x+%-%x+%-%x+$") then return false, "That doesn't look like a valid key" end
		local body = httpGet("https://work.ink/_api/v2/token/isValid/" .. key)
		if not body then return false, "Could not reach Work.ink" end
		local ok, data = pcall(function() return HttpService:JSONDecode(body) end)
		if not ok or type(data) ~= "table" then return false, "Unexpected response from Work.ink" end
		if not data.valid then return false, "Key is invalid or has expired" end
		if LINK_ID ~= 0 and (not data.info or data.info.linkId ~= LINK_ID) then
			return false, "Key was not made with this hub's link"
		end
		return true, key
	end

	-- the key window ALWAYS opens first; a previously saved key is only pre-filled
	local passed = false
	local savedKey
	if SAVE_KEY and kfs and isfile(KEY_FILE) then
		local ok, saved = pcall(readfile, KEY_FILE)
		if ok and type(saved) == "string" then savedKey = (saved:gsub("%s", "")) end
	end

	do
		local K = {
			bg = Color3.fromRGB(10, 10, 10), card = Color3.fromRGB(20, 20, 20), line = Color3.fromRGB(40, 40, 40),
			text = Color3.fromRGB(240, 240, 240), dim = Color3.fromRGB(140, 140, 140), acc = Color3.fromRGB(50, 215, 70),
		}
		local function mk(class, props, parent)
			local o = Instance.new(class)
			for k, v in pairs(props) do o[k] = v end
			if parent then o.Parent = parent end
			return o
		end
		local function rc(o, r) mk("UICorner", { CornerRadius = UDim.new(0, r or 6) }, o) end

		local kgui = mk("ScreenGui", {
			Name = HttpService:GenerateGUID(false), ResetOnSpawn = false, IgnoreGuiInset = true,
			ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 1000,
		})
		if not pcall(function() kgui.Parent = (gethui and gethui()) or CoreGui end) then
			kgui.Parent = KLP:WaitForChild("PlayerGui")
		end

		local win = mk("Frame", {
			Size = UDim2.fromOffset(380, 254), Position = UDim2.new(0.5, -190, 0.5, -127), BackgroundColor3 = K.bg,
			BorderSizePixel = 0, Active = true, Draggable = true,
		}, kgui)
		rc(win, 12)
		mk("UIStroke", { Color = K.line }, win)
		mk("TextLabel", {
			Size = UDim2.new(1, -24, 0, 24), Position = UDim2.fromOffset(14, 12), BackgroundTransparency = 1,
			Text = 'BLACKOUT <font color="rgb(150,150,150)">HUB</font>', RichText = true, TextColor3 = K.text,
			Font = Enum.Font.GothamBlack, TextSize = 17, TextXAlignment = Enum.TextXAlignment.Left,
		}, win)
		mk("TextLabel", {
			Size = UDim2.new(1, -24, 0, 16), Position = UDim2.fromOffset(14, 38), BackgroundTransparency = 1,
			Text = "Get a key, paste it below, then press Verify", TextColor3 = K.dim, Font = Enum.Font.Gotham,
			TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
		}, win)
		local box = mk("TextBox", {
			Size = UDim2.new(1, -28, 0, 34), Position = UDim2.fromOffset(14, 68), BackgroundColor3 = K.card, Text = "",
			PlaceholderText = "Paste your key here", TextColor3 = K.text, PlaceholderColor3 = K.dim,
			Font = Enum.Font.Gotham, TextSize = 13, ClearTextOnFocus = false,
		}, win)
		if savedKey and savedKey ~= "" then box.Text = savedKey end
		rc(box, 8)
		mk("UIStroke", { Color = K.line }, box)
		local status = mk("TextLabel", {
			Size = UDim2.new(1, -28, 0, 18), Position = UDim2.fromOffset(14, 108), BackgroundTransparency = 1, Text = "",
			TextColor3 = K.dim, Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
		}, win)
		local function kbtn(text, x, w, color)
			local b = mk("TextButton", {
				Size = UDim2.fromOffset(w, 34), Position = UDim2.fromOffset(x, 140), BackgroundColor3 = color, Text = text,
				TextColor3 = K.text, Font = Enum.Font.GothamMedium, TextSize = 13,
			}, win)
			rc(b, 8)
			return b
		end
		local getBtn = kbtn("Get Key", 14, 166, K.line)
		local verifyBtn = kbtn("Verify", 190, 176, K.acc)
		mk("TextLabel", {
			Size = UDim2.fromOffset(166, 14), Position = UDim2.fromOffset(14, 178), BackgroundTransparency = 1,
			Text = "Keys are valid for 1 month", TextColor3 = K.dim, Font = Enum.Font.Gotham, TextSize = 11,
			TextXAlignment = Enum.TextXAlignment.Left,
		}, win)
		local trialBtn = mk("TextButton", {
			Size = UDim2.new(1, -28, 0, 34), Position = UDim2.fromOffset(14, 202), BackgroundColor3 = K.card,
			Text = "Test for 5 Mins", TextColor3 = K.text, Font = Enum.Font.GothamMedium, TextSize = 13,
		}, win)
		rc(trialBtn, 8)
		mk("UIStroke", { Color = K.line }, trialBtn)
		local closeBtn = mk("TextButton", {
			Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, -32, 0, 10), BackgroundTransparency = 1, Text = "X",
			TextColor3 = K.dim, Font = Enum.Font.GothamBold, TextSize = 13,
		}, win)

		local closed = false
		local function setStatus(msg, good)
			status.Text = msg
			status.TextColor3 = good == nil and K.dim or (good and K.acc or Color3.fromRGB(255, 90, 90))
		end
		if initialMsg then
			setStatus(initialMsg, false)
		elseif savedKey and savedKey ~= "" then
			setStatus("Saved key filled in. Press Verify to continue")
		end
		closeBtn.MouseButton1Click:Connect(function() closed = true end)
		getBtn.MouseButton1Click:Connect(function()
			if setclipboard then
				setclipboard(GET_KEY_LINK)
				setStatus("Key link copied. Open it in your browser", true)
			else
				setStatus(GET_KEY_LINK)
			end
		end)
		local busy = false
		verifyBtn.MouseButton1Click:Connect(function()
			if busy then return end
			busy = true
			setStatus("Checking key...")
			local ok, result = checkKey(box.Text)
			if ok then
				setStatus("Key accepted. Loading...", true)
				if SAVE_KEY and kfs then pcall(writefile, KEY_FILE, result) end
				task.wait(0.4)
				passed = true
			else
				setStatus(result, false)
				busy = false
			end
		end)

		trialBtn.MouseButton1Click:Connect(function()
			if busy then return end
			local last = 0
			if kfs and isfile(TRIAL_FILE) then
				local ok, t = pcall(readfile, TRIAL_FILE)
				last = (ok and tonumber(t)) or 0
			end
			local left = TRIAL_COOLDOWN - (os.time() - last)
			if left > 0 then
				setStatus(("Trial already used. Try again in %dh %dm"):format(math.floor(left / 3600), math.ceil((left % 3600) / 60)), false)
				return
			end
			busy = true
			if kfs then pcall(writefile, TRIAL_FILE, tostring(os.time())) end
			env.BlackoutTrialEnd = os.time() + TRIAL_SECONDS
			setStatus("Trial started: 5 minutes", true)
			task.wait(0.4)
			passed = true
		end)

		while not passed and not closed do task.wait(0.1) end
		kgui:Destroy()
		if not passed then return false end
	end
	return env.BlackoutTrialEnd or true -- true = full key, number = trial end time
end

local function runHub(trialEndAt)
local HUB_NAME = "Blackout Hub"
local VERSION = "v1.0"

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local GuiService = game:GetService("GuiService")
local CoreGui = game:GetService("CoreGui")
local VirtualUser = game:GetService("VirtualUser")

local LP = Players.LocalPlayer
local Camera = workspace.CurrentCamera
local Mouse = LP:GetMouse()

local unloaded = false
local conns = {}
local function bind(sig, fn)
	local c = sig:Connect(fn)
	conns[#conns + 1] = c
	return c
end
bind(workspace:GetPropertyChangedSignal("CurrentCamera"), function()
	Camera = workspace.CurrentCamera
end)

----------------------------------------------------------------------
-- CONFIG
----------------------------------------------------------------------
local FOLDER = "BlackoutHub"
local WP_FILE = FOLDER .. "/waypoints_" .. tostring(game.PlaceId) .. ".json"
local hasFS = (writefile and readfile and isfile and makefolder) and true or false
if hasFS and not (isfolder and isfolder(FOLDER)) then pcall(makefolder, FOLDER) end

-- Settings are NOT saved between executions: every run starts from defaults.
-- (Only waypoints are stored on disk, per game.)
local Cfg = { v = {}, k = {} }
local firstRun = true
local V, K = Cfg.v, Cfg.k
local function save() end

----------------------------------------------------------------------
-- HELPERS
----------------------------------------------------------------------
local function new(class, props, parent)
	local o = Instance.new(class)
	for k, v in pairs(props) do o[k] = v end
	if parent then o.Parent = parent end
	return o
end

local function char(p) return p and p.Character end
local function hum(p) local c = char(p); return c and c:FindFirstChildOfClass("Humanoid") end
local function root(p) local c = char(p); return c and c:FindFirstChild("HumanoidRootPart") end
local function alive(p) local h = hum(p); return h ~= nil and h.Health > 0 end

local mixedCache, mixedAt = false, 0
local function teamsMixed()
	if tick() - mixedAt > 1 then
		mixedAt = tick()
		mixedCache = false
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl.Team ~= LP.Team then mixedCache = true break end
		end
	end
	return mixedCache
end

local function isEnemy(p)
	-- Team Check only filters teammates when more than one team is actually in play
	if V.teamCheck and p.Team ~= nil and LP.Team ~= nil and p.Team == LP.Team and teamsMixed() then return false end
	return true
end

local function isDown(name)
	if not name then return false end
	if name:sub(1, 5) == "Mouse" then
		return UIS:IsMouseButtonPressed(Enum.UserInputType[name])
	end
	return UIS:IsKeyDown(Enum.KeyCode[name])
end

local function inputName(i)
	if i.UserInputType == Enum.UserInputType.Keyboard then return i.KeyCode.Name end
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.MouseButton2
		or i.UserInputType == Enum.UserInputType.MouseButton3 then
		return i.UserInputType.Name
	end
end

local function dispName(p)
	if V.streamer then return "Player " .. tostring(p.UserId % 10000) end
	return p.DisplayName .. " (@" .. p.Name .. ")"
end
local function playerOptions()
	local t = {}
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP then t[#t + 1] = dispName(p) end
	end
	table.sort(t)
	return t
end
local function findPlayer(n)
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP and dispName(p) == n then return p end
	end
end

local COLOR_NAMES = { "Red", "Green", "Blue", "White", "Yellow", "Purple", "Cyan", "Orange", "Pink" }
local COLORS = {
	Red = Color3.fromRGB(255, 70, 70), Green = Color3.fromRGB(80, 255, 120), Blue = Color3.fromRGB(70, 130, 255),
	White = Color3.fromRGB(255, 255, 255), Yellow = Color3.fromRGB(255, 230, 70), Purple = Color3.fromRGB(180, 90, 255),
	Cyan = Color3.fromRGB(70, 240, 255), Orange = Color3.fromRGB(255, 160, 50), Pink = Color3.fromRGB(255, 110, 200),
}

local hasDraw = pcall(function() local d = Drawing.new("Line"); d:Remove() end)

----------------------------------------------------------------------
-- FEATURE: TARGETING (aimbot / silent aim / triggerbot)
----------------------------------------------------------------------
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local function visible(part)
	local origin = Camera.CFrame.Position
	rayParams.FilterDescendantsInstances = { char(LP), part.Parent }
	return workspace:Raycast(origin, part.Position - origin, rayParams) == nil
end

local function getAimPart(c, mode, mpos)
	local head = c:FindFirstChild("Head")
	local torso = c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso")
	local rootp = c:FindFirstChild("HumanoidRootPart")
	if mode == "Head" then return head end
	if mode == "Torso" then return torso end
	if mode == "Root" then return rootp end
	local best, bd
	for _, pt in ipairs({ head, torso, rootp }) do
		if pt then
			local sp, on = Camera:WorldToViewportPoint(pt.Position)
			local d = (Vector2.new(sp.X, sp.Y) - mpos).Magnitude
			if on and (not bd or d < bd) then best, bd = pt, d end
		end
	end
	return best
end

local function getTarget(fov)
	local mpos = UIS:GetMouseLocation()
	local bestP, bestPart, bestD = nil, nil, fov
	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LP and isEnemy(p) and alive(p) then
			local part = getAimPart(p.Character, V.aimPart or "Head", mpos)
			if part then
				local sp, on = Camera:WorldToViewportPoint(part.Position)
				if on then
					local d = (Vector2.new(sp.X, sp.Y) - mpos).Magnitude
					if d < bestD and (not V.visCheck or visible(part)) then
						bestP, bestPart, bestD = p, part, d
					end
				end
			end
		end
	end
	return bestP, bestPart
end

local aimCircle, silCircle
if hasDraw then
	aimCircle = Drawing.new("Circle")
	aimCircle.NumSides = 64; aimCircle.Thickness = 1; aimCircle.Filled = false
	aimCircle.Color = Color3.fromRGB(255, 255, 255); aimCircle.Visible = false
	silCircle = Drawing.new("Circle")
	silCircle.NumSides = 64; silCircle.Thickness = 1; silCircle.Filled = false
	silCircle.Color = Color3.fromRGB(50, 215, 70); silCircle.Visible = false
end

local silentPart = nil
local farmAimPart = nil -- set by the MM2 auto farm to force the aim onto a part
local hooksOk = false
pcall(function()
	if not (hookmetamethod and getnamecallmethod) then return end
	local chk = checkcaller or function() return false end
	local wrap = newcclosure or function(f) return f end
	local oldIndex
	oldIndex = hookmetamethod(game, "__index", wrap(function(self, k)
		if silentPart and not chk() and self == Mouse and (k == "Hit" or k == "Target") then
			if k == "Hit" then return silentPart.CFrame end
			return silentPart
		end
		return oldIndex(self, k)
	end))
	local oldNamecall
	oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
		local sp = silentPart
		if sp and not chk() then
			local m = getnamecallmethod()
			if self == workspace and m == "Raycast" then
				local a = { ... }
				if typeof(a[1]) == "Vector3" and typeof(a[2]) == "Vector3" then
					a[2] = (sp.Position - a[1]).Unit * math.max(a[2].Magnitude, 1)
					if setnamecallmethod then setnamecallmethod(m) end
					return oldNamecall(self, unpack(a))
				end
			elseif self == workspace.CurrentCamera and (m == "ViewportPointToRay" or m == "ScreenPointToRay") then
				local cp = Camera.CFrame.Position
				return Ray.new(cp, (sp.Position - cp).Unit)
			end
			if setnamecallmethod then setnamecallmethod(m) end
		end
		return oldNamecall(self, ...)
	end))
	hooksOk = true
end)

local aimLock = nil
local aimToggled = false
local function aimActive()
	local m = V.aimMode
	if m == "Always" then return true end
	if m == "M2 (Toggle)" then return aimToggled end
	return isDown("MouseButton2")
end
RunService:BindToRenderStep("BlackoutAim", Enum.RenderPriority.Last.Value + 1, function()
	if unloaded then return end
	local mpos = UIS:GetMouseLocation()

	if aimCircle then
		aimCircle.Visible = V.fovCircle and V.aimbot or false
		aimCircle.Radius = V.aimFov or 120
		aimCircle.Position = mpos
		silCircle.Visible = V.fovCircle and V.silent or false
		silCircle.Radius = V.silentFov or 150
		silCircle.Position = mpos
	end

	if V.silent and hooksOk and (not K.silentKey or isDown(K.silentKey)) then
		local _, part = getTarget(V.silentFov or 150)
		silentPart = part
	else
		silentPart = nil
	end

	if farmAimPart and farmAimPart.Parent then
		silentPart = farmAimPart
		local fpos = farmAimPart.Position + farmAimPart.AssemblyLinearVelocity * 0.08
		Camera.CFrame = CFrame.new(Camera.CFrame.Position, fpos)
	end

	if V.aimbot and aimActive() and not UIS:GetFocusedTextBox() then
		local p, part
		if V.aimSticky and aimLock and aimLock.Character and alive(aimLock) then
			p = aimLock
			part = getAimPart(p.Character, V.aimPart or "Head", mpos)
		end
		if not part then
			p, part = getTarget(V.aimFov or 120)
			aimLock = p
		end
		if part then
			local pos = part.Position + part.AssemblyLinearVelocity * (V.aimPred or 0)
			local goal = CFrame.new(Camera.CFrame.Position, pos)
			Camera.CFrame = Camera.CFrame:Lerp(goal, 1 / math.max(V.aimSmooth or 4, 1))
		end
	else
		aimLock = nil
	end
end)

local trigSince, lastShot = nil, 0
local safePos = nil
local origGravity = workspace.Gravity
bind(RunService.Heartbeat, function(dt)
	local h, r = hum(LP), root(LP)
	if h then
		if V.wsOn and not V.fly then
			if V.speedMethod == "CFrame" then
				if r and h.MoveDirection.Magnitude > 0 then
					r.CFrame = r.CFrame + h.MoveDirection * math.max((V.walkSpeed or 16) - 16, 0) * dt
				end
			else
				h.WalkSpeed = V.walkSpeed or 16
			end
		end
		if V.jpOn then
			h.UseJumpPower = true
			h.JumpPower = V.jumpPower or 50
		end
		if V.lowGrav then workspace.Gravity = V.gravity or 50 end
	end

	if r and h then
		-- Anti-Void
		if V.antiVoid then
			local floorY = math.max(workspace.FallenPartsDestroyHeight + 120, -5000)
			if h.FloorMaterial ~= Enum.Material.Air and r.Position.Y > floorY + 50 then
				safePos = r.Position
			elseif r.Position.Y < floorY and safePos then
				r.AssemblyLinearVelocity = Vector3.zero
				r.CFrame = CFrame.new(safePos + Vector3.new(0, 5, 0))
			end
		end
		-- Anti Fling (own velocity clamp)
		if V.antiFling then
			if r.AssemblyAngularVelocity.Magnitude > 50 or r.AssemblyLinearVelocity.Magnitude > 300 then
				r.AssemblyAngularVelocity = Vector3.zero
				r.AssemblyLinearVelocity = Vector3.zero
				if safePos then r.CFrame = CFrame.new(safePos + Vector3.new(0, 3, 0)) end
			end
			if not V.antiVoid and h.FloorMaterial ~= Enum.Material.Air then safePos = r.Position end
		end
	end

	-- Triggerbot
	if V.trigger and mouse1click then
		local t = Mouse.Target
		local ok = false
		if t then
			local m = t:FindFirstAncestorOfClass("Model")
			local p = m and Players:GetPlayerFromCharacter(m)
			if p and p ~= LP and isEnemy(p) and alive(p) then ok = true end
		end
		if ok then
			trigSince = trigSince or tick()
			if tick() - trigSince >= (V.trigDelay or 0.05) and tick() - lastShot > 0.08 then
				lastShot = tick()
				pcall(mouse1click)
			end
		else
			trigSince = nil
		end
	end
end)

local NC = { char = {}, veh = {}, charOn = false, vehOn = false }
function NC.restore(set)
	for part in pairs(set) do
		if part.Parent then pcall(function() part.CanCollide = true end) end
		set[part] = nil
	end
end
local stepCount = 0
bind(RunService.Stepped, function()
	stepCount = stepCount + 1
	-- vehicle collisions (Vehicle Fly)
	if V.vfly then
		local hh = hum(LP)
		local seat = hh and hh.SeatPart
		if seat then
			for _, bp in ipairs(seat:GetConnectedParts(true)) do
				if bp.CanCollide then
					NC.veh[bp] = true
					bp.CanCollide = false
				end
			end
		end
		NC.vehOn = true
	elseif NC.vehOn then
		NC.vehOn = false
		NC.restore(NC.veh)
	end
	-- character collisions (Noclip / Fly): remember what we turned off so it can be turned back on
	if V.noclip or V.fly then
		local c = char(LP)
		if c then
			for _, d in ipairs(c:GetDescendants()) do
				if d:IsA("BasePart") and d.CanCollide then
					NC.char[d] = true
					d.CanCollide = false
				end
			end
		end
		NC.charOn = true
	elseif NC.charOn then
		NC.charOn = false
		NC.restore(NC.char)
	end
	if V.antiFling and stepCount % 3 == 0 then
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP and p.Character then
				for _, d in ipairs(p.Character:GetChildren()) do
					if d:IsA("BasePart") and d.CanCollide then d.CanCollide = false end
				end
			end
		end
	end
end)

bind(UIS.JumpRequest, function()
	if V.infJump then
		local h = hum(LP)
		if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
	end
end)

bind(LP.Idled, function()
	if V.antiAfk then
		pcall(function()
			VirtualUser:CaptureController()
			VirtualUser:ClickButton2(Vector2.new())
		end)
	end
end)

----------------------------------------------------------------------
-- FEATURE: FLY / VEHICLE FLY
----------------------------------------------------------------------
local function makeFlyer(getPart, speedKey, plat)
	-- CFrame: positional movement from a held position (no sag, velocity stays zero).
	-- Velocity: sets velocity each physics step and cancels gravity.
	-- While flying (root only) the humanoid is kept in its standing state with WalkSpeed 0,
	-- so you keep the idle pose instead of the falling / swimming animation.
	local active, speed, lastDir = false, 0, Vector3.zero
	local fpos, locked, savedWS = nil, false, nil
	local lastFlat = nil
	local LOCK = { Enum.HumanoidStateType.Freefall, Enum.HumanoidStateType.FallingDown, Enum.HumanoidStateType.Jumping }
	local function lockHum(on)
		if not plat then return end
		local h = hum(LP)
		if not h then return end
		if on then
			if not locked then
				locked = true
				savedWS = h.WalkSpeed
				for _, st in ipairs(LOCK) do h:SetStateEnabled(st, false) end
			end
			h.WalkSpeed = 0
			h:ChangeState(Enum.HumanoidStateType.Running)
		elseif locked then
			locked = false
			for _, st in ipairs(LOCK) do h:SetStateEnabled(st, true) end
			h.WalkSpeed = savedWS or 16
			savedWS = nil
		end
	end
	local function clean()
		lockHum(false)
		if active then
			active = false
			speed = 0
			lastDir = Vector3.zero
			fpos = nil
			local part = getPart()
			if part then part.AssemblyLinearVelocity = Vector3.zero end
		end
	end
	local function step(on, dt)
		if not on then clean() return end
		local part = getPart()
		if not part then
			active = false
			fpos = nil
			lockHum(false)
			return
		end
		dt = dt or 0.016
		if not active or not fpos or (part.Position - fpos).Magnitude > 30 then fpos = part.Position end
		active = true
		lockHum(true)

		local cf = Camera.CFrame
		local move = Vector3.zero
		if not UIS:GetFocusedTextBox() then
			if UIS:IsKeyDown(Enum.KeyCode.W) then move = move + cf.LookVector end
			if UIS:IsKeyDown(Enum.KeyCode.S) then move = move - cf.LookVector end
			if UIS:IsKeyDown(Enum.KeyCode.D) then move = move + cf.RightVector end
			if UIS:IsKeyDown(Enum.KeyCode.A) then move = move - cf.RightVector end
		end
		local maxS = V[speedKey] or 60
		if move.Magnitude > 0 then lastDir = move.Unit end
		local target = move.Magnitude > 0 and maxS or 0
		speed = speed + (target - speed) * math.min(dt * 8, 1)
		if target == 0 and speed < 0.5 then speed = 0 end
		local vel = lastDir * speed
		local flat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
		if flat.Magnitude > 0.05 then
			lastFlat = flat.Unit
		elseif not lastFlat then
			local pl = part.CFrame.LookVector
			lastFlat = Vector3.new(pl.X, 0, pl.Z).Unit
		end
		local lv = lastFlat -- upright body turning with the camera; keeps last heading when looking straight down

		if V.flyMode == "Velocity" then
			part.AssemblyLinearVelocity = vel + Vector3.new(0, workspace.Gravity * dt, 0)
			part.AssemblyAngularVelocity = Vector3.zero
			fpos = part.Position
			if plat and lv.Magnitude > 0.01 then
				part.CFrame = CFrame.lookAt(part.Position, part.Position + lv)
			end
		else
			fpos = fpos + vel * dt
			part.AssemblyLinearVelocity = Vector3.zero
			part.AssemblyAngularVelocity = Vector3.zero
			if plat and lv.Magnitude > 0.01 then
				part.CFrame = CFrame.lookAt(fpos, fpos + lv)
			else
				part.CFrame = CFrame.new(fpos) * (part.CFrame - part.Position)
			end
		end
	end
	local function hold()
		if not active or not fpos or V.flyMode == "Velocity" then return end
		local part = getPart()
		if not part then return end
		part.AssemblyLinearVelocity = Vector3.zero
		if plat and lastFlat then
			part.CFrame = CFrame.lookAt(fpos, fpos + lastFlat)
		else
			part.CFrame = CFrame.new(fpos) * (part.CFrame - part.Position)
		end
	end
	return step, clean, hold
end

local flyStep, flyClean, flyHold = makeFlyer(function() return root(LP) end, "flySpeed", true)
local vflyStep, vflyClean, vflyHold = makeFlyer(function()
	local h = hum(LP)
	local s = h and h.SeatPart
	return s and (s.AssemblyRootPart or s) or nil
end, "vflySpeed", false)

----------------------------------------------------------------------
-- FEATURE: VISUALS (lighting, freecam, spectate, x-ray, fps boost)
----------------------------------------------------------------------
local L0 = {
	Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, GlobalShadows = Lighting.GlobalShadows,
	Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
	FogEnd = Lighting.FogEnd, FogStart = Lighting.FogStart,
}
local atmo = {}

local function lightingStep()
	if V.fullbright then
		Lighting.Brightness = 2
		Lighting.ClockTime = 14
		Lighting.GlobalShadows = false
		Lighting.Ambient = Color3.fromRGB(178, 178, 178)
		Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
	end
	if V.noFog then
		Lighting.FogEnd = 1e9
		Lighting.FogStart = 1e9
		for _, a in ipairs(Lighting:GetChildren()) do
			if a:IsA("Atmosphere") then
				if atmo[a] == nil then atmo[a] = a.Density end
				a.Density = 0
			end
		end
	end
end

local fc = { on = false, yaw = 0, pitch = 0, pos = Vector3.zero, anch = nil }
local function freecamSet(on)
	fc.on = on
	if on then
		local cf = Camera.CFrame
		fc.pos = cf.Position
		local x, y = cf:ToOrientation()
		fc.pitch, fc.yaw = x, y
		Camera.CameraType = Enum.CameraType.Scriptable
		local r = root(LP)
		if r then r.Anchored = true; fc.anch = r end
	else
		Camera.CameraType = Enum.CameraType.Custom
		UIS.MouseBehavior = Enum.MouseBehavior.Default
		if fc.anch then fc.anch.Anchored = false; fc.anch = nil end
	end
end
local function freecamStep(dt)
	if not fc.on then return end
	Camera.CameraType = Enum.CameraType.Scriptable
	if UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
		UIS.MouseBehavior = Enum.MouseBehavior.LockCurrentPosition
		local d = UIS:GetMouseDelta()
		fc.yaw = fc.yaw - d.X * 0.004
		fc.pitch = math.clamp(fc.pitch - d.Y * 0.004, -1.55, 1.55)
	else
		UIS.MouseBehavior = Enum.MouseBehavior.Default
	end
	local rot = CFrame.fromOrientation(fc.pitch, fc.yaw, 0)
	local mv = Vector3.zero
	if not UIS:GetFocusedTextBox() then
		if UIS:IsKeyDown(Enum.KeyCode.W) then mv = mv + rot.LookVector end
		if UIS:IsKeyDown(Enum.KeyCode.S) then mv = mv - rot.LookVector end
		if UIS:IsKeyDown(Enum.KeyCode.D) then mv = mv + rot.RightVector end
		if UIS:IsKeyDown(Enum.KeyCode.A) then mv = mv - rot.RightVector end
		if UIS:IsKeyDown(Enum.KeyCode.E) or UIS:IsKeyDown(Enum.KeyCode.Space) then mv = mv + Vector3.new(0, 1, 0) end
		if UIS:IsKeyDown(Enum.KeyCode.Q) or UIS:IsKeyDown(Enum.KeyCode.LeftShift) then mv = mv - Vector3.new(0, 1, 0) end
	end
	if mv.Magnitude > 0 then mv = mv.Unit end
	fc.pos = fc.pos + mv * ((V.fcSpeed or 3) * dt * 20)
	Camera.CFrame = CFrame.new(fc.pos) * rot
end

local function spectateStep()
	if not V.spectate then return end
	local p = findPlayer(V.specTarget or "")
	local h = p and hum(p)
	if h then Camera.CameraSubject = h end
end

local xr = {}
local function xrayOn()
	task.spawn(function()
		local n = 0
		for _, d in ipairs(workspace:GetDescendants()) do
			if not V.xray or unloaded then break end
			if d:IsA("BasePart") then
				local m = d:FindFirstAncestorOfClass("Model")
				if not (m and Players:GetPlayerFromCharacter(m)) then
					d.LocalTransparencyModifier = 0.7
					xr[#xr + 1] = d
				end
			end
			n = n + 1
			if n % 400 == 0 then task.wait() end
		end
	end)
end
local function xrayOff()
	for _, d in ipairs(xr) do pcall(function() d.LocalTransparencyModifier = 0 end) end
	xr = {}
end

local function fpsBoost()
	pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
	Lighting.GlobalShadows = false
	for _, e in ipairs(Lighting:GetChildren()) do
		if e:IsA("PostEffect") or e:IsA("Atmosphere") or e:IsA("Sky") == false and e:IsA("Clouds") then
			pcall(function() e.Enabled = false end)
		end
	end
	task.spawn(function()
		local n = 0
		for _, d in ipairs(workspace:GetDescendants()) do
			if unloaded then break end
			if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Smoke") or d:IsA("Fire") or d:IsA("Sparkles") then
				d.Enabled = false
			elseif d:IsA("BasePart") then
				d.Material = Enum.Material.SmoothPlastic
				d.Reflectance = 0
				d.CastShadow = false
			elseif d:IsA("Decal") or d:IsA("Texture") then
				d.Transparency = 1
			end
			n = n + 1
			if n % 300 == 0 then task.wait() end
		end
	end)
end

----------------------------------------------------------------------
-- FEATURE: ESP (Drawing API, throttled for full servers)
----------------------------------------------------------------------
local ESP = {}
local R15 = {
	{ "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
	{ "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" }, { "LeftLowerArm", "LeftHand" },
	{ "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
	{ "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" }, { "LeftLowerLeg", "LeftFoot" },
	{ "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local R6 = { { "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" }, { "Torso", "Left Leg" }, { "Torso", "Right Leg" } }

local function newD(t, p)
	local d = Drawing.new(t)
	for k, v in pairs(p) do d[k] = v end
	return d
end
local function espObj(p)
	local o = ESP[p]
	if o then return o end
	o = {
		box = newD("Square", { Thickness = 1, Filled = false }),
		name = newD("Text", { Size = 13, Center = true, Outline = true }),
		info = newD("Text", { Size = 12, Center = true, Outline = true }),
		snap = newD("Line", { Thickness = 1 }),
		hpBg = newD("Line", { Thickness = 4, Color = Color3.new(0, 0, 0) }),
		hp = newD("Line", { Thickness = 2 }),
		skel = {},
	}
	for i = 1, 14 do o.skel[i] = newD("Line", { Thickness = 1 }) end
	ESP[p] = o
	return o
end
local function espHideDrawings(o)
	o.box.Visible = false; o.name.Visible = false; o.info.Visible = false
	o.snap.Visible = false; o.hpBg.Visible = false; o.hp.Visible = false
	for _, l in ipairs(o.skel) do l.Visible = false end
end
local function espHide(o)
	espHideDrawings(o)
	if o.hl then o.hl.Enabled = false end
end
local function espRemove(p)
	local o = ESP[p]
	if not o then return end
	for _, k in ipairs({ "box", "name", "info", "snap", "hpBg", "hp" }) do pcall(function() o[k]:Remove() end) end
	for _, l in ipairs(o.skel) do pcall(function() l:Remove() end) end
	if o.hl then o.hl:Destroy() end
	ESP[p] = nil
end
bind(Players.PlayerRemoving, espRemove)

local function espColor(p, ally)
	if V.espTeamColors and p.Team then return p.TeamColor.Color end
	return ally and (COLORS[V.espAllyColor] or COLORS.Green) or (COLORS[V.espEnemyColor] or COLORS.Red)
end

local espWasOn = false
local frame = 0
local guiRef -- set after gui creation (Highlight parent)

local function espStep()
	if not hasDraw or not guiRef then return end
	if not V.esp then
		if espWasOn then
			for _, o in pairs(ESP) do espHide(o) end
			espWasOn = false
		end
		return
	end
	espWasOn = true
	local camPos = Camera.CFrame.Position
	local vp = Camera.ViewportSize
	local maxD = V.espMaxDist or 1500
	local chams = 0

	for i, p in ipairs(Players:GetPlayers()) do
		if p ~= LP then
			local o = espObj(p)
			local c = p.Character
			local r = c and c:FindFirstChild("HumanoidRootPart")
			local h = c and c:FindFirstChildOfClass("Humanoid")
			local show = r ~= nil and h ~= nil and h.Health > 0
			local ally = LP.Team ~= nil and p.Team == LP.Team and teamsMixed()
			if show and ally and not V.espAllies then show = false end
			local dist = show and (r.Position - camPos).Magnitude or 0
			if show and dist > maxD then show = false end

			if not show then
				espHide(o)
			else
				local col = espColor(p, ally)

				-- Chams (engine caps highlights, so limit how many we enable)
				if V.espChams and chams < 25 then
					chams = chams + 1
					if not o.hl then
						o.hl = Instance.new("Highlight")
						o.hl.FillTransparency = 0.5
						o.hl.OutlineTransparency = 0
						o.hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
						o.hl.Parent = guiRef
					end
					if o.hl.Parent ~= guiRef then o.hl.Parent = guiRef end
					o.hl.Adornee = c
					o.hl.FillColor = col
					o.hl.OutlineColor = col
					o.hl.Enabled = true
				elseif o.hl then
					o.hl.Enabled = false
				end

				-- far players refresh every third frame
				local skip = dist > 250 and ((frame + i) % 3 ~= 0)
				if not skip then
					local sp, on = Camera:WorldToViewportPoint(r.Position)
					if not on then
						espHideDrawings(o)
					else
						local head = c:FindFirstChild("Head")
						local top = Camera:WorldToViewportPoint((head and head.Position or r.Position) + Vector3.new(0, 0.7, 0))
						local bot = Camera:WorldToViewportPoint(r.Position - Vector3.new(0, 3, 0))
						local bh = math.abs(bot.Y - top.Y)
						local bw = bh * 0.55
						local bx, by = sp.X - bw / 2, top.Y

						o.box.Visible = V.espBox or false
						if V.espBox then
							o.box.Size = Vector2.new(bw, bh)
							o.box.Position = Vector2.new(bx, by)
							o.box.Color = col
						end

						o.name.Visible = V.espName or false
						if V.espName then
							o.name.Text = V.streamer and "Player" or p.DisplayName
							o.name.Position = Vector2.new(sp.X, by - 16)
							o.name.Color = col
						end

						local parts = {}
						if V.espDist then parts[#parts + 1] = math.floor(dist) .. "m" end
						if V.espItem then
							local tool = c:FindFirstChildOfClass("Tool")
							if tool then parts[#parts + 1] = tool.Name end
						end
						if #parts > 0 then
							o.info.Visible = true
							o.info.Text = table.concat(parts, " | ")
							o.info.Position = Vector2.new(sp.X, by + bh + 2)
							o.info.Color = Color3.new(1, 1, 1)
						else
							o.info.Visible = false
						end

						o.snap.Visible = V.espSnap or false
						if V.espSnap then
							o.snap.From = Vector2.new(vp.X / 2, vp.Y)
							o.snap.To = Vector2.new(sp.X, by + bh)
							o.snap.Color = col
						end

						o.hp.Visible = V.espHp or false
						o.hpBg.Visible = V.espHp or false
						if V.espHp then
							local ratio = math.clamp(h.Health / math.max(h.MaxHealth, 1), 0, 1)
							local x = bx - 5
							o.hpBg.From = Vector2.new(x, by + bh + 1)
							o.hpBg.To = Vector2.new(x, by - 1)
							o.hp.From = Vector2.new(x, by + bh)
							o.hp.To = Vector2.new(x, by + bh - bh * ratio)
							o.hp.Color = Color3.fromHSV(ratio * 0.33, 1, 1)
						end

						if V.espSkel then
							local map = c:FindFirstChild("UpperTorso") and R15 or R6
							for n = 1, 14 do
								local line = o.skel[n]
								local pair = map[n]
								local shown = false
								if pair then
									local a, b = c:FindFirstChild(pair[1]), c:FindFirstChild(pair[2])
									if a and b then
										local pa, oa = Camera:WorldToViewportPoint(a.Position)
										local pb, ob = Camera:WorldToViewportPoint(b.Position)
										if oa and ob then
											line.From = Vector2.new(pa.X, pa.Y)
											line.To = Vector2.new(pb.X, pb.Y)
											line.Color = col
											shown = true
										end
									end
								end
								line.Visible = shown
							end
						else
							for _, l in ipairs(o.skel) do l.Visible = false end
						end
					end
				end
			end
		end
	end
end

bind(RunService.Stepped, function(_, dt)
	flyStep(V.fly, dt)
	vflyStep(V.vfly, dt)
end)
bind(RunService.Heartbeat, function()
	if V.fly then flyHold() end
	if V.vfly then vflyHold() end
end)

bind(RunService.RenderStepped, function(dt)
	frame = frame + 1
	if V.fly then flyHold() end
	if V.vfly then vflyHold() end
	if V.customFov then Camera.FieldOfView = V.fov or 70 end
	freecamStep(dt)
	spectateStep()
	lightingStep()
	espStep()
end)

----------------------------------------------------------------------
-- FEATURE: TELEPORT / WAYPOINTS / SERVER
----------------------------------------------------------------------
local WP = {}
if hasFS and isfile(WP_FILE) then
	local ok, d = pcall(function() return HttpService:JSONDecode(readfile(WP_FILE)) end)
	if ok and type(d) == "table" then WP = d end
end
local function saveWP() if hasFS then pcall(writefile, WP_FILE, HttpService:JSONEncode(WP)) end end
local function wpNames()
	local t = {}
	for n in pairs(WP) do t[#t + 1] = n end
	table.sort(t)
	return t
end

local function tpTo(cf)
	local r = root(LP)
	if r then r.CFrame = cf end
end

local function rejoin()
	if #Players:GetPlayers() <= 1 then
		LP:Kick("\nRejoining...")
		task.wait()
		TeleportService:Teleport(game.PlaceId, LP)
	else
		TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP)
	end
end

local function getServers(order)
	local url = ("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=%s&limit=100"):format(game.PlaceId, order)
	local ok, res = pcall(function() return game:HttpGet(url) end)
	if not ok then return nil end
	local ok2, data = pcall(function() return HttpService:JSONDecode(res) end)
	if ok2 and data and data.data then return data.data end
end

bind(GuiService.ErrorMessageChanged, function(msg)
	if V.autoRejoin and msg ~= "" and not unloaded then
		task.wait(2)
		pcall(rejoin)
	end
end)
task.spawn(function()
	local ok, ov = pcall(function() return CoreGui:WaitForChild("RobloxPromptGui", 10):WaitForChild("promptOverlay", 10) end)
	if ok and ov then
		bind(ov.ChildAdded, function(c)
			if c.Name == "ErrorPrompt" and V.autoRejoin and not unloaded then
				task.wait(3)
				pcall(rejoin)
			end
		end)
	end
end)

----------------------------------------------------------------------
-- UI
----------------------------------------------------------------------
local C = {
	bg = Color3.fromRGB(8, 8, 8), side = Color3.fromRGB(11, 11, 11), card = Color3.fromRGB(17, 17, 17),
	sel = Color3.fromRGB(27, 27, 27), line = Color3.fromRGB(40, 40, 40), text = Color3.fromRGB(240, 240, 240),
	dim = Color3.fromRGB(140, 140, 140), acc = Color3.fromRGB(50, 215, 70),
}
local UIM = { W = 720, H = 450, HD = 56 }
do -- shrink the window on small screens (phones) so it never goes off screen
	local cam = workspace.CurrentCamera
	local vp = cam and cam.ViewportSize
	if vp and vp.X > 0 and vp.Y > 0 then
		UIM.W = math.clamp(vp.X - 24, 560, 720)
		UIM.H = math.clamp(vp.Y - 24, 260, 450)
	end
end
local function corner(o, r) new("UICorner", { CornerRadius = UDim.new(0, r or 6) }, o) end

local gui = new("ScreenGui", {
	Name = HttpService:GenerateGUID(false), ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
})
if not pcall(function() gui.Parent = (gethui and gethui()) or CoreGui end) then
	gui.Parent = LP:WaitForChild("PlayerGui")
end
guiRef = gui

local main = new("Frame", {
	Size = UDim2.fromOffset(UIM.W, UIM.H), Position = UDim2.new(0.5, -UIM.W / 2, 0.5, -UIM.H / 2),
	BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
}, gui)
corner(main, 12)
new("UIGradient", { Color = ColorSequence.new(Color3.fromRGB(24, 24, 24), Color3.fromRGB(5, 5, 5)), Rotation = 125 }, main)
new("UIStroke", { Color = C.line, Thickness = 1 }, main)

local topbar = new("Frame", { Size = UDim2.new(1, 0, 0, UIM.HD), BackgroundTransparency = 1 }, main)
new("TextLabel", {
	Size = UDim2.fromOffset(172, UIM.HD), Position = UDim2.fromOffset(18, 0), BackgroundTransparency = 1,
	Text = 'BLACKOUT <font color="rgb(150,150,150)">HUB</font>', RichText = true,
	TextColor3 = C.text, Font = Enum.Font.GothamBlack, TextSize = 19, TextXAlignment = Enum.TextXAlignment.Left,
}, topbar)
new("Frame", { Size = UDim2.fromOffset(2, 30), Position = UDim2.fromOffset(196, (UIM.HD - 30) / 2), BackgroundColor3 = C.text, BorderSizePixel = 0 }, topbar)
local function spaced(t) return (t:gsub(".", "%0 ")) end
new("TextLabel", {
	Size = UDim2.fromOffset(300, 16), Position = UDim2.fromOffset(210, 10), BackgroundTransparency = 1,
	Text = spaced("SCRIPT HUB"), TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 13,
	TextXAlignment = Enum.TextXAlignment.Left,
}, topbar)
new("TextLabel", {
	Size = UDim2.fromOffset(300, 14), Position = UDim2.fromOffset(210, 29), BackgroundTransparency = 1,
	Text = spaced("EXECUTE") .. "\u{2022} " .. spaced("EXPLOIT") .. "\u{2022} " .. spaced("DOMINATE"),
	TextColor3 = C.dim, Font = Enum.Font.GothamMedium, TextSize = 9, TextXAlignment = Enum.TextXAlignment.Left,
}, topbar)

local function badge(text, xOff, w)
	if UIM.W < 700 then return end
	local b = new("TextLabel", {
		Size = UDim2.fromOffset(w, 22), Position = UDim2.new(1, xOff, 0, (UIM.HD - 22) / 2), BackgroundColor3 = C.card, Text = text,
		TextColor3 = C.text, Font = Enum.Font.GothamMedium, TextSize = 11,
	}, topbar)
	corner(b, 6)
	new("UIStroke", { Color = C.line, Thickness = 1 }, b)
end
badge("Universal", -232, 62)
badge(VERSION, -162, 42)

local function topBtn(text, xOff)
	return new("TextButton", {
		Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, xOff, 0, (UIM.HD - 30) / 2), BackgroundTransparency = 1, Text = text,
		TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 16, AutoButtonColor = false,
	}, topbar)
end
local minBtn, closeBtn = topBtn("-", -70), topBtn("X", -38)

new("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 0, UIM.HD), BackgroundColor3 = C.line, BorderSizePixel = 0 }, main)

local sidebar = new("Frame", {
	Size = UDim2.new(0, 170, 1, -(UIM.HD + 1)), Position = UDim2.new(0, 0, 0, UIM.HD + 1), BackgroundColor3 = C.side, BorderSizePixel = 0,
}, main)
corner(sidebar, 12)
new("Frame", { Size = UDim2.new(0, 12, 1, 0), Position = UDim2.new(1, -12, 0, 0), BackgroundColor3 = C.side, BorderSizePixel = 0 }, sidebar)
new("Frame", { Size = UDim2.new(0, 12, 0, 12), BackgroundColor3 = C.side, BorderSizePixel = 0 }, sidebar)
new("Frame", { Size = UDim2.new(0, 1, 1, 0), Position = UDim2.new(1, -1, 0, 0), BackgroundColor3 = C.line, BorderSizePixel = 0 }, sidebar)

local tabHolder = new("ScrollingFrame", {
	Size = UDim2.new(1, -16, 1, -80), Position = UDim2.fromOffset(8, 10), BackgroundTransparency = 1, BorderSizePixel = 0,
	ScrollBarThickness = 2, ScrollBarImageColor3 = Color3.fromRGB(60, 60, 60), CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y,
}, sidebar)
new("UIListLayout", { Padding = UDim.new(0, 4) }, tabHolder)

-- profile card
local profile = new("Frame", { Size = UDim2.new(1, -16, 0, 48), Position = UDim2.new(0, 8, 1, -56), BackgroundColor3 = C.card }, sidebar)
corner(profile, 8)
new("UIStroke", { Color = C.line, Thickness = 1 }, profile)
local avatar = new("ImageLabel", { Size = UDim2.fromOffset(34, 34), Position = UDim2.fromOffset(8, 7), BackgroundColor3 = C.sel, BorderSizePixel = 0 }, profile)
corner(avatar, 17)
task.spawn(function()
	local ok, img = pcall(function()
		return Players:GetUserThumbnailAsync(LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size48x48)
	end)
	if ok and not unloaded then avatar.Image = img end
end)
local profName = new("TextLabel", {
	Size = UDim2.new(1, -56, 0, 16), Position = UDim2.fromOffset(50, 8), BackgroundTransparency = 1, Text = LP.DisplayName,
	TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
	TextTruncate = Enum.TextTruncate.AtEnd,
}, profile)
new("TextLabel", {
	Size = UDim2.new(1, -56, 0, 14), Position = UDim2.fromOffset(50, 25), BackgroundTransparency = 1,
	Text = (identifyexecutor and identifyexecutor()) or "Executor", TextColor3 = C.dim, Font = Enum.Font.Gotham,
	TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
}, profile)

local content = new("Frame", { Size = UDim2.new(1, -170, 1, -(UIM.HD + 1)), Position = UDim2.new(0, 170, 0, UIM.HD + 1), BackgroundTransparency = 1 }, main)
local pageTitle = new("TextLabel", {
	Size = UDim2.new(1, -24, 0, 34), Position = UDim2.fromOffset(14, 0), BackgroundTransparency = 1, Text = "",
	TextColor3 = C.text, Font = Enum.Font.GothamBold, TextSize = 15, TextXAlignment = Enum.TextXAlignment.Left,
}, content)
new("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromOffset(0, 34), BackgroundColor3 = C.line, BorderSizePixel = 0 }, content)

-- dropdown popup
local popup = new("ScrollingFrame", {
	Visible = false, BackgroundColor3 = C.side, BorderSizePixel = 0, ZIndex = 60, ScrollBarThickness = 3,
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
}, gui)
corner(popup, 6)
new("UIStroke", { Color = C.line }, popup)
new("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }, popup)
local popupAnchor
local function closePopup() popup.Visible = false; popupAnchor = nil end
local function openPopup(anchor, list, onPick)
	if popup.Visible and popupAnchor == anchor then closePopup() return end
	for _, c in ipairs(popup:GetChildren()) do
		if c:IsA("TextButton") then c:Destroy() end
	end
	if #list == 0 then list = { "(none)" } end
	local w = math.max(anchor.AbsoluteSize.X, 170)
	for i, item in ipairs(list) do
		local b = new("TextButton", {
			Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = "  " .. item, TextColor3 = C.text,
			Font = Enum.Font.Gotham, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 61, LayoutOrder = i,
			AutoButtonColor = true,
		}, popup)
		b.MouseButton1Click:Connect(function()
			closePopup()
			if item ~= "(none)" then onPick(item) end
		end)
	end
	popup.Size = UDim2.fromOffset(w, math.min(#list, 7) * 24)
	popup.Position = UDim2.fromOffset(anchor.AbsolutePosition.X + anchor.AbsoluteSize.X - w, anchor.AbsolutePosition.Y + anchor.AbsoluteSize.Y + 2)
	popup.Visible = true
	popupAnchor = anchor
end

-- toast
local lastToast
local function notify(msg)
	if lastToast then lastToast:Destroy() end
	local f = new("TextLabel", {
		Size = UDim2.fromOffset(280, 34), Position = UDim2.new(1, -296, 1, -54), BackgroundColor3 = Color3.fromRGB(0, 0, 0),
		Text = msg, TextColor3 = Color3.fromRGB(255, 255, 255), Font = Enum.Font.GothamMedium, TextSize = 12, BorderSizePixel = 0, ZIndex = 80,
	}, gui)
	corner(f, 6)
	new("UIStroke", { Color = Color3.fromRGB(255, 255, 255), Thickness = 1 }, f)
	lastToast = f
	task.delay(4, function() if f.Parent then f:Destroy() end end)
end

-- tabs
local Tabs, LO = {}, 0
local function selectTab(t)
	closePopup()
	for _, o in ipairs(Tabs) do
		o.page.Visible = (o == t)
		o.bar.Visible = (o == t)
		o.btn.BackgroundTransparency = (o == t) and 0 or 1
		o.btn.TextColor3 = (o == t) and C.text or C.dim
	end
	pageTitle.Text = t.name
end
local function addTab(name)
	local btn = new("TextButton", {
		Size = UDim2.new(1, 0, 0, 36), BackgroundColor3 = C.sel, BackgroundTransparency = 1, Text = "     " .. name,
		TextColor3 = C.dim, Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
		AutoButtonColor = false,
	}, tabHolder)
	corner(btn, 8)
	local bar = new("Frame", { Size = UDim2.fromOffset(3, 16), Position = UDim2.new(0, 4, 0.5, -8), BackgroundColor3 = C.text, Visible = false, BorderSizePixel = 0 }, btn)
	corner(bar, 2)
	local page = new("ScrollingFrame", {
		Size = UDim2.new(1, 0, 1, -35), Position = UDim2.fromOffset(0, 35), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = C.line, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
	}, content)
	new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, page)
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 14), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 12) }, page)
	local t = { btn = btn, bar = bar, page = page, name = name }
	btn.MouseButton1Click:Connect(function() selectTab(t) end)
	Tabs[#Tabs + 1] = t
	if #Tabs == 1 then selectTab(t) end
	return page
end

-- element builders
local Reg, Init, Refresh = {}, {}, {}
local listening

local function row(page, h)
	LO = LO + 1
	local f = new("Frame", { Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = C.card, BorderSizePixel = 0, LayoutOrder = LO }, page)
	corner(f, 8)
	new("UIStroke", { Color = C.line, Thickness = 1 }, f)
	return f
end
local function rowLabel(r, text, desc)
	new("TextLabel", {
		Size = UDim2.new(1, -210, 0, 16), Position = UDim2.new(0, 12, 0, desc and 7 or 11), BackgroundTransparency = 1, Text = text,
		TextColor3 = C.text, Font = Enum.Font.GothamMedium, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
	}, r)
	if desc then
		new("TextLabel", {
			Size = UDim2.new(1, -210, 0, 14), Position = UDim2.new(0, 12, 0, 25), BackgroundTransparency = 1, Text = desc,
			TextColor3 = C.dim, Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
			TextTruncate = Enum.TextTruncate.AtEnd,
		}, r)
	end
end
local function section(page, text)
	LO = LO + 1
	new("TextLabel", {
		Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = text, TextColor3 = C.text,
		Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = LO,
	}, page)
end
local function bindText(key)
	return K[key] and (K[key]:gsub("MouseButton", "M")) or "None"
end
local KB = {}
local function keyButton(parent, key, xOff, w)
	local b = new("TextButton", {
		Size = UDim2.fromOffset(w, 20), Position = UDim2.new(1, xOff, 0.5, -10), BackgroundColor3 = C.bg, Text = bindText(key),
		TextColor3 = C.dim, Font = Enum.Font.Gotham, TextSize = 11, AutoButtonColor = false,
	}, parent)
	corner(b, 4)
	KB[key] = KB[key] or {}
	KB[key][#KB[key] + 1] = b
	b.MouseButton1Click:Connect(function()
		listening = { key = key, btn = b }
		b.Text = "..."
	end)
	return b
end

local function toggle(page, label, key, default, cb, desc)
	if V[key] == nil then V[key] = false end -- every switch always starts off
	local r = row(page, desc and 48 or 38)
	rowLabel(r, label, desc)
	local sw = new("TextButton", {
		Size = UDim2.fromOffset(34, 18), Position = UDim2.new(1, -46, 0.5, -9), Text = "", AutoButtonColor = false,
		BackgroundColor3 = C.line, BorderSizePixel = 0,
	}, r)
	corner(sw, 9)
	local dot = new("Frame", { Size = UDim2.fromOffset(14, 14), BackgroundColor3 = C.text, BorderSizePixel = 0 }, sw)
	corner(dot, 7)
	local function render()
		sw.BackgroundColor3 = V[key] and C.acc or C.line
		dot.Position = V[key] and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
	end
	local function set(v)
		V[key] = v
		render()
		if cb then task.spawn(cb, v) end
		save()
	end
	sw.MouseButton1Click:Connect(function() set(not V[key]) end)
	render()
	keyButton(r, key, -110, 56)
	Reg[key] = { fire = function() set(not V[key]) end, cb = cb }
	if cb then Init[#Init + 1] = function() if V[key] then cb(true) end end end
end

local function slider(page, label, key, min, max, default, step, cb, desc)
	if V[key] == nil then V[key] = default end
	local r = row(page, desc and 66 or 54)
	rowLabel(r, label, desc)
	local val = new("TextLabel", {
		Size = UDim2.fromOffset(80, 16), Position = UDim2.new(1, -92, 0, 11), BackgroundTransparency = 1, Text = "",
		TextColor3 = C.text, Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right,
	}, r)
	local hit = new("TextButton", { Size = UDim2.new(1, -24, 0, 22), Position = UDim2.fromOffset(12, desc and 40 or 28), BackgroundTransparency = 1, Text = "" }, r)
	local bar = new("Frame", { Size = UDim2.new(1, 0, 0, 4), Position = UDim2.new(0, 0, 0.5, -2), BackgroundColor3 = C.line, BorderSizePixel = 0 }, hit)
	corner(bar, 2)
	local fill = new("Frame", { Size = UDim2.new(0, 0, 1, 0), BackgroundColor3 = C.text, BorderSizePixel = 0 }, bar)
	corner(fill, 2)
	local knob = new("Frame", { Size = UDim2.fromOffset(14, 14), BackgroundColor3 = C.text, BorderSizePixel = 0 }, bar)
	corner(knob, 7)
	local function render()
		local a = math.clamp((V[key] - min) / (max - min), 0, 1)
		fill.Size = UDim2.new(a, 0, 1, 0)
		knob.Position = UDim2.new(a, -7, 0.5, -7)
		val.Text = tostring(V[key])
	end
	local dragging = false
	local function upd(x)
		local a = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
		local v = min + (max - min) * a
		v = math.floor(v / step + 0.5) * step
		V[key] = tonumber(string.format("%.3f", v))
		render()
		if cb then cb(V[key]) end
		save()
	end
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			upd(i.Position.X)
		end
	end)
	bind(UIS.InputChanged, function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			upd(i.Position.X)
		end
	end)
	bind(UIS.InputEnded, function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
	end)
	render()
end

local function dropdown(page, label, key, opts, default, cb, desc)
	if V[key] == nil then V[key] = default end
	local r = row(page, desc and 48 or 40)
	rowLabel(r, label, desc)
	local b = new("TextButton", {
		Size = UDim2.fromOffset(150, 26), Position = UDim2.new(1, -162, 0.5, -13), BackgroundColor3 = C.bg,
		Text = tostring(V[key] or "Select"), TextColor3 = C.text, Font = Enum.Font.Gotham, TextSize = 12, AutoButtonColor = false,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, r)
	corner(b, 5)
	new("UIStroke", { Color = C.line }, b)
	b.MouseButton1Click:Connect(function()
		local list = type(opts) == "function" and opts() or opts
		openPopup(b, list, function(item)
			V[key] = item
			b.Text = item
			if cb then task.spawn(cb, item) end
			save()
		end)
	end)
end

local function button(page, label, btnText, cb, desc)
	local r = row(page, desc and 48 or 38)
	rowLabel(r, label, desc)
	local b = new("TextButton", {
		Size = UDim2.fromOffset(110, 24), Position = UDim2.new(1, -122, 0.5, -12), BackgroundColor3 = C.line, Text = btnText,
		TextColor3 = C.text, Font = Enum.Font.GothamMedium, TextSize = 12, AutoButtonColor = true,
	}, r)
	corner(b, 5)
	b.MouseButton1Click:Connect(function() task.spawn(cb) end)
	return r
end

local function textbox(page, label, placeholder, cb)
	local r = row(page, 38)
	rowLabel(r, label)
	local tb = new("TextBox", {
		Size = UDim2.fromOffset(190, 24), Position = UDim2.new(1, -202, 0.5, -12), BackgroundColor3 = C.bg, Text = "",
		PlaceholderText = placeholder, TextColor3 = C.text, PlaceholderColor3 = C.dim, Font = Enum.Font.Gotham,
		TextSize = 12, ClearTextOnFocus = false,
	}, r)
	corner(tb, 4)
	tb.FocusLost:Connect(function() cb(tb.Text) end)
end

local function holdKey(page, label, key, default)
	if K[key] == nil and firstRun then K[key] = default end
	local r = row(page, 38)
	rowLabel(r, label)
	keyButton(r, key, -92, 80)
end

local HK = {}
local function hotkeyRow(page, label, key, default, defaultOn)
	HK[key] = label
	if K[key] == nil then K[key] = default end
	if V["hk_" .. key] == nil then V["hk_" .. key] = (defaultOn ~= false) end
	local r = row(page, 38)
	rowLabel(r, label .. " Hotkey")
	local sw = new("TextButton", {
		Size = UDim2.fromOffset(34, 18), Position = UDim2.new(1, -46, 0.5, -9), Text = "", AutoButtonColor = false,
		BackgroundColor3 = C.line, BorderSizePixel = 0,
	}, r)
	corner(sw, 9)
	local dot = new("Frame", { Size = UDim2.fromOffset(14, 14), BackgroundColor3 = C.text, BorderSizePixel = 0 }, sw)
	corner(dot, 7)
	local hkey = "hk_" .. key
	local function render()
		sw.BackgroundColor3 = V[hkey] and C.acc or C.line
		dot.Position = V[hkey] and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
	end
	sw.MouseButton1Click:Connect(function() V[hkey] = not V[hkey]; render() end)
	render()
	keyButton(r, key, -110, 56)
end

local function idRow(page, label, getter)
	local r = row(page, 38)
	rowLabel(r, label)
	local v = new("TextLabel", {
		Size = UDim2.fromOffset(150, 16), Position = UDim2.new(1, -290, 0.5, -8), BackgroundTransparency = 1, Text = "",
		TextColor3 = C.dim, Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, r)
	local b = new("TextButton", {
		Size = UDim2.fromOffset(110, 24), Position = UDim2.new(1, -122, 0.5, -12), BackgroundColor3 = C.line, Text = "Copy",
		TextColor3 = C.text, Font = Enum.Font.GothamMedium, TextSize = 12,
	}, r)
	corner(b, 5)
	b.MouseButton1Click:Connect(function()
		if setclipboard then
			setclipboard(getter())
			notify(label .. " copied")
		else
			notify("setclipboard not supported")
		end
	end)
	local function refresh() v.Text = V.streamer and "Hidden" or getter() end
	Refresh[#Refresh + 1] = refresh
	refresh()
end

----------------------------------------------------------------------
-- TABS
----------------------------------------------------------------------
-- PLAYER
do
	local p = addTab("Player")
	section(p, "Movement")
	dropdown(p, "Speed Method", "speedMethod", { "Humanoid", "CFrame" }, "Humanoid", nil, "CFrame moves you directly and leaves WalkSpeed untouched")
	toggle(p, "Enable WalkSpeed", "wsOn", false, function(v)
		if not v then local h = hum(LP); if h then h.WalkSpeed = 16 end end
	end)
	slider(p, "WalkSpeed", "walkSpeed", 0, 300, 16, 1)
	toggle(p, "Enable JumpPower", "jpOn", false, function(v)
		if not v then local h = hum(LP); if h then h.JumpPower = 50 end end
	end)
	slider(p, "JumpPower", "jumpPower", 0, 300, 50, 1)
	section(p, "Flight")
	dropdown(p, "Fly Method", "flyMode", { "CFrame", "Velocity" }, "CFrame", nil, "CFrame is smoothest, Velocity looks like normal physics")
	toggle(p, "Fly", "fly", false, function(v) if not v then flyClean() end end, "WASD, look up or down to go up or down")
	slider(p, "Fly Speed", "flySpeed", 10, 300, 60, 1)
	toggle(p, "Vehicle Fly", "vfly", false, function(v) if not v then vflyClean() end end, "Sit in a vehicle first")
	slider(p, "Vehicle Fly Speed", "vflySpeed", 10, 500, 80, 1)
	section(p, "Character")
	toggle(p, "Noclip", "noclip", false)
	toggle(p, "Infinite Jump", "infJump", false)
	toggle(p, "Low Gravity", "lowGrav", false, function(v)
		workspace.Gravity = v and (V.gravity or 50) or origGravity
	end)
	slider(p, "Gravity", "gravity", 10, 196, 50, 1, function(v)
		if V.lowGrav then workspace.Gravity = v end
	end)
	section(p, "Protection")
	toggle(p, "Anti Fling", "antiFling", false)
	toggle(p, "Anti-Void", "antiVoid", false)
	toggle(p, "Anti-AFK", "antiAfk", false)
end

-- COMBAT
do
	local p = addTab("Combat")
	section(p, "Aimbot")
	toggle(p, "Aimbot", "aimbot", false)
	dropdown(p, "Aim Key", "aimMode", { "M2 (Hold)", "M2 (Toggle)", "Always" }, (UIS.TouchEnabled and not UIS.KeyboardEnabled) and "Always" or "M2 (Hold)", function() aimToggled = false end, "Hold: lock while M2 is held. Toggle: M2 turns the lock on/off. Always: always on")
	dropdown(p, "Aim At", "aimPart", { "Head", "Torso", "Root", "Closest" }, "Head", nil, "Closest = body part nearest your crosshair")
	slider(p, "FOV", "aimFov", 10, 500, 120, 1)
	toggle(p, "Show FOV Circle", "fovCircle", true)
	slider(p, "Smoothness", "aimSmooth", 1, 20, 4, 1)
	slider(p, "Prediction", "aimPred", 0, 0.3, 0.12, 0.01, nil, "Keep on 0.12 for best accuracy")
	toggle(p, "Sticky Target", "aimSticky", true)
	section(p, "Silent Aim")
	toggle(p, "Silent Aim", "silent", false, function(v)
		if v and not hooksOk then notify("Executor lacks hookmetamethod: Silent Aim unavailable") end
	end)
	holdKey(p, "Silent Aim Key (hold, optional)", "silentKey", nil)
	slider(p, "Silent Aim FOV", "silentFov", 10, 500, 150, 1)
	section(p, "Triggerbot")
	toggle(p, "Triggerbot", "trigger", false)
	slider(p, "Trigger Delay (s)", "trigDelay", 0, 0.5, 0.05, 0.01)
	section(p, "Filters")
	toggle(p, "Team Check", "teamCheck", true)
	toggle(p, "Visible Check", "visCheck", false)
end

-- ESP
do
	local p = addTab("ESP")
	if not hasDraw then notify("Drawing API missing: ESP and FOV circle unavailable") end
	section(p, "ESP")
	toggle(p, "Enable ESP", "esp", false)
	toggle(p, "Name", "espName", true)
	toggle(p, "Box", "espBox", true)
	toggle(p, "Skeleton", "espSkel", false)
	toggle(p, "Chams", "espChams", false)
	toggle(p, "Snap Lines", "espSnap", false)
	toggle(p, "Health Bar", "espHp", true)
	toggle(p, "Distance", "espDist", true)
	toggle(p, "Held Item", "espItem", false)
	toggle(p, "Show Teammates", "espAllies", false)
	section(p, "Colors & Range")
	toggle(p, "Use Team Colors", "espTeamColors", false)
	dropdown(p, "Enemy Color", "espEnemyColor", COLOR_NAMES, "Red")
	dropdown(p, "Teammate Color", "espAllyColor", COLOR_NAMES, "Green")
	slider(p, "Max Distance", "espMaxDist", 100, 5000, 1500, 50)
end

-- VISUALS
do
	local p = addTab("Visuals")
	section(p, "World")
	toggle(p, "Fullbright", "fullbright", false, function(v)
		if not v then
			Lighting.Brightness = L0.Brightness; Lighting.ClockTime = L0.ClockTime; Lighting.GlobalShadows = L0.GlobalShadows
			Lighting.Ambient = L0.Ambient; Lighting.OutdoorAmbient = L0.OutdoorAmbient
		end
	end)
	toggle(p, "No Fog", "noFog", false, function(v)
		if not v then
			Lighting.FogEnd = L0.FogEnd; Lighting.FogStart = L0.FogStart
			for a, d in pairs(atmo) do pcall(function() a.Density = d end) end
		end
	end)
	toggle(p, "X-Ray", "xray", false, function(v) if v then xrayOn() else xrayOff() end end, "Makes the map see-through")
	button(p, "FPS Boost", "Apply", function()
		fpsBoost()
		notify("FPS Boost applied")
	end, "Lowers quality, removes effects (not reversible until rejoin)")
	section(p, "Camera")
	toggle(p, "Custom FOV", "customFov", false, function(v) if not v then Camera.FieldOfView = 70 end end)
	slider(p, "Field of View", "fov", 30, 120, 70, 1)
	toggle(p, "Freecam", "freecam", false, function(v) freecamSet(v) end, "WASD + E/Q, hold right mouse to look")
	slider(p, "Freecam Speed", "fcSpeed", 1, 10, 3, 0.5)
	dropdown(p, "Spectate Target", "specTarget", playerOptions, nil)
	toggle(p, "Spectate", "spectate", false, function(v)
		if not v then
			local h = hum(LP)
			if h then Camera.CameraSubject = h end
		end
	end)
end

-- TELEPORT
do
	local p = addTab("Teleport")
	section(p, "Players")
	dropdown(p, "Player", "tpTarget", playerOptions, nil)
	button(p, "Teleport to Player", "Teleport", function()
		local t = findPlayer(V.tpTarget or "")
		local r = t and root(t)
		if r then tpTo(r.CFrame * CFrame.new(0, 0, 3)) else notify("Pick a valid player") end
	end)
	toggle(p, "Ctrl + Click Teleport", "ctrlTp", false)
	section(p, "Waypoints (saved per game)")
	local wpName = ""
	textbox(p, "Waypoint Name", "optional", function(t) wpName = t end)
	button(p, "Save Current Position", "Save", function()
		local r = root(LP)
		if not r then return end
		local n = (wpName ~= "" and wpName) or ("Waypoint " .. (#wpNames() + 1))
		WP[n] = { r.Position.X, r.Position.Y, r.Position.Z }
		saveWP()
		notify("Saved " .. n)
	end)
	dropdown(p, "Waypoint", "wpSel", wpNames, nil)
	button(p, "Teleport to Waypoint", "Teleport", function()
		local w = WP[V.wpSel or ""]
		if w then tpTo(CFrame.new(w[1], w[2] + 3, w[3])) else notify("Pick a waypoint") end
	end)
	button(p, "Delete Waypoint", "Delete", function()
		if V.wpSel and WP[V.wpSel] then
			WP[V.wpSel] = nil
			saveWP()
			notify("Deleted " .. V.wpSel)
		end
	end)
end

-- SERVER
do
	local p = addTab("Server")
	section(p, "Server")
	button(p, "Rejoin", "Rejoin", rejoin)
	button(p, "Server Hop", "Hop", function()
		local list = getServers("Desc")
		if not list then notify("Could not fetch server list (HttpGet blocked?)") return end
		local pick = {}
		for _, s in ipairs(list) do
			if s.id ~= game.JobId and s.playing < s.maxPlayers then pick[#pick + 1] = s.id end
		end
		if #pick == 0 then notify("No other servers found") return end
		TeleportService:TeleportToPlaceInstance(game.PlaceId, pick[math.random(#pick)], LP)
	end)
	button(p, "Join Smallest Server", "Join", function()
		local list = getServers("Asc")
		if not list then notify("Could not fetch server list (HttpGet blocked?)") return end
		for _, s in ipairs(list) do
			if s.id ~= game.JobId and s.playing > 0 and s.playing < s.maxPlayers then
				TeleportService:TeleportToPlaceInstance(game.PlaceId, s.id, LP)
				return
			end
		end
		notify("No suitable server found")
	end)
	toggle(p, "Auto Rejoin", "autoRejoin", false, nil, "Rejoin automatically when kicked or disconnected")
	section(p, "IDs")
	idRow(p, "Place ID", function() return tostring(game.PlaceId) end)
	idRow(p, "Job ID", function() return tostring(game.JobId) end)
end

-- TIMEBOMB DUELS
do
	local p = addTab("Timebomb Duels")
	local TBD = { timerName = nil, remoteName = nil, cachedTimer = nil, lastScan = 0, lastPass = 0 }
	local TIMER_KEYS = { "timer", "time", "countdown", "fuse" }

	local function looksLikeTimer(name)
		name = name:lower()
		for _, k in ipairs(TIMER_KEYS) do
			if name:find(k, 1, true) then return true end
		end
		return false
	end

	local function readVal(inst)
		if inst:IsA("NumberValue") or inst:IsA("IntValue") then
			return inst.Value
		elseif inst:IsA("TextLabel") and inst.Visible then
			return tonumber(inst.Text:match("%d+%.?%d*"))
		end
	end

	-- returns the bomb instance if you are holding it
	local function findBomb()
		local c = char(LP)
		if not c then return nil end
		if c:GetAttribute("HasBomb") then return c end
		for _, d in ipairs(c:GetDescendants()) do
			if d.Name:lower():find("bomb", 1, true) then return d end
		end
		return nil
	end

	local function getTimer(bomb)
		if TBD.cachedTimer and TBD.cachedTimer.Parent then
			local v = readVal(TBD.cachedTimer)
			if v then return v end
		end
		TBD.cachedTimer = nil
		if os.clock() - TBD.lastScan < 0.5 then return nil end
		TBD.lastScan = os.clock()
		local roots = {}
		for _, cand in ipairs({ 1, 2, 3 }) do
			local r = (cand == 1 and bomb) or (cand == 2 and char(LP)) or LP:FindFirstChild("PlayerGui")
			if r then roots[#roots + 1] = r end
		end
		for _, rt in ipairs(roots) do
			for k, v in pairs(rt:GetAttributes()) do
				if type(v) == "number" and looksLikeTimer(k) then return v end
			end
			for _, d in ipairs(rt:GetDescendants()) do
				local match
				if TBD.timerName then match = (d.Name == TBD.timerName) else match = looksLikeTimer(d.Name) end
				if match then
					local v = readVal(d)
					if v then
						TBD.cachedTimer = d
						return v
					end
				end
			end
		end
		return nil
	end

	local function getEnemy()
		local mine = root(LP)
		if not mine then return nil end
		local best, bestD
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl ~= LP then
				local h, r = hum(pl), root(pl)
				if h and r and h.Health > 0 then
					local d = (r.Position - mine.Position).Magnitude
					if not bestD or d < bestD then best, bestD = pl, d end
				end
			end
		end
		return best
	end

	local function findRemote()
		for _, d in ipairs(game:GetService("ReplicatedStorage"):GetDescendants()) do
			if d:IsA("RemoteEvent") then
				if TBD.remoteName then
					if d.Name == TBD.remoteName then return d end
				else
					local n = d.Name:lower()
					if n:find("pass") or n:find("throw") or n:find("give") then return d end
				end
			end
		end
	end

	local function tryRemote(enemy)
		local r = findRemote()
		if not r then return false end
		r:FireServer(enemy.Character)
		return true
	end
	local function tryTouch(bomb, enemy)
		if not firetouchinterest then return false end
		local part = bomb:IsA("BasePart") and bomb or bomb:FindFirstChildWhichIsA("BasePart", true)
		local er = root(enemy)
		if not (part and er) then return false end
		firetouchinterest(part, er, 0)
		firetouchinterest(part, er, 1)
		return true
	end
	local function tryActivate()
		local tool = char(LP) and char(LP):FindFirstChildOfClass("Tool")
		if tool then tool:Activate() return true end
		return false
	end
	local function passBomb(bomb)
		local enemy = getEnemy()
		if not enemy then return false end
		local m = V.tbdMethod
		if m == "Remote" then return tryRemote(enemy) end
		if m == "Touch" then return tryTouch(bomb, enemy) end
		if m == "Activate" then return tryActivate() end
		return tryRemote(enemy) or tryTouch(bomb, enemy) or tryActivate()
	end

	section(p, "Auto Pass")
	toggle(p, "Auto Pass", "tbdAutoPass", false, nil, "Passes the bomb to your opponent when the timer hits the slider value")
	slider(p, "Pass At (seconds left)", "tbdPassAt", 0, 10, 3, 0.1, nil, "The countdown starts at 10")
	dropdown(p, "Pass Method", "tbdMethod", { "Auto", "Remote", "Touch", "Activate" }, "Auto", nil, "Auto tries remote, then touch, then tool click")

	section(p, "Detection (only if auto-detect fails)")
	textbox(p, "Timer Name", "exact name", function(t)
		TBD.timerName = (t ~= "") and t or nil
		TBD.cachedTimer = nil
	end)
	textbox(p, "Pass Remote", "exact name", function(t)
		TBD.remoteName = (t ~= "") and t or nil
	end)
	button(p, "Scan Remotes", "Scan", function()
		local n = 0
		for _, d in ipairs(game:GetService("ReplicatedStorage"):GetDescendants()) do
			if d:IsA("RemoteEvent") or d:IsA("RemoteFunction") then
				n = n + 1
				print("[TBD] " .. d.ClassName .. ": " .. d:GetFullName())
			end
		end
		notify("Found " .. n .. " remotes, see the console (F9)")
	end, "Prints every remote name to the console")

	local sr = row(p, 38)
	rowLabel(sr, "Status")
	local st = new("TextLabel", {
		Size = UDim2.fromOffset(220, 16), Position = UDim2.new(1, -232, 0.5, -8), BackgroundTransparency = 1, Text = "Idle",
		TextColor3 = C.dim, Font = Enum.Font.Gotham, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
	}, sr)

	bind(RunService.Heartbeat, function()
		if unloaded then return end
		local ok, err = pcall(function()
			local bomb = findBomb()
			if not bomb then st.Text = "You don't have the bomb" return end
			local t = getTimer(bomb)
			if not t then st.Text = "Timer not found (set Timer Name)" return end
			st.Text = string.format("Holding bomb: %.1fs", t)
			if V.tbdAutoPass and t <= (V.tbdPassAt or 3) and os.clock() - TBD.lastPass >= 0.6 then
				TBD.lastPass = os.clock()
				local passed = passBomb(bomb)
				st.Text = passed and "Passed!" or "Pass failed (see Pass Method)"
			end
		end)
		if not ok then st.Text = "Error: " .. tostring(err):sub(1, 30) end
	end)
end

-- MURDER MYSTERY 2
do
	local p = addTab("Murder Mystery 2")
	local KNIFE_NAME, GUN_NAME, GUN_DROP_NAME = "Knife", "Gun", "GunDrop"
	local COLORS = {
		Murderer = Color3.fromRGB(255, 60, 60),
		Sheriff = Color3.fromRGB(70, 130, 255),
		Innocent = Color3.fromRGB(90, 220, 130),
	}
	local folder = new("Folder", { Name = "MM2" }, gui)
	local entries = {}
	local gunDrop
	local busy = false

	local function hasTool(pl, name)
		local c = char(pl)
		if c and c:FindFirstChild(name) then return true end
		local bp = pl:FindFirstChild("Backpack")
		return bp ~= nil and bp:FindFirstChild(name) ~= nil
	end
	local function roleOf(pl)
		if hasTool(pl, KNIFE_NAME) then return "Murderer" end
		if hasTool(pl, GUN_NAME) then return "Sheriff" end
		return "Innocent"
	end

	local function makeEntry(pl)
		local hl = new("Highlight", {
			FillTransparency = 0.6, OutlineTransparency = 0, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
		}, folder)
		local bb = new("BillboardGui", {
			Size = UDim2.fromOffset(140, 32), StudsOffset = Vector3.new(0, 3.2, 0), AlwaysOnTop = true,
		}, folder)
		local label = new("TextLabel", {
			Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold,
			TextSize = 14, TextStrokeTransparency = 0.4, Text = "",
		}, bb)
		entries[pl] = { hl = hl, bb = bb, label = label }
		return entries[pl]
	end
	local function removeEntry(pl)
		local e = entries[pl]
		if e then
			e.hl:Destroy()
			e.bb:Destroy()
			entries[pl] = nil
		end
	end
	local function hideEntry(e)
		e.hl.Adornee = nil
		e.bb.Adornee = nil
	end

	-- dropped gun marker
	local gunHl = new("Highlight", {
		FillColor = Color3.fromRGB(255, 220, 60), OutlineColor = Color3.fromRGB(255, 220, 60),
		FillTransparency = 0.4, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
	}, folder)
	local gunBb = new("BillboardGui", {
		Size = UDim2.fromOffset(100, 24), StudsOffset = Vector3.new(0, 2.5, 0), AlwaysOnTop = true,
	}, folder)
	new("TextLabel", {
		Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = Enum.Font.GothamBold, TextSize = 14,
		TextColor3 = Color3.fromRGB(255, 220, 60), TextStrokeTransparency = 0.4, Text = "GUN",
	}, gunBb)

	local function update()
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl ~= LP then
				local c = char(pl)
				local hrp, h = root(pl), hum(pl)
				local e = entries[pl] or makeEntry(pl)
				if c and hrp and h and h.Health > 0 then
					local role = roleOf(pl)
					if V["mm2" .. role] then
						local col = COLORS[role]
						e.hl.Adornee = c
						e.hl.FillColor = col
						e.hl.OutlineColor = col
						e.bb.Adornee = hrp
						e.bb.Enabled = V.mm2Names ~= false
						e.label.Text = pl.DisplayName .. " [" .. role .. "]"
						e.label.TextColor3 = col
					else
						hideEntry(e)
					end
				else
					hideEntry(e)
				end
			end
		end
		local g = gunDrop
		if V.mm2GunESP and g and g.Parent then
			gunHl.Adornee = g
			gunBb.Adornee = g
		else
			gunHl.Adornee = nil
			gunBb.Adornee = nil
		end
	end

	local function teleportToGun()
		local g = gunDrop
		if busy or not (g and g.Parent) then return false end
		local hrp = root(LP)
		if not hrp then return false end
		busy = true
		local origin = hrp.CFrame
		hrp.CFrame = g.CFrame
		if firetouchinterest then
			pcall(function()
				firetouchinterest(hrp, g, 0)
				firetouchinterest(hrp, g, 1)
			end)
		end
		task.wait(0.35)
		if V.mm2Return ~= false then
			local h2 = root(LP)
			if h2 then
				h2.AssemblyLinearVelocity = Vector3.new()
				h2.CFrame = origin
			end
		end
		busy = false
		return true
	end

	for _, d in ipairs(workspace:GetDescendants()) do
		if d.Name == GUN_DROP_NAME and d:IsA("BasePart") then gunDrop = d end
	end
	bind(workspace.DescendantAdded, function(d)
		if d.Name == GUN_DROP_NAME and d:IsA("BasePart") then
			gunDrop = d
			if V.mm2AutoGun then
				task.delay(0.1, function()
					if not unloaded then teleportToGun() end
				end)
			end
		end
	end)
	bind(Players.PlayerRemoving, removeEntry)

	local acc = 0
	bind(RunService.Heartbeat, function(dt)
		acc = acc + dt
		if acc >= 0.2 then
			acc = 0
			pcall(update)
		end
	end)

	-- auto farm (murderer only): hunt and stab the sheriff, then every innocent
	local farmId = 0
	local stabOrigin
	local function myKnife()
		local c = char(LP)
		local t = c and c:FindFirstChild(KNIFE_NAME)
		if t then return t end
		local bp = LP:FindFirstChild("Backpack")
		return bp and bp:FindFirstChild(KNIFE_NAME)
	end
	-- sheriff first, then the nearest innocent
	local function findTarget()
		local mine = root(LP)
		local best, bestR, bestD
		for _, pl in ipairs(Players:GetPlayers()) do
			if pl ~= LP then
				local h, r = hum(pl), root(pl)
				if h and r and h.Health > 0 then
					if hasTool(pl, GUN_NAME) then return pl, r end
					local d = mine and (r.Position - mine.Position).Magnitude or 0
					if not bestD or d < bestD then best, bestR, bestD = pl, r, d end
				end
			end
		end
		return best, bestR
	end
	local function startFarm()
		farmId = farmId + 1
		local id = farmId
		stabOrigin = nil
		task.spawn(function()
			local lastStab = 0
			while V.mm2Farm and not unloaded and farmId == id do
				pcall(function()
					local c = char(LP)
					local mine = root(LP)
					local knife = myKnife()
					-- only runs while you are the murderer (you hold the knife)
					local _, sr = findTarget()
					if knife and c and mine and sr then
						if knife.Parent ~= c then
							local h = hum(LP)
							if h then h:EquipTool(knife) end
						end
						if not stabOrigin then stabOrigin = mine.CFrame end
						mine.CFrame = sr.CFrame * CFrame.new(0, 0, 2.5)
						mine.AssemblyLinearVelocity = Vector3.new()
						farmAimPart = sr
						if knife.Parent == c and os.clock() - lastStab >= (V.mm2StabDelay or 0.4) then
							lastStab = os.clock()
							knife:Activate()
						end
					else
						farmAimPart = nil
						if stabOrigin and mine and V.mm2Return ~= false then
							mine.CFrame = stabOrigin
						end
						stabOrigin = nil
					end
				end)
				task.wait(0.1)
			end
		end)
	end

	section(p, "Role ESP")
	toggle(p, "Murderer ESP", "mm2Murderer", true, nil, "Red highlight on whoever holds the knife")
	toggle(p, "Sheriff ESP", "mm2Sheriff", true, nil, "Blue highlight on whoever holds the gun")
	toggle(p, "Innocent ESP", "mm2Innocent", false, nil, "Green highlight on everyone else")
	toggle(p, "Name Tags", "mm2Names", true, nil, "Show name and role above players")

	section(p, "Gun Drop")
	toggle(p, "Gun Drop ESP", "mm2GunESP", true, nil, "Highlights the gun when the sheriff dies")
	toggle(p, "Auto TP To Gun", "mm2AutoGun", false, nil, "Teleports to the gun the moment it drops")
	toggle(p, "Return After Grab", "mm2Return", true, nil, "Teleports you back to where you were after grabbing it")
	button(p, "TP To Gun", "Teleport", function()
		if not teleportToGun() then notify("No gun dropped") end
	end, "Teleport to the dropped gun now")

	section(p, "Auto Farm (Murderer)")
	toggle(p, "Auto Kill (Murderer)", "mm2Farm", false, function(v)
		if v then
			startFarm()
		else
			farmId = farmId + 1
			farmAimPart = nil
		end
	end, "Only works while you are the murderer: stabs the sheriff first, then every innocent")
	slider(p, "Stab Delay (seconds)", "mm2StabDelay", 0.1, 2, 0.4, 0.1, nil, "Time between knife swings")
end

-- TROLL
do
	local p = addTab("Troll")
	local walkId = 0

	local function startWalkFling()
		walkId = walkId + 1
		local id = walkId
		task.spawn(function()
			local flip = 0.1
			while V.walkFling and not unloaded and walkId == id do
				RunService.Heartbeat:Wait()
				local r = root(LP)
				if r then
					local vel = r.AssemblyLinearVelocity
					local pw = V.walkFlingPower or 10000
					-- huge velocity for one physics step: anyone you touch gets launched
					r.AssemblyLinearVelocity = vel * pw + Vector3.new(0, pw, 0)
					RunService.RenderStepped:Wait()
					r = root(LP)
					if r then r.AssemblyLinearVelocity = vel end
					RunService.Stepped:Wait()
					r = root(LP)
					if r then
						r.AssemblyLinearVelocity = vel + Vector3.new(0, flip, 0)
						flip = -flip
					end
				end
			end
		end)
	end

	section(p, "Fling")
	toggle(p, "Walk Fling", "walkFling", false, function(v)
		if v then startWalkFling() else walkId = walkId + 1 end
	end, "Walk into players to launch them. Keep Noclip off")
	slider(p, "Walk Fling Power", "walkFlingPower", 1000, 100000, 10000, 1000, nil, "Higher = harder hit")
end

-- SCRIPTS
do
	local p = addTab("Scripts")
	section(p, "Scripts")
	button(p, "Infinite Yield", "Load", function()
		local ok, err = pcall(function()
			loadstring(game:HttpGet("https://raw.githubusercontent.com/EdgeIY/infiniteyield/master/source"))()
		end)
		if not ok then notify("Failed to load: " .. tostring(err):sub(1, 40)) end
	end)
	local code = ""
	textbox(p, "Run Lua", "paste code", function(t) code = t end)
	button(p, "Execute", "Run", function()
		local f, err = loadstring(code)
		if not f then notify("Error: " .. tostring(err):sub(1, 40)) return end
		local ok, e = pcall(f)
		if not ok then notify("Error: " .. tostring(e):sub(1, 40)) end
	end)
end

-- SETTINGS
local unload
do
	local p = addTab("Settings")
	section(p, "Keybinds")
	section(p, "Hotkeys (work while the hub is hidden)")
	hotkeyRow(p, "Hide Menu", "menu", "RightShift", false)
	hotkeyRow(p, "Fly", "fly", "F")
	hotkeyRow(p, "Noclip", "noclip", "N")
	hotkeyRow(p, "Infinite Jump", "infJump", "G")
	local r = row(p, 38)
	rowLabel(r, "Feature keybinds", "Click the key box on any toggle, then press a key (Backspace clears)")
	r.Size = UDim2.new(1, 0, 0, 48)
	section(p, "Settings")
	toggle(p, "Streamer Mode", "streamer", false, function(v)
		pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, not v) end)
		profName.Text = v and "Hidden" or LP.DisplayName
		for _, f in ipairs(Refresh) do pcall(f) end
	end, "Hides names, the player list and server IDs")
	button(p, "Unload Hub", "Unload", function() unload() end)
end

for _, f in ipairs(Init) do pcall(f) end
for _, f in ipairs(Refresh) do pcall(f) end

----------------------------------------------------------------------
-- WINDOW CONTROLS & INPUT
----------------------------------------------------------------------
local dragging, dragStart, startPos
topbar.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging = true
		dragStart = i.Position
		startPos = main.Position
	end
end)
bind(UIS.InputChanged, function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		local d = i.Position - dragStart
		main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		closePopup()
	end
end)
bind(UIS.InputEnded, function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
end)

local minimized = false
local function setMinimized(v)
	minimized = v
	closePopup()
	sidebar.Visible = not minimized
	content.Visible = not minimized
	main.Size = minimized and UDim2.fromOffset(UIM.W, UIM.HD) or UDim2.fromOffset(UIM.W, UIM.H)
end
minBtn.MouseButton1Click:Connect(function() setMinimized(not minimized) end)

-- touch devices have no RightShift: add a small draggable button that shows or hides the menu
if UIS.TouchEnabled then
	local fab = new("TextButton", {
		Size = UDim2.fromOffset(44, 44), Position = UDim2.new(0, 12, 0.5, -22), BackgroundColor3 = C.card,
		Text = "B", TextColor3 = C.text, Font = Enum.Font.GothamBlack, TextSize = 18,
		Active = true, Draggable = true, ZIndex = 100,
	}, gui)
	corner(fab, 22)
	new("UIStroke", { Color = C.line, Thickness = 1 }, fab)
	fab.MouseButton1Click:Connect(function()
		main.Visible = not main.Visible
		closePopup()
	end)
end
closeBtn.MouseButton1Click:Connect(function()
	closePopup()
	if V.hk_menu == false or not K.menu then
		setMinimized(true)
		notify("Hide Menu hotkey is off: menu minimized instead")
	else
		main.Visible = false
		notify("Press " .. bindText("menu") .. " to reopen")
	end
end)

bind(UIS.InputBegan, function(i, gp)
	local n = inputName(i)
	if not n then return end
	if listening then
		if n == "Backspace" or n == "Escape" then K[listening.key] = nil else K[listening.key] = n end
		for _, kb in ipairs(KB[listening.key] or {}) do kb.Text = bindText(listening.key) end
		listening = nil
		save()
		return
	end
	if UIS:GetFocusedTextBox() then return end
	if n == "MouseButton2" and V.aimbot and V.aimMode == "M2 (Toggle)" then
		local mp = UIS:GetMouseLocation()
		local ap, as = main.AbsolutePosition, main.AbsoluteSize
		local overHub = main.Visible and mp.X >= ap.X and mp.X <= ap.X + as.X and mp.Y >= ap.Y and mp.Y <= ap.Y + as.Y
		if not overHub then
			aimToggled = not aimToggled
			notify("Aimbot lock: " .. (aimToggled and "ON" or "OFF"))
		end
	end
	if gp and n:sub(1, 5) == "Mouse" then return end
	if n == K.menu and V.hk_menu ~= false then
		main.Visible = not main.Visible
		closePopup()
	end
	if V.ctrlTp and n == "MouseButton1" and UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
		tpTo(CFrame.new(Mouse.Hit.Position + Vector3.new(0, 3, 0)))
	end
	for key, reg in pairs(Reg) do
		if K[key] == n and V["hk_" .. key] ~= false then
			reg.fire()
			if HK[key] then notify(HK[key] .. ": " .. (V[key] and "ON" or "OFF")) end
		end
	end
end)

----------------------------------------------------------------------
-- UNLOAD
----------------------------------------------------------------------
unload = function()
	if unloaded then return end
	unloaded = true
	silentPart = nil
	pcall(function() RunService:UnbindFromRenderStep("BlackoutAim") end)
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	for k, r in pairs(Reg) do
		if V[k] and r.cb then pcall(r.cb, false) end
	end
	pcall(flyClean); pcall(vflyClean); pcall(xrayOff)
	pcall(function() NC.restore(NC.char); NC.restore(NC.veh) end)
	pcall(function() workspace.Gravity = origGravity end)
	pcall(function() StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, true) end)
	for p in pairs(ESP) do espRemove(p) end
	if aimCircle then pcall(function() aimCircle:Remove() end) end
	if silCircle then pcall(function() silCircle:Remove() end) end
	gui:Destroy()
	env.BlackoutUnload = nil
end
env.BlackoutUnload = unload

notify(HUB_NAME .. " loaded. Hotkeys: F fly, N noclip, G inf jump")

-- free trial: after the time is up the hub unloads and the key window comes back
if trialEndAt then
	local endAt = trialEndAt
	notify("Trial active: " .. math.ceil((endAt - os.time()) / 60) .. " minutes")
	task.spawn(function()
		while not unloaded do
			if os.time() >= endAt then
				notify("Trial ended. Get a key to keep using Blackout Hub")
				task.wait(2)
				unload()
				task.wait(0.3)
				local r = gate("Trial ended. Get a key or verify one to continue")
				if r then runHub(type(r) == "number" and r or nil) end
				break
			end
			task.wait(1)
		end
	end)
end
end -- runHub

-- start: key window first, hub only after a valid key or a trial
local r = gate()
if r then runHub(type(r) == "number" and r or nil) end
