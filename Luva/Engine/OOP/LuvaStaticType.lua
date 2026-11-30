

do
    
    ---@class Luva.StaticType : Luva.Lang.StrictKind
    ---@field protected __StaticFields table<Luva.Lang.Identifier, Luva.Lang.Field<any>>
    ---@field protected __StaticAccessors table<Luva.Lang.Identifier, Luva.Lang.Accessor<any>>
    local __staticClass
end



do
    ---@class Luva.Lang.Generic
    ---@field private __Requirement fun(T: Luva.MixedType): boolean
    local __generic

    ---@alias Luva.Lang.Template table<Luva.Lang.Identifier, Luva.Lang.Generic>

    ---@class Luva.Lang.TemplateClass : Luva.Lang.StrictKind
    ---@field private __GeneratedClasses table<Luva.MixedType[], Luva.Type>
    ---@field private __Template Luva.Lang.Template
    ---@field private __Class Luva.Type
    local __templateClass
end




_LUVA.OOP = { }









---@type table<string, metatable>
_LUVA.OOP.Metatables = { }


_LUVA.OOP.Metatables.TemplateClass = {
        --[[
        ---@param self Luva.TemplateClass
        ---@param index Luva.Type|Luva.Type[]
        ---@return Luva.Type
        ---@nodiscard
        __index = function (self, index)
            local templ = self.__Template   ---@diagnostic disable-line : invisible
            ---@type Luva.Type[]
            local filledTemplate = { }

            if #templ == 1 then -- only 1 generic type, accept template[T] and template[{T}]
                -- if array
                if kindof (index) == "lua" then
                    index = index[1]
                end

                ---@cast index -Luva.Type[]
                table.insert(filledTemplate, index)
            else -- many generic types, accept only template[{...}]
                -- array
                if kindof (index) == "lua" then
                    for _, v in ipairs(index) do
                        table.insert(filledTemplate, v)
                    end
                else -- single type - error
                    error (ERR_TEMPLATE_NOT_ENOUGH_TYPES)
                end
            end

            -- search for existing
            local generatedClasses = self.__GeneratedClasses    ---@diagnostic disable-line : invisible
            for existingTemplate, existingType in pairs(generatedClasses) do
                if _LUVA.Utils.IsSameByValue(existingTemplate, filledTemplate) then
                    return existingType
                end
            end

            -- generate a new type
            local generatedClass = _LUVA._GenerateFromTemplate(self, "class", filledTemplate)
            generatedClasses[filledTemplate] = generatedClass

            return generatedClass
        end
        ]]
}



---@param _type Luva.Type
---@param index Luva.Dynamic
---@return any
---@nodiscard
local function _secureGetFromType(_type, index)
    local _field = _type.__Fields[index]  ---@diagnostic disable-line : invisible
    if _field then
        ---@cast _field Luva.Lang.Field
        local v = _field.Value

        _checkIsGetLegal(_field, v)

        return v
    end

    ---@type Luva.Lang.Accessor
    local _accessor = _type.__Accessors[index]   ---@diagnostic disable-line : invisible
    if _accessor then
        return _runAccessorGeneral(_accessor, _type, "get")
    end

    _undefinedField(index)
end


---@param _type Luva.Type
---@param index Luva.Dynamic
---@param value any
local function _secureSetInType(_type, index, value)

    local isValueNil = value == nil

    ---@type Luva.Lang.Field
    local _field = _type.__Fields[index]   ---@diagnostic disable-line : invisible

    if _field then
        _secureFieldSet(isValueNil, _field, value)

        _field.Value = value
        return
    end

    local _accessor = _type.__Accessors[index]   ---@diagnostic disable-line : invisible
    if _accessor then
        _runAccessorGeneral(_accessor, _type, "set", value)
        return
    end

    _undefinedField(index)
end


_LUVA.OOP.Metatables.StaticClass = {
    ---@param self Luva.Type
    ---@param index Luva.Dynamic
    ---@return any
    __index = function (self, index)
        return _secureGetFromType(self, index)
    end,

    ---@param self Luva.Type
    ---@param index Luva.Dynamic
    ---@param value any
    __newindex = function (self, index, value)
        _secureSetInType(self, index, value)
    end
}

