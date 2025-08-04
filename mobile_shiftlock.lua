local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Settings = UserSettings()
local GameSettings = Settings.GameSettings
local ShiftLockController = {}

while not Players.LocalPlayer do
	wait()
end

local LocalPlayer = Players.LocalPlayer
local Mouse = LocalPlayer:GetMouse()
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")
local ScreenGui, ShiftLockIcon, InputCn

local IsShiftLockMode = true
local IsShiftLocked = true
local IsActionBound = false
local IsInFirstPerson = false

-- CHARACTER REFERENCES FOR AUTOROTATE CONTROL
local character = nil
local humanoid = nil

-- RAGDOLL INTEGRATION VARIABLES
local isRagdolled = false
local ragdollConnection = nil
local originalAutoRotateState = true

ShiftLockController.OnShiftLockToggled = Instance.new("BindableEvent")

local function isShiftLockMode()
	return LocalPlayer.DevEnableMouseLock and GameSettings.ControlMode == Enum.ControlMode.MouseLockSwitch and LocalPlayer.DevComputerMovementMode ~= Enum.DevComputerMovementMode.ClickToMove and GameSettings.ComputerMovementMode ~= Enum.ComputerMovementMode.ClickToMove and LocalPlayer.DevComputerMovementMode ~= Enum.DevComputerMovementMode.Scriptable
end

if not UserInputService.TouchEnabled then
	IsShiftLockMode = isShiftLockMode()
end

