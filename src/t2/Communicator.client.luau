local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local modules = ReplicatedStorage:WaitForChild("Communications")
local Comms = require(modules)
local Dilya = require(modules:WaitForChild("Dilya"))
local Ink = require(modules:WaitForChild("Ink"))
local DialogueView = require(modules:WaitForChild("DialogueView"))
local PhoneView = require(modules:WaitForChild("PhoneView"))
local HeldPhone = require(modules:WaitForChild("HeldPhone"))
local Alerts = require(modules:WaitForChild("Alerts"))

local gui = Instance.new("ScreenGui")
gui.Name = "Communicator"
gui.ResetOnSpawn = false
gui.DisplayOrder = 20
gui.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
local root = Ink.frame(gui, "Area", nil)
root.Size = UDim2.fromScale(1, 1)

-- The scrim covers the viewport; all actionable controls stay inside the safe area.
local backdropGui = Instance.new("ScreenGui")
backdropGui.Name = "CommunicatorBackdrop"
backdropGui.DisplayOrder = gui.DisplayOrder - 1
backdropGui.ResetOnSpawn = false
backdropGui.ScreenInsets = Enum.ScreenInsets.None
backdropGui.Parent = gui.Parent
local shade = Ink.button(backdropGui, "Backdrop", "", 14, Ink.dark, Ink.paper, function()
	local state = Comms.getState()
	if state.screen == "activity" then
		if not state.activity.locked then
			Comms.dismissActivity()
		end
	else
		Comms.stow()
	end
end)
shade.Size = UDim2.fromScale(1, 1)
shade.BackgroundTransparency = 0.62
shade.Modal = true
shade.Selectable = false
shade.AutoButtonColor = false
shade.Visible = false
local phone = PhoneView.mount(root, Dilya.firstCall)
local dialogue = DialogueView.mount(root)
local holdPhone = HeldPhone.mount()

local launcher = Ink.button(root, "TakePhone", "", 16, Ink.dark, Ink.paper, Comms.togglePhone)
launcher.ZIndex = 4
Ink.round(launcher, 8)
Ink.stroke(launcher, Ink.paper, 2)
Ink.phoneIcon(launcher, 12, 11)
local launcherText = Ink.label(launcher, "Label", "Телефон", Ink.bold, 18, Ink.paper)
Ink.place(launcherText, 39, 0, 78, 50)
local key = Ink.label(launcher, "Key", "P", Ink.bold, 15, Ink.dark)
key.BackgroundTransparency = 0
key.BackgroundColor3 = Ink.blush
key.TextXAlignment = Enum.TextXAlignment.Center
Ink.round(key, 4)
Ink.place(key, 118, 12, 25, 25)
local badge = Ink.label(launcher, "Unread", "", Ink.bold, 14, Ink.paper)
badge.AnchorPoint = Vector2.new(1, 0)
badge.Position = UDim2.new(1, 5, 0, -6)
badge.Size = UDim2.fromOffset(23, 23)
badge.BackgroundTransparency = 0
badge.BackgroundColor3 = Ink.rose
badge.TextXAlignment = Enum.TextXAlignment.Center
Ink.round(badge, 12)
Ink.stroke(badge, Ink.paper, 1.5)

local toastEntry
local heard = {}
local toastRevision = 0
local toast = Ink.frame(root, "Notification", Ink.dark)
toast.AnchorPoint = Vector2.new(1, 0)
toast.ZIndex = 4
Ink.diagonal(toast, 0.91)
Ink.stroke(toast, Ink.paper, 2)
Ink.round(toast, 8)
local icon = Ink.label(toast, "MessageIcon", "!", Ink.display, 30, Ink.dark)
icon.BackgroundTransparency = 0
icon.BackgroundColor3 = Ink.blush
icon.TextXAlignment = Enum.TextXAlignment.Center
Ink.place(icon, 8, 10, 57, 57)
Ink.round(icon, 5)
local thumb = Ink.portrait(toast, "Avatar")
Ink.place(thumb, 8, 10, 57, 57)
Ink.round(thumb, 4)
Ink.stroke(thumb, Ink.paper, 1)
local toastKind = Ink.label(toast, "Kind", "", Ink.bold, 12, Ink.blush)
local toastTitle = Ink.label(toast, "Title", "", Ink.display, 17, Ink.paper)
local toastText = Ink.label(toast, "Preview", "", Ink.body, 15, Ink.paper)
for i, item in { toastKind, toastTitle, toastText } do
	item.TextWrapped = i == 3
	item.TextTruncate = Enum.TextTruncate.AtEnd
	item.Position = UDim2.fromOffset(76, ({ 5, 22, 47 })[i])
	item.Size = UDim2.new(1, -119, 0, ({ 17, 24, 38 })[i])
end
toastText.TextYAlignment = Enum.TextYAlignment.Top
local openToast = Ink.button(toast, "Open", "", 16, nil, Ink.paper, function()
	if toastEntry then
		Comms.openMessage(toastEntry.id)
	end
end)
openToast.Size = UDim2.new(1, -44, 1, 0)
local dismissToast = Ink.button(toast, "Dismiss", "×", 24, nil, Ink.paper, function()
	Comms.dismissToast(toastEntry)
end)
dismissToast.AnchorPoint = Vector2.new(1, 0)
dismissToast.Position = UDim2.fromScale(1, 0)
dismissToast.Size = UDim2.new(0, 44, 1, 0)

