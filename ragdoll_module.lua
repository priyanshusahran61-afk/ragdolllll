local ragdoll = {}
local PhysicsService = game:GetService("PhysicsService")

-- Store original values for restoration
local originalValues = {}

-- Register collision group for ragdoll parts (your original)
if not PhysicsService:IsCollisionGroupRegistered("RagdollParts") then
	PhysicsService:RegisterCollisionGroup("RagdollParts")
	PhysicsService:CollisionGroupSetCollidable("RagdollParts", "RagdollParts", false)
	PhysicsService:CollisionGroupSetCollidable("Default", "RagdollParts", true)
end

-- Add friend's collision group
if not PhysicsService:IsCollisionGroupRegistered("RagdollCollision") then
	PhysicsService:RegisterCollisionGroup("RagdollCollision")
end

-- Friend's collision part creation function
local function CreateCollisionPart(Character, Part, Offset)
	local CollideFolder = Character:FindFirstChild("RagdollCollision")
	-- Don't create new folder, use existing one created by server script
	if not CollideFolder then
		warn("RagdollCollision folder not found for", Character.Name)
		return
	end

	local Collider = Instance.new("Part")
	Collider.Name = "Part" -- IMPORTANT: Must be named "Part" for client detection
	Collider.Size = Part.Size / tonumber(Offset) or 1
	Collider.Transparency = 1
	Collider.CanQuery = false
	Collider.CanTouch = false
	Collider.Massless = true
	Collider.CFrame = Part.CFrame
	Collider.Parent = CollideFolder

	Part.CollisionGroup = "RagdollCollision"
	PhysicsService:CollisionGroupSetCollidable("Default", "RagdollCollision", true)

	local Weld = Instance.new("WeldConstraint", Collider)
	Weld.Part0 = Collider
	Weld.Part1 = Part

	print("DEBUG: Created collision part for", Part.Name, "in", Character.Name, "- Total parts:", #CollideFolder:GetChildren())
end

-- Function to disable movement and camera effects (UPDATED FOR MOBILE SHIFTLOCK)
local function DisableMovement(plr, humanoid)
	local playerId = plr.Name

	-- Store original values
	originalValues[playerId] = {
		JumpPower = humanoid.JumpPower,
		JumpHeight = humanoid.JumpHeight,
		PlatformStand = humanoid.PlatformStand,
		Sit = humanoid.Sit,
		AutoRotate = humanoid.AutoRotate, -- Store AutoRotate for shiftlock fix,
		-- Camera states
		CameraSubject = nil,
		CameraType = nil,
		-- ShiftLock states
		DevEnableMouseLock = nil
	}

	-- Get player's camera if it's a real player
	local player = game.Players:GetPlayerFromCharacter(plr)
	if player and player.Character == plr then
		local camera = workspace.CurrentCamera
		if camera then
			originalValues[playerId].CameraSubject = camera.CameraSubject
			originalValues[playerId].CameraType = camera.CameraType

			-- Keep camera focused on head to prevent wild camera movement
			local head = plr:FindFirstChild("Head")
			if head then
				camera.CameraSubject = head
			end
		end

		-- Store original DevEnableMouseLock but don't change it (keep shiftlock enabled)
		
		-- MOBILE SHIFTLOCK INTEGRATION: Notify shiftlock system about ragdoll state
		local shiftLockController = require(player.PlayerScripts:WaitForChild("ShiftLockController", 5))
		if shiftLockController and shiftLockController.SetRagdollState then
			shiftLockController:SetRagdollState(true)
			print("DEBUG: Notified mobile shiftlock controller - ragdoll enabled")
		end
	end

	-- Disable movement without touching walkspeed (FIXED Issue #1)
	humanoid.PlatformStand = true
	humanoid.Sit = true -- This is crucial for preventing movement
	-- DON'T SET AutoRotate HERE - let shiftlock controller handle it

	-- Disable movement states
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Running, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Flying, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Freefall, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Landed, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.RunningNoPhysics, false)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, false)

	print("DEBUG: Movement disabled for", plr.Name)
end

