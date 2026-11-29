

---@diagnostic disable : lowercase-global


---@alias Luva.Lang.PropNames "prototype"|"default"|"constructor"|"destructor"|"static"|"const"|"template"|"extends"|"implements"|"static_assert"
---@alias Luva.Lang.PropFuncNames "AddConstant"|"AddField"|"AddMethod"|"AddAccessor"

do
    ---@generic TInstance : Luva.Object
    ---@class Luva.Lang.ClassBuilder : metatable
    ---@field public prototype Luva.Lang.PrototypeBuilder|nil
    ---@field public default fun(self: TInstance)|nil
    ---@field public constructor fun(setPrototype: fun(obj: TInstance), ...: any[])|nil
    ---@field public destructor nil|fun(self: TInstance)
    ---@field public static table<string, Luva.Dynamic>|nil
    ---@field public const table<string, Luva.Dynamic>|nil
    ---@field public template fun(...: Luva.MixedType)|nil
    ---@field public extends Luva.Type|nil
    -- ---@field public implements Luva.Interface[]|nil
    local __classBuilder
end


local instanceSigns = { "prototype", "constructor", "destructor", "extends", "implements" }

---@param classBuilder Luva.Lang.ClassBuilder
---@return Luva.Lang.TypesMetatableNames
---@return Luva.Kinds
---@nodiscard
local function _GetClassMetatableName(classBuilder)
    if classBuilder.template then
        return "TemplateClass", "class"
    end

    if _LUVA.Utils.HasAnyOf(_LUVA.Utils.KeysOf(classBuilder), instanceSigns) then
        return "InstanceClass", "class"
    end

    return "StaticClass", "static_class"
end



---@param classFields table<Luva.Lang.Identifier, Luva.Lang.Field<any>>
---@param staticBuilder table<Luva.Lang.Identifier, any>
local function _TryAddStaticFields(classFields, staticBuilder)
    if not staticBuilder then
        return
    end

    for identifier, content in pairs(staticBuilder) do
        if kindof (content, "field") then
            classFields[identifier] = content
        elseif type (content) == "function" then
            classFields[identifier] = _LUVA._ParseMethod(content)
        else
            classFields[identifier] = _LUVA._ParseField(content)
        end
    end
end

--[[
---@param resultClass Luva.Type
---@param classBuilder Luva.Lang.ClassBuilder
local function _TryAddStaticConst(resultClass, classBuilder)
    _tryAddStatic(classBuilder, "const", function (index, content)
        resultClass:__AddConstant(index, content)   ---@diagnostic disable-line : invisible
    end)
end
]]

---@param resultClass Luva.Type
---@param classBuilder Luva.Lang.ClassBuilder
local function _TryAddStaticTemplate(resultClass, classBuilder)
    local template = classBuilder.template
    if not template then
        return
    end

    _LUVA._ImplementTemplate(resultClass, classBuilder, template)
end

---@param resultClass Luva.Type
---@param classBuilder Luva.Lang.ClassBuilder
local function _TryAddStaticExtends(resultClass, classBuilder)
    if not classBuilder.extends then
        classBuilder.extends = Luva.Object
    end

    -- handle extend
end
--[[
---@param resultClass Luva.Type
---@param classBuilder Luva.Lang.ClassBuilder
local function _TryAddStaticImplements(resultClass, classBuilder)
    if not classBuilder.implements then
        return
    end

    -- handle implements
end
]]


--- Creates a class
---@param classBuilder Luva.Lang.ClassBuilder
---@return Luva.Type
---@nodiscard
class = function (classBuilder)

    ---@type Luva.Type
    local resultClass = { }   ---@diagnostic disable-line : missing-fields

    _LUVA.SecuredObject.SecureType(resultClass, _GetClassMetatableName(classBuilder))

    -- _TryAddStaticTemplate(resultClass, classBuilder)
    -- _TryAddStaticExtends(resultClass, classBuilder)
    -- _TryAddStaticImplements(resultClass, classBuilder)
    -- _TryAddStaticConst(resultClass, classBuilder)
    _TryAddStaticFields(resultClass.__Fields, classBuilder.static)  ---@diagnostic disable-line : invisible


    if classBuilder.prototype then
        _LUVA._SetupPrototype(resultClass, classBuilder.prototype)

        _LUVA._SetupConstructorBase(resultClass)

        local constructors = resultClass.__Constructors ---@diagnostic disable-line : invisible

        _LUVA._SetupDefaultConstructorAndMaybeCaller(constructors, classBuilder.default)

        if classBuilder.constructor then
            _LUVA._SetupConstructor(constructors, classBuilder.constructor)
        end

        _LUVA._SetupDestructor(resultClass, classBuilder.destructor)

        _LUVA._SetupConversions(resultClass, classBuilder)
    end

    return resultClass
end