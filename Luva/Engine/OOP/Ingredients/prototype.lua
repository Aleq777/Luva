
---@diagnostic disable : lowercase-global


---@alias Luva.Lang.PrototypeBuilder table<Luva.Lang.Identifier, any>

do
    ---@class Luva.Lang.ClassPrototype
    ---@field public __PrototypeMetatable Luva.Lang.PseudoMetatable
    -- ---@field public Readonlys table<Luva.Lang.Identifier, Luva.Dynamic>
    ---@field public __Fields table<Luva.Lang.Identifier, Luva.Lang.Field<any>>
    -- ---@field public Methods table<Luva.Lang.Identifier, function>
    ---@field public __Accessors table<Luva.Lang.Identifier, Luva.Lang.Accessor<Luva.Object>>
    local __prototype
end

-- local ERR_NO_FIELD_FOUND_PROTOTYPE = "Haven't found a field corresponding to GetByIdentifier's argument"



---@param resultClass Luva.Type
---@param prototypeBuilder Luva.Lang.PrototypeBuilder
function _LUVA._SetupPrototype(resultClass, prototypeBuilder)

    rawset(resultClass, "__Prototype", {
        __PrototypeMetatable = { },
        -- Readonlys = { },
        __Fields = {
            Equals = _LUVA._ParseMethod(function (self, v)
                if
                    type (v) ~= "table"
                    or not v.__Type
                    or self.__Type ~= v.__Type  ---@diagnostic disable-line : invisible
                then
                    return false
                end

                return _LUVA.Utils.IsSameByValue(self, v, true)
            end),

            ToString = _LUVA._ParseMethod(function (self)
                local result = "Luva.Object {"

                _LUVA.Utils.Entries(self, function (index, value)
                    if kindof (value, "field") then
                        result = result .. "\n\t" .. tostring(index) .. ":\t" .. tostring(value.Value)
                    else
                        result = result .. "\n\t" .. tostring(index) .. ":\t" .. tostring(value)
                    end
                end)

                result = result .. "\n}"

                return result
            end),

            Extends = _LUVA._ParseMethod(function (self, t)
                -- All Luva Objects do inherit Luva.Object
                if t == Luva.Object then
                    return true
                end

                ---@type Luva.Type
                local temp = self.__Type.__Extends  ---@diagnostic disable-line : invisible

                while temp ~= Luva.Object do
                    if temp == t then -- found - the type is inheriting `t`
                        return true
                    end

                    -- dig deeper
                    temp = temp.__Extends   ---@diagnostic disable-line : invisible
                end

                -- At Luva.Object, there is nothing to dig deeper
                return false
            end),

            Implements = _LUVA._ParseMethod(function (self, i)
                
            end)
        },
        __Accessors = { },
    } --[[@as Luva.Lang.ClassPrototype]])

    ---@type Luva.Lang.ClassPrototype
    local prototype = resultClass.__Prototype   ---@diagnostic disable-line : invisible
    prototype.__PrototypeMetatable = _LUVA.Utils.Copy(_LUVA.SecuredObject.Metatables.InstanceBase)

    local _fields, _accessors = prototype.__Fields, prototype.__Accessors

    for identifier, content in pairs(prototypeBuilder) do

        if kindof (content, "accessor") then
            _accessors[identifier] = content
        elseif kindof (content, "const_expr") then
            error ("Constants should be defined as static or use 'maybe'!")
        elseif kindof (content, "field") then
            _fields[identifier] = content
        elseif type (content) == "function" then
            _fields[identifier] = _LUVA._ParseMethod(content --[[@as Luva.Lang.Method]])
        else
            _fields[identifier] = _LUVA._ParseField(content)
        end
    end
end