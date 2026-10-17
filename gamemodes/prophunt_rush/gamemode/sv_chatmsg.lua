-- The file provides the functionality for sending chat messages to players from
-- the server. This is used instead of PrintMessage because we want to have
-- colored messages (PrintMessage can't do this).

util.AddNetworkString("ph_chatmsg")
local PlayerMeta = FindMetaTable("Player")

-- Sends a message to an individual player.
function PlayerMeta:PlayerChatMsg(...)
	net.Start("ph_chatmsg")
	net.WriteTable({...})
	net.Send(self)
end

-- Sends a message to every player.
function GlobalChatMsg(...)
	net.Start("ph_chatmsg")
	net.WriteTable({...})
	net.Broadcast()
end

-- Notification enums only exist clientside, mirror the values we use.
NOTIFY_GENERIC = NOTIFY_GENERIC || 0
NOTIFY_ERROR = NOTIFY_ERROR || 1
NOTIFY_HINT = NOTIFY_HINT || 3

util.AddNetworkString("ph_notify")

-- Shows a notification in the corner of a player's screen.
-- Never build Lua code from player data (SendLua): a crafted nickname could run code on the client.
function PlayerMeta:PHNotify(text, notifyType, duration)
	net.Start("ph_notify")
	net.WriteString(text)
	net.WriteUInt(notifyType || NOTIFY_GENERIC, 3)
	net.WriteUInt(duration || 3, 5)
	net.Send(self)
end
