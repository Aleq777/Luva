

--- Fills the class/prototype with fields and accessors
---@overload fun()
---@param _type Luva.StaticType
---@param builder table<Luva.Lang.Identifier, any>
function _LUVA.OOP.FieldsFill(_type, builder)
    local fields, accessors = _type.__Fields, _type.__Accessors ---@diagnostic disable-line : invisible

    for identifier, content in pairs(builder) do

        if kindof (content, "accessor") then
            accessors[identifier] = content
        elseif kindof (content, "field") then
            fields[identifier] = content
        elseif type (content) == "function" then
            fields[identifier] = _LUVA._ParseMethod(content)
        else
            fields[identifier] = _LUVA._ParseField(content)
        end

    end
end



---@param metatableName "StaticClass"|"InstanceClass"
---@param builder Luva.Lang.ClassBuilder
function _LUVA.OOP.CreateTypeBase(metatableName, builder)

    local resultType = {
        __Kinds = { },
        __Fields = { },
        __Accessors = { }
    }

    local static = builder.static
    if static then
        _LUVA._FieldsFill(resultType, static)
    end

    setmetatable(resultType, _LUVA.OOP.Metatables[metatableName])

    return resultType
end