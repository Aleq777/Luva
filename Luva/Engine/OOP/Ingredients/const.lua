
---@diagnostic disable : lowercase-global



--- Create a constant field
---@generic T : Luva.Dynamic
---@param value T cannot be nil
---@return Luva.Lang.Field<T>
---@nodiscard
const = function (value)
    local result = _LUVA._ParseField(value)
    _LUVA._ParseAsReadOnly(result)
    return result
end