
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
    -- ---@field protected __AddConstant     fun(self: Luva.Lang.SecuredObject, name: Luva.Lang.Identifier, constant: Luva.Dynamic)
    ---@field protected __AddField        fun(self: Luva.Lang.SecuredObject, name: Luva.Lang.Identifier, _field: Luva.Dynamic)
    -- ---@field protected __AddMethod       fun(self: Luva.Lang.SecuredObject, name: Luva.Lang.Identifier, method: function)
     ---@field protected __AddAccessor     fun(self: Luva.Lang.SecuredObject, name: Luva.Lang.Identifier, accessor: Luva.Lang.Accessor<Luva.Object>)
    -- ---@field protected __SetConstants    fun(self: Luva.Lang.SecuredObject, constants: table<Luva.Lang.Identifier, Luva.Dynamic>)
    ---@field protected __SetFields       fun(self: Luva.Lang.SecuredObject, fields: table<Luva.Lang.Identifier, Luva.Dynamic>)
    -- ---@field protected __SetMethods      fun(self: Luva.Lang.SecuredObject, methods: table<Luva.Lang.Identifier, function>)
     ---@field protected __SetAccessors    fun(self: Luva.Lang.SecuredObject, accessors: table<Luva.Lang.Identifier, Luva.Lang.Accessor<Luva.Object>>)
    -- ---@field protected __SetGenerics fun(self: Luva.Lang.SecuredObject, generics: table<Luva.Lang.Identifier, Luva.Type|nil>)
    ---@
    -- ---@field private __Constants   table<Luva.Lang.Identifier, Luva.Lang.Field<any>>
    ---@field private __Fields      table<Luva.Lang.Identifier, Luva.Lang.Field<any>>
    -- ---@field private __Methods     nil|table<Luva.Lang.Identifier, function>
    ---@field private __Accessors   table<Luva.Lang.Identifier, Luva.Lang.Accessor<Luva.Object>>
    -- ---@field private __Generics    nil|table<Luva.Lang.Identifier, Luva.Type|nil>
    ---@field private __Type        Luva.Type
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





---@param obj Luva.Lang.SecuredObject
---@param identifier Luva.Lang.Identifier
---@return boolean
---@nodiscard
local function _doesIdentifierExist(obj, identifier)
    if obj.__Fields[identifier] or obj.__Accessors[identifier] then ---@diagnostic disable-line : invisible
        return true
    end

    return false
end

---@param obj Luva.Lang.SecuredObject
---@param identifier Luva.Lang.Identifier
local function _checkIfNew(obj, identifier)
    if _doesIdentifierExist(obj, identifier) then
        error ("Identifier \"" .. identifier .. "\" already exists in this SecuredObject")
    end
end

---@alias Luva.Lang.TypesMetatableNames "TemplateClass"|"StaticClass"|"InstanceClass"

local ERR_TRIED_TO_CALL_OBJECT = "Tried to call object. Override the operator in it's type or ensure that you have used multi-setter correctly"

---@param obj Luva.Lang.SecuredObject
---@param index Luva.Dynamic
---@return any
---@nodiscard
local function _secureGet(obj, index, searchInParent)
    local _field = obj.__Fields[index]  ---@diagnostic disable-line : invisible
    if _field then
        ---@cast _field Luva.Lang.Field
        local v = _field.Value
        if v == nil and (_field.IsReadOnly or not _field.IsNilable) then
            error ("Tried refering to an not-initialised non-nilable field", 3)
        end

        return v
    end

    local _accessors = obj.__Accessors  ---@diagnostic disable-line : invisible
    if _accessors then
        local accessor = _accessors[index]
        ---@cast accessor Luva.Lang.Accessor<Luva.Object>
        if accessor then
            if not accessor.get then
                error (ERR_NO_GET_OR_SET)
            end

            ---@cast obj Luva.Object
            return accessor.get(obj)
        end
    end

    -- operator []
    local userDef = getmetatable (obj)._index
    if userDef then
        return userDef(obj, index)
    end

    error (ERR_UNDEFINED_FIELD .. ": " .. tostring(index), 3)
end


