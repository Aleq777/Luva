
---@diagnostic disable : lowercase-global


_LUVA.SecuredObject = { }

do
    ---@alias Luva.Lang.SafePseudoMetaNames # for Luva.Lang.PseudoMetatable
    ---| "__add"
    ---| "__sub"
    ---| "__mul"
    ---| "__div"
    ---| "__unm"
    ---| "__mod"
    ---| "__pow"
    ---| "__eq"
    ---| "__lt"
    ---| "__le"
    ---| "__concat"
    ---| "__len"
    ---| "_index" user defined []
    ---| "_newindex" user defined []=
    ---| "_call" user defined ()

    ---@class Luva.Lang.PseudoMetatable : metatable
    ---@field public _index nil|fun(self: table, index: any): any
    ---@field public _newindex nil|fun(self: table, index: any, value: any)
    local __pseudo

    ---@class Luva.Lang.SecuredObject : Luva.Lang.StrictKind
    ---@field private __Type        Luva.Type
    ---@field private __FieldValues table<Luva.Lang.Identifier, any>
    local __securedObject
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

---@param obj Luva.Lang.SecuredObject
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

---@param obj Luva.Object
---@param index Luva.Dynamic
---@return any
---@nodiscard
local function _secureGetFromInstance(obj, index)
    ---@type Luva.Lang.ClassPrototype
    local proto = obj.__Type.__Prototype    ---@diagnostic disable-line : invisible

    ---@type Luva.Lang.Field
    local _field = proto.__Fields[index]
    if _field then
        local v = obj.__FieldValues[index]  ---@diagnostic disable-line : invisible

        _checkIsGetLegal(_field, v)

        return v
    end

    ---@type Luva.Lang.Accessor
    local acc = proto.__Accessors[index]
    if acc then
        return acc.get(obj)
    end

    -- operator []
    ---@type function
    local userDef = getmetatable (obj)._index
    if userDef then
        return userDef(obj, index)
    end

    _undefinedField(index)
end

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

---@param obj Luva.Lang.SecuredObject
---@param index Luva.Dynamic
---@param value any
local function _secureSetInInstance(obj, index, value)
    local isValueNil = value == nil

    local _field = obj.__Type.__Prototype.__Fields[index]   ---@diagnostic disable-line : invisible
    if _field then
        _secureFieldSet(isValueNil, _field, value)

        obj.__FieldValues[index] = value    ---@diagnostic disable-line : invisible
        return
    end

    local _accessor = obj.__Type.__Prototype.__Accessors  ---@diagnostic disable-line : invisible
    if _accessor then
        _runAccessorGeneral(_accessor, obj, "set", value)
        return
    end

    ---@type function operator []
    local userDef = getmetatable (obj)._index
    if userDef then
        userDef(index, value)
        return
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

---@type table<string, metatable>
_LUVA.SecuredObject.Metatables = {
    -- rebuild this
    TemplateClass = {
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
    },

    StaticClass = {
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
    },

    InstanceClass = {
        ---@param self Luva.Type
        ---@param index Luva.Dynamic
        __index = function (self, index)
            return _secureGetFromType(self, index)
        end,

        ---@param self Luva.Type
        ---@param index Luva.Dynamic
        ---@param value any
        __newindex = function (self, index, value)
            _secureSetInType(self, index, value)
        end,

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
    },

    InstanceBase = {
        ---@param self Luva.Object
        ---@param index Luva.Dynamic
        ---@return any
        __index = function (self, index)
            return _secureGetFromInstance(self, index)
        end,

        ---@param self Luva.Object
        ---@param index Luva.Dynamic
        ---@param value any
        __newindex = function (self, index, value)
            _secureSetInInstance(self, index, value)
        end,

        ---@param self Luva.Object
        ---@return string
        ---@nodiscard
        __tostring = function (self)
            return self:ToString()
        end,

        ---@param self Luva.Object
        ---@param ... table|any[]
        ---@return Luva.Object|any ...
        __call = function (self, ...)
            local userDefined = getmetatable (self)._call   ---@diagnostic disable-line : invisible
            ---@cast userDefined function|nil
            if userDefined then
                return userDefined(self, ...)
            end

            -- mutli-setter with self-return
            local argCount = select ("#", ...)
            local argFirst = select (1, ...)
            if argCount ~= 1 or type (argFirst) ~= "table" then
                error (ERR_TRIED_TO_CALL_OBJECT, 3)
            end

            local fields = self.__Type.__Prototype.__Fields   ---@diagnostic disable-line : invisible
            for fieldName, fieldContent in pairs(argFirst) do
                local f = fields[fieldName]
                if f then
                    -- assure type only for fields, because accessors don't have auto-type-checks
                    _LUVA.AssureType(fieldContent, f.Type, 3, fieldName)
                end

                self[fieldName] = fieldContent
            end

            return self
        end,

        ---@version >5.1 On version 5.1, it just won't work
        ---@param self Luva.Object
        __gc = function (self)
            local destr = self.__Type.__Destructor  ---@diagnostic disable-line : invisible
            if destr then
                destr(self)
            end
        end
    },
}

_LUVA._FieldsFillForType = function ()
    
end

_LUVA._FieldsFillForInstance = function ()
    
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


--- Secures an (not-yet)instance of a type
---@param instance table becomes Luva.Object (minimum)
---@param _class Luva.Type
function _LUVA.SecuredObject.SecureInstance(instance, _class --[[prototypeMetatable]])
    if _class == Luva.Type then
        error ("Tried to secure an instance with Luva.Type. Change the type or use 'SecureType' function!", 2)
    end

    _LUVA.Utils.SafeInjectRef(instance, {
        __FieldValues = { },
        __Kinds = { "instance" },
        __Type = _class
    })

    setmetatable(instance, _class.__Prototype.__PrototypeMetatable) ---@diagnostic disable-line : invisible
end

--- Secures a type
---@param _type table
---@param metatableName "StaticClass"|"InstanceClass"|"TemplateClass"
---@param kind "class"|"struct"|"record"|"singleton"|"interface"|"static_class"
function _LUVA.SecuredObject.SecureType(_type, metatableName, kind)
    if (metatableName == "StaticClass" and kind ~= "static_class") or (kind == "static_class" and metatableName ~= "StaticClass") then
        error ("Type to-be-secured needs to have correct kind! Provided 2 separate kinds: (not)class nor (not)static_class")
    end

    _LUVA.Utils.SafeInjectRef(_type, {
        __Fields = { },
        __Accessors = { },
        __Kinds = { "luva_type", kind },
        __Type = Luva.Type
    })

    setmetatable (_type, _LUVA.SecuredObject.Metatables[metatableName])
end