
---@diagnostic disable : lowercase-global


--- Lets you create a field that can be `nil`
---@param _type Luva.MixedType Cannot be empty nor a ready-value
---@return Luva.Lang.Field
---@nodiscard
maybe = function (_type)
    if not _LUVA.Utils.IsType(_type) then
        error ("Should be type", 2)
    end

    local result = _LUVA._ParseGeneralProp(_type)
    _LUVA._ParseAsNilable(result)
    return result
end