---@param obj Luva.Lang.SecuredObject
---@param index Luva.Dynamic
---@param value Luva.Dynamic
local function _secureSet(obj, index, value)
    -- if obj.__Constants[index] then ---@diagnostic disable-line : invisible
    --     error (ERR_TRIED_MODIFY_CONSTANT, 3)
    -- elseif obj.__Methods[index] then   ---@diagnostic disable-line : invisible
    --     error (ERR_TRIED_MODIFY_METHOD, 3)
    -- elseif obj.__Generics and obj.__Generics[index] then  ---@diagnostic disable-line : invisible
    -- if obj.__Generics and obj.__Generics[index] then  ---@diagnostic disable-line : invisible
    --     error (ERR_TRIED_MODIFY_CONSTANT, 3)
    -- end

    local isValueNil = value == nil

    ---@type Luva.Lang.Field
    local field = obj.__Fields[index]   ---@diagnostic disable-line : invisible

    if field then
        if isValueNil and not field.IsNilable then
            error (ERR_ASSIGNED_NIL)
        elseif field.IsReadOnly and field.Value ~= nil then
            error (ERR_TRIED_MODIFY_CONSTANT)
        end

        _LUVA.AssureType(value, field.Type, 4, field.IsNilable)

        field.Value = value
        return
    end

    local _accessors = obj.__Accessors  ---@diagnostic disable-line : invisible
    if _accessors then
        ---@type Luva.Lang.Accessor<Luva.Object>
        local accessor = _accessors[index]
        if accessor then
            if not accessor.set then
                error (ERR_NO_GET_OR_SET)
            end

            ---@cast obj Luva.Object
            accessor.set(obj, value)
            return
        end
    end

    -- operator =
    local userDef = getmetatable (obj)._newindex
    if userDef then
        userDef(obj, index, value)
        return
    end

    error (ERR_UNDEFINED_FIELD .. ": " .. tostring(index), 3)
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
        ---@param self Luva.Lang.SecuredObject
        ---@param index Luva.Dynamic
        ---@return any
        __index = function (self, index)
            return _secureGet(self, index)
        end,

        ---@param self Luva.Lang.SecuredObject
        ---@param index Luva.Dynamic
        ---@param value any
        __newindex = function (self, index, value)
            _secureSet(self, index, value)
        end
    },

    InstanceClass = {
        ---@param self Luva.Type
        ---@param index Luva.Dynamic
        __index = function (self, index)
            return _secureGet(self, index)
        end,

        ---@param self Luva.Type
        ---@param index Luva.Dynamic
        ---@param value any
        __newindex = function (self, index, value)
            _secureSet(self, index, value)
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
            return _secureGet(self, index)
        end,

        ---@param self Luva.Object
        ---@param index Luva.Dynamic
        ---@param value any
        __newindex = function (self, index, value)
            _secureSet(self, index, value)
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

            for fieldName, fieldContent in pairs(argFirst) do
                local f = self.__Fields[fieldName]  ---@diagnostic disable-line : invisible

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


--- Fills the object with fields and accessors
---@param obj Luva.Lang.SecuredObject
---@param builder table<Luva.Lang.Identifier, any>
_LUVA._FieldsFill = function (obj, builder)
    local fields, accessors = obj.__Fields, obj.__Accessors ---@diagnostic disable-line : invisible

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

--- Secures an object
---@param obj table
---@param metatable metatable
---@param kinds Luva.Kinds[]
---@param _type Luva.Type
function _LUVA.SecuredObject.Secure(obj, metatable, kinds, _type)

    _LUVA.Utils.SafeInjectRef(obj, {
        __Kinds = kinds, -- default
        __Type = _type,
        -- __Metatable = metatable,
        -- __Constants = { },
        __Fields = { }, -- any field type + methods
        -- __Methods = { },
        __Accessors = { },
        -- __Generics = { },
        -- __SetGenerics = function (self, generics)
        --     self.__Generics = generics  ---@diagnostic disable-line : invisible
        -- end,

        __SetAccessors = function (self, accessors)
            self.__Accessors = accessors    ---@diagnostic disable-line : invisible
        end,

        -- __SetConstants = function (self, constants)
        --     self.__Constants = constants    ---@diagnostic disable-line : invisible
        -- end,

        __SetFields = function (self, fields)
            self.__Fields = fields  ---@diagnostic disable-line : invisible
        end,

        -- __SetMethods = function (self, methods)
        --     self.__Methods = methods    ---@diagnostic disable-line : invisible
        -- end,

        __AddAccessor = function (self, name, accessor)
            _checkIfNew(self, name)
            self.__Accessors[name] = accessor   ---@diagnostic disable-line : invisible
        end,

        -- __AddConstant = function (self, name, constant)
        --     _checkIfNew(self, name)
        --     self.__Constants[name] = _LUVA._ParseConstant(constant)   ---@diagnostic disable-line : invisible
        -- end,

        __AddField = function (self, name, _field)
            _checkIfNew(self, name)
            self.__Fields[name] = _LUVA._ParseField(_field)    ---@diagnostic disable-line : invisible
        end,

        -- __AddMethod = function (self, name, method)
        --     _checkIfNew(self, name)
        --     self.__Methods[name] = method   ---@diagnostic disable-line : invisible
        -- end,

    } --[[@as Luva.Lang.SecuredObject]])

    setmetatable (obj, metatable)
end


--- Secures an (not-yet)instance of a type
---@param instance table
---@param _class Luva.Type
-- ---@param prototypeMetatable metatable
function _LUVA.SecuredObject.SecureInstance(instance, _class --[[prototypeMetatable]])
    if _class == Luva.Type then
        error ("Tried to secure an instance with Luva.Type. Change the type or use 'SecureType' function!", 2)
    end

    -- _LUVA.SecuredObject.Secure(instance, prototypeMetatable, "instance")
    _LUVA.SecuredObject.Secure(
        instance,
        _class.__Prototype.PrototypeMetatable,  ---@diagnostic disable-line : invisible
        { "instance" },
        _class
    )
end

--- Secures a type
---@param obj table
---@param metatableName "StaticClass"|"InstanceClass"|"TemplateClass"
---@param kind "class"|"struct"|"record"|"singleton"|"interface"|"static_class"
function _LUVA.SecuredObject.SecureType(obj, metatableName, kind)
    if (metatableName == "StaticClass" and kind ~= "static_class") or (kind == "static_class" and metatableName ~= "StaticClass") then
        error ("Type to-be-secured needs to have correct kind! Provided 2 separate kinds: (not)class nor (not)static_class")
    end
    _LUVA.SecuredObject.Secure(
        obj,
        _LUVA.SecuredObject.Metatables[metatableName],
        { "luva_type", kind },
        Luva.Type
    )
end