-- Function to restore movement and camera (UPDATED FOR MOBILE SHIFTLOCK)
local function RestoreMovement(plr, humanoid)
	local playerId = plr.Name
	local stored = originalValues[playerId]

	if not stored then
		warn("No stored values found for", plr.Name)
		-- Set default values if no stored values exist (NO WALKSPEED)
		humanoid.JumpPower = 50
		humanoid.JumpHeight = 7.2
		humanoid.PlatformStand = false
		humanoid.Sit = false
		-- DON'T SET AutoRotate HERE - let shiftlock controller handle it
	else
		-- Restore original values (NO WALKSPEED)
		humanoid.JumpPower = stored.JumpPower
		humanoid.JumpHeight = stored.JumpHeight
		humanoid.PlatformStand = stored.PlatformStand
		humanoid.Sit = stored.Sit
		-- DON'T RESTORE AutoRotate HERE - let shiftlock controller handle it

		-- Restore camera and shiftlock if it's a real player
		local player = game.Players:GetPlayerFromCharacter(plr)
		if player and player.Character == plr then
			local camera = workspace.CurrentCamera
			if camera and stored.CameraSubject then
				camera.CameraSubject = stored.CameraSubject
				if stored.CameraType then
					camera.CameraType = stored.CameraType
				end
			end

			-- MOBILE SHIFTLOCK INTEGRATION: Notify shiftlock system about unragdoll
			local shiftLockController = require(player.PlayerScripts:WaitForChild("ShiftLockController", 5))
			if shiftLockController and shiftLockController.SetRagdollState then
				shiftLockController:SetRagdollState(false)
				print("DEBUG: Notified mobile shiftlock controller - ragdoll disabled")
			end
		end

		-- Clear stored values
		originalValues[playerId] = nil
	end

	-- Re-enable movement states
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Running, true)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, true)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Flying, true)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Freefall, true)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Landed, true)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.RunningNoPhysics, true)
	humanoid:SetStateEnabled(Enum.HumanoidStateType.Seated, true)

	print("DEBUG: Movement restored for", plr.Name)
end

