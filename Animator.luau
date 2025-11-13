local function LoadAnimationsIntoTable(Animator: Animator, Animations: {Folder | Animation}, Index)
	for _,Object in next,Animations do
		if Object:IsA("Folder") then
			Index[Object.Name] = {}
			LoadAnimationsIntoTable(Animator, Object:GetChildren(), Index[Object.Name])
		elseif Object:IsA("Animation") then
			Index[Object.Name] = Animator:LoadAnimation(Object)
		end
	end
end

local Module = {}
Module.__index = Module

function Module.new()
	local self = setmetatable({}, Module)

	self.Animations = {}

	return self
end

function Module:LoadAnimations(Humanoid: Humanoid, Animations: {Animation | Folder})
	self.Humanoid = Humanoid
	LoadAnimationsIntoTable(Humanoid.Animator, Animations, self.Animations)
end

function Module:ChangeMovementAnimation(AnimName: string, Time: number, Force: boolean)
	local PreviousTime
	local PreviousSpeed

	if self.Playing then
		if self.Playing.Name == AnimName and not Force then return end
		PreviousSpeed = self.Playing.Speed
		PreviousTime = self.Playing.TimePosition
		self.Playing:Stop(Time)
	end

	local Anim = self.Animations.Movement[self.CharacterAnimationType][AnimName] or self.Animations.Movement.Default[AnimName]

	self.Playing = Anim
	self.Playing:Play(Time)

	if (self.Playing.Name == "Walk" or self.Playing.Name == "Run") then
		self.Playing.TimePosition = PreviousTime or 0
		self.Playing:AdjustSpeed(PreviousSpeed)
	end
end

function Module:ChangeMovementAnimationType(Type: string, Time: number)
	if not self.Animations.Movement[Type] or Type == self.CharacterAnimationType then return end
	self.CharacterAnimationType = Type
	if self.Playing then
		self:ChangeMovementAnimation(self.Playing.Name, Time, true)
	end
end

function Module:ConnectMovementEvents()
	if not self.Humanoid or self.MovementConnections then
		return
	end

	self.CharacterAnimationType = "Default"

	self.MovementConnections = {}

	self.MovementConnections.OnRun = self.Humanoid.Running:Connect(function(Speed)
		if Speed > 2 and Speed < 20 then -- walk
			self:ChangeMovementAnimation("Walk", 0.2)
			self.Playing:AdjustSpeed(math.clamp(Speed/18,0,2))
			return
		elseif Speed > 20 then -- run
			self:ChangeMovementAnimation("Run", 0.2)
			self.Playing:AdjustSpeed(math.clamp(Speed/22,0,2))
			return
		else -- idle
			self:ChangeMovementAnimation("Idle", 0.3)
			return
		end
	end)

	self.MovementConnections.OnFall = self.Humanoid.FreeFalling:Connect(function()
		self:ChangeMovementAnimation("Fall", 0.3)
	end)

	self.MovementConnections.OnJump = self.Humanoid.Jumping:Connect(function()
		self:ChangeMovementAnimation("Jump", 0.3)
	end)

	self:ChangeMovementAnimation("Idle", 0.3)
end

function Module:DisconnectMovementEvents()
	if not self.MovementConnections then
		return
	end

	for _,Connection in next,self.MovementConnections do
		Connection:Disconnect()
	end

	self.MovementConnections = nil
end

function Module:Destroy()
	self:DisconnectMovementEvents()
	self.Animations = nil
	self.Humanoid = nil
end

return Module