-- PROPER MOBILE SHIFTLOCK USING AUTOROTATE (Solution for Issue #2)
local function updateShiftLockState()
	if not character or not humanoid then
		return
	end
	
	-- Don't change AutoRotate if player is ragdolled
	if isRagdolled then
		print("DEBUG: Skipping AutoRotate update - player is ragdolled")
		return
	end
	
	if IsShiftLocked then
		-- Enable AutoRotate for mobile shiftlock (same as PC)
		humanoid.AutoRotate = true
		print("DEBUG: Mobile shiftlock enabled - AutoRotate = true")
	else
		-- Keep AutoRotate enabled even when shiftlock is off (normal behavior)
		humanoid.AutoRotate = true
		print("DEBUG: Mobile shiftlock disabled - AutoRotate remains true")
	end
end

-- RAGDOLL STATE MONITORING
local function monitorRagdollState()
	if not character or not humanoid then
		return
	end
	
	-- Wait for RagdollCollision folder
	local ragdollFolder = character:WaitForChild("RagdollCollision", 10)
	if not ragdollFolder then
		warn("RagdollCollision folder not found for shiftlock integration")
		return
	end
	
	-- Monitor ragdoll state changes
	local function checkRagdollState()
		local hasRagdollParts = ragdollFolder:FindFirstChild("Part") ~= nil
		
		if hasRagdollParts and not isRagdolled then
			-- Player just got ragdolled
			isRagdolled = true
			originalAutoRotateState = humanoid.AutoRotate
			humanoid.AutoRotate = false -- Disable auto-rotation during ragdoll
			print("DEBUG: Mobile shiftlock - Player ragdolled, AutoRotate disabled")
			
		elseif not hasRagdollParts and isRagdolled then
			-- Player just got unragdolled
			isRagdolled = false
			
			-- Restore AutoRotate based on shiftlock state
			if IsShiftLocked and IsShiftLockMode then
				humanoid.AutoRotate = true -- Re-enable for shiftlock
			else
				humanoid.AutoRotate = originalAutoRotateState -- Restore original state
			end
			
			print("DEBUG: Mobile shiftlock - Player unragdolled, AutoRotate restored to", humanoid.AutoRotate)
		end
	end
	
	-- Initial check
	checkRagdollState()
	
	-- Monitor changes
	ragdollFolder.ChildAdded:Connect(checkRagdollState)
	ragdollFolder.ChildRemoved:Connect(checkRagdollState)
end

local function onShiftLockToggled()
	IsShiftLocked = not IsShiftLocked
	updateShiftLockState()
	ShiftLockController.OnShiftLockToggled:Fire()
end

local function setupCharacter(newCharacter)
	character = newCharacter
	humanoid = character:WaitForChild("Humanoid")
	
	-- Reset ragdoll state for new character
	isRagdolled = false
	originalAutoRotateState = true
	
	-- Apply current shiftlock state to new character
	updateShiftLockState()
	
	-- Set up ragdoll monitoring
	spawn(function()
		monitorRagdollState()
	end)
	
	print("DEBUG: Mobile shiftlock setup for character:", character.Name)
end

local initialize = function()
	print("enabled")
end

function ShiftLockController:IsShiftLocked()
	return IsShiftLockMode and IsShiftLocked
end

function ShiftLockController:SetIsInFirstPerson(isInFirstPerson)
	IsInFirstPerson = isInFirstPerson
end

-- PUBLIC FUNCTION FOR RAGDOLL INTEGRATION
function ShiftLockController:SetRagdollState(ragdolled)
	isRagdolled = ragdolled
	if not character or not humanoid then
		return
	end
	
	if ragdolled then
		-- Store current state and disable AutoRotate
		originalAutoRotateState = humanoid.AutoRotate
		humanoid.AutoRotate = false
		print("DEBUG: ShiftLock - Ragdoll state set to true, AutoRotate disabled")
	else
		-- Restore AutoRotate based on shiftlock state
		if IsShiftLocked and IsShiftLockMode then
			humanoid.AutoRotate = true
		else
			humanoid.AutoRotate = originalAutoRotateState
		end
		print("DEBUG: ShiftLock - Ragdoll state set to false, AutoRotate restored to", humanoid.AutoRotate)
	end
end

local function mouseLockSwitchFunc(actionName, inputState, inputObject)
	if IsShiftLockMode then
		onShiftLockToggled()
	end
end

local function disableShiftLock()
	IsShiftLockMode = false
	Mouse.Icon = ""
	if InputCn then
		InputCn:disconnect()
		InputCn = nil
	end
	IsActionBound = false
	ShiftLockController.OnShiftLockToggled:Fire()
end

local onShiftInputBegan = function(inputObject, isProcessed)
	if isProcessed then
		return
	end
	if inputObject.UserInputType ~= Enum.UserInputType.Keyboard or inputObject.KeyCode == Enum.KeyCode.LeftShift or inputObject.KeyCode == Enum.KeyCode.RightShift then
	end
end

local function enableShiftLock()
	IsShiftLockMode = isShiftLockMode()
	if IsShiftLockMode then
		if IsShiftLocked then
			ShiftLockController.OnShiftLockToggled:Fire()
			updateShiftLockState()
		end
		if not IsActionBound then
			InputCn = UserInputService.InputBegan:connect(onShiftInputBegan)
			IsActionBound = true
		end
	end
end

GameSettings.Changed:connect(function(property)
	if property == "ControlMode" then
		if GameSettings.ControlMode == Enum.ControlMode.MouseLockSwitch then
			enableShiftLock()
		else
			disableShiftLock()
		end
	elseif property == "ComputerMovementMode" then
		if GameSettings.ComputerMovementMode == Enum.ComputerMovementMode.ClickToMove then
			disableShiftLock()
		else
			enableShiftLock()
		end
	end
end)

LocalPlayer.Changed:connect(function(property)
	if property == "DevEnableMouseLock" then
		if LocalPlayer.DevEnableMouseLock then
			enableShiftLock()
		else
			disableShiftLock()
		end
	elseif property == "DevComputerMovementMode" then
		if LocalPlayer.DevComputerMovementMode == Enum.DevComputerMovementMode.ClickToMove or LocalPlayer.DevComputerMovementMode == Enum.DevComputerMovementMode.Scriptable then
			disableShiftLock()
		else
			enableShiftLock()
		end
	end
end)

LocalPlayer.CharacterAdded:connect(function(newCharacter)
	setupCharacter(newCharacter)
	if not UserInputService.TouchEnabled then
		initialize()
	end
end)

-- Setup current character if it exists
if LocalPlayer.Character then
	setupCharacter(LocalPlayer.Character)
end

if not UserInputService.TouchEnabled then
	initialize()
	if isShiftLockMode() then
		InputCn = UserInputService.InputBegan:connect(onShiftInputBegan)
		IsActionBound = true
	end
end

enableShiftLock()
return ShiftLockController