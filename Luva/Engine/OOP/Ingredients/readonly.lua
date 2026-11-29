
---@diagnostic disable : lowercase-global

--- Assign field in a custom type as a read-only. <br />
---@param _type Luva.MixedType Cannot be empty nor a ready-value
---@return Luva.Lang.Field
---@nodiscard
readonly = function (_type)
    if _LUVA.Utils.IsInstance(_type) then
        error ("Readonlys can have only types as an argument, not nil nor value!", 2)
    end

    local result = _LUVA._ParseGeneralProp(_type)
    _LUVA._ParseAsReadOnly(result)
    return result
end