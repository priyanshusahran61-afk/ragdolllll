-- This should be a LocalScript placed directly in the character
local char = script.Parent
local hum = char:WaitForChild("Humanoid")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

print("DEBUG: Client script loaded for", char.Name)

-- Get the local player
local player = Players.LocalPlayer

-- Wait for RagdollCollision folder to be created by server, don't create our own
local fx = char:WaitForChild("RagdollCollision", 30)
if not fx then
	error("RagdollCollision folder not found after 30 seconds")
end

print("DEBUG: Found RagdollCollision folder with", #fx:GetChildren(), "children")

local ragdolled = false
local movementDisabled = false
local movementConnection = nil

-- MOBILE SHIFTLOCK INTEGRATION
local shiftLockController = nil

-- Try to get shiftlock controller (it might not exist for all setups)
local success, controller = pcall(function()
	return require(player.PlayerScripts:WaitForChild("ShiftLockController", 5))
end)

if success and controller then
	shiftLockController = controller
	print("DEBUG: Found mobile shiftlock controller")
else
	print("DEBUG: No mobile shiftlock controller found - using fallback AutoRotate control")
end

-- Function to disable movement input completely (UPDATED FOR MOBILE SHIFTLOCK)
local function DisableMovementInput()
	if movementConnection then return end -- Already disabled
	
	-- Store original values (NO WALKSPEED)
	local originalJumpPower = hum.JumpPower
	local originalJumpHeight = hum.JumpHeight
	
	-- Set movement to 0 (NO WALKSPEED)
	hum.PlatformStand = true
	
	-- Handle AutoRotate through shiftlock controller if available
	if shiftLockController and shiftLockController.SetRagdollState then
		-- Let shiftlock controller handle AutoRotate
		shiftLockController:SetRagdollState(true)
		print("DEBUG: Notified shiftlock controller - ragdoll enabled")
	else
		-- Fallback: disable AutoRotate manually
		hum.AutoRotate = false
		print("DEBUG: Manually disabled AutoRotate (no shiftlock controller)")
	end
	
	-- Continuously enforce no movement while ragdolled
	movementConnection = RunService.Heartbeat:Connect(function()
		if ragdolled then
			-- NO WALKSPEED CHANGES (FIXED Issue #1)
			hum.PlatformStand = true
			
			-- Only manually control AutoRotate if no shiftlock controller
			if not shiftLockController then
				hum.AutoRotate = false -- Keep disabled for manual control
			end
			
			-- Force the humanoid to stay in Physics state if it tries to change
			if hum:GetState() ~= Enum.HumanoidStateType.Physics and hum:GetState() ~= Enum.HumanoidStateType.Seated then
				hum:ChangeState(Enum.HumanoidStateType.Physics)
			end
		end
	end)
	
	movementDisabled = true
	print("DEBUG: Client movement input disabled")
end

-- Function to restore movement input (UPDATED FOR MOBILE SHIFTLOCK)
local function RestoreMovementInput()
	if movementConnection then
		movementConnection:Disconnect()
		movementConnection = nil
	end
	
	-- Restore movement values (use defaults if needed) (NO WALKSPEED)
	hum.JumpPower = 50
	hum.JumpHeight = 7.2
	hum.PlatformStand = false
	
	-- Handle AutoRotate through shiftlock controller if available
	if shiftLockController and shiftLockController.SetRagdollState then
		-- Let shiftlock controller handle AutoRotate restoration
		shiftLockController:SetRagdollState(false)
		print("DEBUG: Notified shiftlock controller - ragdoll disabled")
	else
		-- Fallback: restore AutoRotate manually
		hum.AutoRotate = true
		print("DEBUG: Manually restored AutoRotate (no shiftlock controller)")
	end
	
	movementDisabled = false
	print("DEBUG: Client movement input restored")
end

fx.ChildAdded:Connect(function(c)
	print("DEBUG: Child added to RagdollCollision:", c.Name, "Type:", c.ClassName)
	if c.Name == "Part" and not ragdolled then
		ragdolled = true
		hum.EvaluateStateMachine = false
		hum.Sit = true
		
		-- Disable movement input on client side
		DisableMovementInput()
		
		print("DEBUG: Player entered ragdoll state")
	end
end)

fx.ChildRemoved:Connect(function(c)
	print("DEBUG: Child removed from RagdollCollision:", c.Name)
	print("DEBUG: Remaining parts in folder:", #fx:GetChildren())
	
	if c.Name == "Part" and fx:FindFirstChild("Part") == nil then
		ragdolled = false
		
		-- Restore movement input first
		RestoreMovementInput()
		
		-- Then handle getting up
		hum.EvaluateStateMachine = true
		hum.Sit = false
		hum:ChangeState(Enum.HumanoidStateType.GettingUp)
		
		print("DEBUG: Player getting up from ragdoll")
	end
end)

-- Clean up when character is being removed
char.AncestryChanged:Connect(function()
	if not char.Parent then
		if movementConnection then
			movementConnection:Disconnect()
			movementConnection = nil
		end
		
		-- Notify shiftlock controller of cleanup if available
		if shiftLockController and shiftLockController.SetRagdollState then
			shiftLockController:SetRagdollState(false)
		end
	end
end)

print("DEBUG: Client script connections established for", char.Name)