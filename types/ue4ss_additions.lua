---@meta

-- UE4SS functions the game's UE4SS build has that the vendored definitions lack, as UE4SS's docs/lua-api.md describes them.

---Registers a callback that will get called after `UEngine::LoadMap` is called.
---@param Callback fun(Engine: RemoteUnrealParam, WorldContext: RemoteUnrealParam, URL: RemoteUnrealParam, PendingGame: RemoteUnrealParam, Error: string)
function RegisterLoadMapPostHook(Callback) end

-- The vendored definitions declare FName's methods on the global FName, which they then redefine as a function.
---@class FName
local FName = {}

---Returns the content as string
---@return string
function FName:ToString() end

-- The vendored definitions lose FText's methods the same way, to the global function FText.
---@class FText
local FText = {}

---Returns the content as string
---@return string
function FText:ToString() end

-- The vendored definitions use UScriptStruct without declaring it. `UDataTable:GetRowStruct` and
-- `StructProperty:GetStruct` return a struct's type, a UStruct.
---@class UScriptStruct : UStruct