_LUVA.OOP.Metatables.InstanceClass = {
    __index = _LUVA.OOP.Metatables.StaticClass.__index,
    __newindex = _LUVA.OOP.Metatables.StaticClass.__newindex,

    ---@param self Luva.Type
    ---@param ... any[]
    ---@return Luva.Object
    __call = function (self, ...)
        local argsCount = select ("#", ...)
        local instance = nil

        if argsCount == 0 then
            instance = self.__Constructors.DefaultConstructor(self) ---@diagnostic disable-line : invisible
        else
            instance = self.__Constructors.CustomConstructor(self, ...)  ---@diagnostic disable-line : invisible
        end

        return instance
    end,
}


--- Creates a static type
---@return Luva.StaticType
---@nodiscard
function _LUVA.OOP.CreateStaticType()
    ---@type Luva.StaticType
    local resultType = {
        __Kinds = { "static_class" },
        __StaticFields = { },
        __StaticAccessors = { }
    }

    setmetatable(resultType, _LUVA.OOP.Metatables.StaticClass)

    return resultType
end





-- Searching for fields
-- 1. Fields
-- 2. Accessors
-- 3. User-defined (__Metatable._index / __Metatable._newindex)


local ERR_UNDEFINED_FIELD = "Tried to access undefined field"
local ERR_ASSIGNED_NIL = "Tried to assign nil (remove property). Use \"maybe(-type-)\" instead. If the error persists, ensure that you have imported \"maybe\" correctly."
local ERR_TRIED_MODIFY_CONSTANT= "Tried to modify a constant or read-only value"
local ERR_TRIED_MODIFY_METHOD = "Tried to modify a method (which is read-only)"
local ERR_NO_GET_OR_SET = "This accessor doesn't have a defined get or set method (it's read-only or write only)"
local ERR_TEMPLATE_NOT_ENOUGH_TYPES = "Provided types count didn't match the required by the template/generic"



---@param _type Luva.Type
---@param identifier Luva.Lang.Identifier
local function _checkIfExistsInType(_type, identifier)
    if _type.__Fields[identifier] ~= nil or _type.__Accessors[identifier] ~= nil then    ---@diagnostic disable-line : invisible
        error ("Identifier \"" .. identifier .. "\" already exists in this Type")
    end
end

---@param obj Luva.Object
---@param identifier Luva.Lang.Identifier
local function _checkIfExistsInInstance(obj, identifier)
    for k, v in pairs(obj.__FieldValues) do  ---@diagnostic disable-line : invisible
        if k == identifier then
            error ("Identifier \"" .. identifier .. "\" already exists in this instance")
        end
    end

    for k, v in pairs(obj.__Type.__Prototype.__Accessors) do  ---@diagnostic disable-line : invisible
        if k == identifier then
            error ("Identifier \"" .. identifier .. "\" already exists in this instance")
        end
    end
end


---@alias Luva.Lang.TypesMetatableNames "TemplateClass"|"StaticClass"|"InstanceClass"

local ERR_TRIED_TO_CALL_OBJECT = "Tried to call object. Override the operator in it's type or ensure that you have used multi-setter correctly"


---@param _field Luva.Lang.Field
---@param value any
local function _checkIsGetLegal(_field, value)
    if value == nil and (_field.IsReadOnly or not _field.IsNilable) then
        error ("Tried refering to an not-initialised non-nilable field", 3)
    end
end

---@param _accessor Luva.Lang.Accessor
---@param obj table
---@param accName "get"|"set"
---@param value any
local function _runAccessorGeneral(_accessor, obj, accName, value)
    if not _accessor[accName] then
        error (ERR_NO_GET_OR_SET)
    end

    return _accessor[accName](obj, value)
end

---@param index any
local function _undefinedField(index)
    error (ERR_UNDEFINED_FIELD .. ": " .. tostring(index), 3)
end



---@param isValueNil boolean
---@param _field Luva.Lang.Field
---@param value any
local function _secureFieldSet(isValueNil, _field, value)
    if isValueNil and not _field.IsNilable then
        error (ERR_ASSIGNED_NIL)
    elseif _field.IsReadOnly and _field.Value ~= nil then
        error (ERR_TRIED_MODIFY_CONSTANT)
    end

    _LUVA.AssureType(value, _field.Type, 4, _field.IsNilable)
end







--- Fills the class (or class prototype) with fields and accessors
---@param prototype Luva.Type|Luva.Lang.ClassPrototype
---@param builder table<Luva.Lang.Identifier, any>
---@param fieldsTableName "__Fields"|"Fields"
---@param accessorsTableName "__Accessors"|"Accessors"
_LUVA._FieldsFill = function (prototype, builder, fieldsTableName, accessorsTableName)
    local fields, accessors = prototype[fieldsTableName], prototype[accessorsTableName] ---@diagnostic disable-line : invisible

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