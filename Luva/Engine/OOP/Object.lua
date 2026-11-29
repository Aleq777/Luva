

-- -@field public Implements fun(self: Luva.Object, i: Luva.Interface): boolean
---@class Luva.Object : Luva.Lang.StrictKind
---@field private __Type Luva.Type
---@field private __FieldValues table<Luva.Lang.Identifier, any>
---@field public Equals fun(self: Luva.Object, v: any): boolean Checks by value
---@field public ToString fun(self: Luva.Object): string
---@field public Extends fun(self: Luva.Object, t: Luva.Type): boolean
---@field public ToPrime fun(self: Luva.Object): any
---@operator call(table): Luva.Object If not overriden, it acts like a multi-setter
local Object --= struct { }




