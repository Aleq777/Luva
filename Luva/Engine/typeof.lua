
---@diagnostic disable : lowercase-global



--- Returns the reference to the
--- type of `expr` or just string for scalar Lua types. <br />
---@param expr any
---@return Luva.MixedType type # In case of scalars, returns the string of type
---@see type
---@nodiscard
typeof = function (expr)
    local t = type (expr)

    if t ~= "table" then
        return t
    end

    if not expr.__Kind or expr.__Kind ~= "instance" then
        return "table"
    end

    return expr.__Type
end