local function layout()
	local size = root.AbsoluteSize
	if size.X <= 0 or size.Y <= 0 then
		return
	end
	dialogue.layout(size)
	phone.layout(size)
	local preferred = UserInputService.PreferredInput
	local touch = preferred == Enum.PreferredInput.Touch
	key.Visible = not touch
	key.Text = if preferred == Enum.PreferredInput.Gamepad then "Y" else "P"
	launcher.Size = UDim2.fromOffset(if touch then 122 else 153, 50)
	launcher.AnchorPoint = Vector2.new(1, if touch then 0 else 1)
	launcher.Position = if touch then UDim2.new(1, -14, 0, 9) else UDim2.new(1, -17, 1, -17)
	toast.Size = UDim2.fromOffset(math.min(330, size.X - 28), 91)
	toast.Position = UDim2.new(1, -14, 0, if touch then 70 else 10)
end

local function renderToast(entry)
	toast.Visible = entry ~= nil
	if toastEntry == entry then
		return
	end
	Alerts.stopRing()
	toastEntry = entry
	toastRevision += 1
	if not entry then
		return
	end
	local timer = toastRevision
	if entry.dialogue then
		Alerts.ring()
	elseif not heard[entry.id] then
		Alerts.message()
	end
	heard[entry.id] = true
	toastKind.Text = if entry.dialogue then "Входящий вызов" else "Новое сообщение"
	toastTitle.Text = entry.title
	toastText.Text = entry.preview
	thumb.Visible = entry.dialogue ~= nil and entry.dialogue.portraits ~= nil
	if thumb.Visible then
		entry.dialogue.portraits.show(thumb, entry.dialogue.nodes[entry.dialogue.first].portrait, true)
	end
	task.delay(if entry.dialogue then 14 else 6, function()
		if toastRevision == timer then
			Comms.dismissToast(entry)
		end
	end)
end

local lastScreen, lastNode
local previousTouchControls
local function render()
	local state = Comms.getState()
	local modal = state.screen ~= "world"
	shade.Visible = modal
	launcher.Visible = not modal
	badge.Visible = state.unread > 0
	badge.Text = if state.unread > 99 then "99+" else tostring(state.unread)
	if modal and previousTouchControls == nil then
		previousTouchControls = GuiService.TouchControlsEnabled
		GuiService.TouchControlsEnabled = false
	elseif not modal and previousTouchControls ~= nil then
		GuiService.TouchControlsEnabled = previousTouchControls
		previousTouchControls = nil
	end
	phone.render(state)
	dialogue.render(state)
	holdPhone(modal and not (state.screen == "dialogue" and state.dialogue.inPerson))
	renderToast(state.toast)
	if
		(lastScreen ~= state.screen or lastNode ~= state.node)
		and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
	then
		if state.screen == "phone" then
			GuiService.SelectedObject = phone.call
		elseif state.screen == "message" then
			GuiService.SelectedObject = phone.back
		elseif state.screen == "dialogue" then
			GuiService.SelectedObject = dialogue.firstButton()
		elseif state.screen ~= "activity" then
			GuiService.SelectedObject = nil
		end
	end
	lastScreen, lastNode = state.screen, state.node
end

local pass = Enum.ContextActionResult.Pass
local sink = Enum.ContextActionResult.Sink
local function input(_, phase, inputObject)
	if UserInputService:GetFocusedTextBox() or GuiService.MenuIsOpen then
		return pass
	end
	local state = Comms.getState()
	local screen = state.screen
	if screen == "activity" and state.activity and state.activity.locked then
		return sink
	end
	local code = inputObject.KeyCode
	local toggle = code == Enum.KeyCode.P or code == Enum.KeyCode.ButtonY
	if not toggle and screen == "world" then
		return pass
	end
	if phase == Enum.UserInputState.Begin then
		local back = code == Enum.KeyCode.Backspace or code == Enum.KeyCode.ButtonB
		if screen == "activity" and state.activity.onDismiss and (toggle or back) then
			Comms.dismissActivity()
		elseif toggle then
			Comms.togglePhone()
		elseif back then
			if screen == "phone" or (screen == "dialogue" and Comms.getState().dialogue.inPerson) then
				Comms.stow()
			else
				Comms.showPhone()
			end
		elseif screen == "dialogue" then
			if code == Enum.KeyCode.One or code == Enum.KeyCode.Two or code == Enum.KeyCode.Three then
				Comms.advance(code.Value - Enum.KeyCode.One.Value + 1)
			elseif code == Enum.KeyCode.Space then
				dialogue.proceed()
			end
		end
	end
	return sink
end
ContextActionService:BindActionAtPriority(
	"T2Communicator",
	input,
	false,
	Enum.ContextActionPriority.High.Value,
	Enum.KeyCode.P,
	Enum.KeyCode.ButtonY,
	Enum.KeyCode.ButtonB,
	Enum.KeyCode.Backspace,
	Enum.KeyCode.One,
	Enum.KeyCode.Two,
	Enum.KeyCode.Three,
	Enum.KeyCode.Space
)
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(layout)
Comms.Changed:Connect(render)
Comms.DialogueFinished:Connect(function(id)
	if id == Dilya.firstCall.id then
		Comms.notify(Dilya.reminder)
	end
end)
layout()
render()
