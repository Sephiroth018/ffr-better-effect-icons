local mod_log = {}

---Writes a line with the mod's name to UE4SS's log.
---@param message string
function mod_log.write(message)
  print("[BetterEffectIcons] " .. message .. "\n")
end

return mod_log