function ragdoll.Ragdoll(plr)
	local humanoid = plr:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	-- Check if this is a real player or dummy/NPC
	local player = game.Players:GetPlayerFromCharacter(plr)
	local isRealPlayer = player ~= nil

	-- Friend's collision part offset values
	local CollisionPartOffset = {["R6"] = 1.6, ["R15"] = 2, ["Rthro"] = 2.25}
	local IgnoreParts = {"HumanoidRootPart", "LowerTorso", "UpperTorso", "Torso"}

	local function RagdollFun()
		if humanoid:FindFirstChild("RagdolledBool").Value == false then
			humanoid:FindFirstChild("RagdolledBool").Value = true

			-- PREVENT RANDOM DEATH (Solution for Issue #3)
			humanoid.BreakJointsOnDeath = false
			humanoid.RequiresNeck = false -- Prevent death from neck breaking

			-- Set health to prevent death during ragdoll
			if humanoid.Health <= 0 then
				humanoid.Health = 1
			end

			-- Set NetworkOwnership to nil for NPCs
			if not isRealPlayer then
				local humanoidRootPart = plr:FindFirstChild("HumanoidRootPart")
				if humanoidRootPart then
					humanoidRootPart:SetNetworkOwner(nil)
				end
			end

			-- Only disable movement for real players, not dummies
			if isRealPlayer then
				DisableMovement(plr, humanoid)
				print("DEBUG: Movement disabled for player", plr.Name)
			else
				print("DEBUG: Keeping normal logic for dummy", plr.Name)
				-- For dummies, still disable AutoRotate manually since they don't have shiftlock
				humanoid.AutoRotate = false
			end

			-- Your original physics state change
			humanoid:ChangeState(Enum.HumanoidStateType.Physics)

			print("DEBUG: Starting ragdoll for", plr.Name)

			for _, joint in plr:GetDescendants() do
				if joint:IsA("Motor6D") then
					-- Your original BallSocket creation
					local socket = Instance.new("BallSocketConstraint")
					socket.Name = "BallSocket"

					local a1 = Instance.new("Attachment")
					local a2 = Instance.new("Attachment")
					a1.Parent = joint.Part0
					a2.Parent = joint.Part1
					socket.Parent = joint.Parent
					socket.Attachment0 = a1
					socket.Attachment1 = a2
					a1.CFrame = joint.C0
					a2.CFrame = joint.C1
					socket.LimitsEnabled = true
					socket.TwistLimitsEnabled = true
					joint.Enabled = false

					-- PREVENT DEATH FROM COLLISION (Solution for Issue #3)
					-- Enable collision for body parts to prevent clipping through ground
					if joint.Part1 then
						joint.Part1.CanCollide = true
						joint.Part1.CanTouch = true
					end
					if joint.Part0 then
						joint.Part0.CanCollide = true
						joint.Part0.CanTouch = true
					end

					-- Add friend's collision part creation
					if joint.Part1 and not table.find(IgnoreParts, joint.Part1.Name) then
						local offset = CollisionPartOffset[humanoid.RigType.Name] or 1.6
						CreateCollisionPart(plr, joint.Part1, offset)
						print("DEBUG: Created collision part for joint", joint.Name, "part", joint.Part1.Name)
					end
				end
			end

			print("DEBUG: Ragdoll complete for", plr.Name)
		end
	end

	if humanoid:FindFirstChild("RagdolledBool") then 
		RagdollFun()
	else
		local ragdolled = Instance.new("BoolValue", humanoid)
		ragdolled.Value = false
		ragdolled.Name = "RagdolledBool"

		RagdollFun()
	end
end

function ragdoll.UnRagdoll(plr)
	local humanoid = plr:FindFirstChildOfClass("Humanoid")
	if not humanoid then return end

	-- Check if this is a real player or dummy/NPC
	local player = game.Players:GetPlayerFromCharacter(plr)
	local isRealPlayer = player ~= nil

	local function UnRagdollFun()
		if humanoid:FindFirstChild("RagdolledBool").Value == true then
			humanoid:FindFirstChild("RagdolledBool").Value = false

			print("DEBUG: Starting unragdoll for", plr.Name)

			-- Clear friend's collision folder (this triggers client getting up for players)
			local CollideFolder = plr:FindFirstChild("RagdollCollision")
			if CollideFolder then
				print("DEBUG: Clearing", #CollideFolder:GetChildren(), "collision parts")
				CollideFolder:ClearAllChildren()
			end

			-- Your original constraint cleanup
			for _, joint in plr:GetDescendants() do
				if joint:IsA("Motor6D") then
					local socket = joint.Parent:FindFirstChild("BallSocket")
					if socket and socket:IsA("BallSocketConstraint") then
						if socket.Attachment0 then socket.Attachment0:Destroy() end
						if socket.Attachment1 then socket.Attachment1:Destroy() end
						socket:Destroy()
					end

					joint.Enabled = true

					-- RESTORE COLLISION SETTINGS (Solution for Issue #3)
					if joint.Part1 then
						joint.Part1.CanCollide = false -- Reset to default
						joint.Part1.CanTouch = true
					end
					if joint.Part0 then
						joint.Part0.CanCollide = false -- Reset to default  
						joint.Part0.CanTouch = true
					end
				end
			end

			-- Only restore movement for real players, not dummies
			if isRealPlayer then
				RestoreMovement(plr, humanoid)
				print("DEBUG: Movement restored for player", plr.Name)
			else
				print("DEBUG: Keeping normal logic for dummy", plr.Name)
				-- For dummies, restore AutoRotate manually
				humanoid.AutoRotate = true
			end

			-- Add friend's SetStateEnabled for getting up
			humanoid:SetStateEnabled(Enum.HumanoidStateType.GettingUp, true)

			-- RESTORE HEALTH AND PROPERTIES (Solution for Issue #3)
			humanoid.RequiresNeck = true
			if humanoid.Health <= 1 then
				humanoid.Health = humanoid.MaxHealth
			end

			-- For NPCs (non-players), directly handle the getting up since they don't have client scripts
			if not isRealPlayer then
				-- This is an NPC, handle getting up directly
				humanoid.EvaluateStateMachine = true
				humanoid.Sit = false
				humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
				print("DEBUG: NPC getting up from ragdoll")
			else
				print("DEBUG: Player unragdoll complete, client should handle getting up")
			end
		end
	end

	if humanoid:FindFirstChild("RagdolledBool") then 
		UnRagdollFun()
	else
		local ragdolled = Instance.new("BoolValue", humanoid)
		ragdolled.Value = false
		ragdolled.Name = "RagdolledBool"
	end
end

-- Clean up function for when characters are removed
function ragdoll.CleanUp(plr)
	local playerId = plr.Name
	if originalValues[playerId] then
		originalValues[playerId] = nil
		print("DEBUG: Cleaned up stored values for", playerId)
	end
end

return ragdoll