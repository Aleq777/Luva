

---@class Luva.Object : Luva.Lang.SecuredObject
-- ---@field public Equals fun(self: Luva.Object, v: any): Luva.Boolean Checks by value
---@field public ToString fun(self: Luva.Object): string
-- ---@field public Extends fun(self: Luva.Object, t: Luva.Type): Luva.Boolean
-- ---@field public Implements fun(self: Luva.Object, i: Luva.Interface): Luva.Boolean
---@field public ToPrime fun(self: Luva.Object): any
---@operator call(table): Luva.Object If not overriden, it acts like a multi-setter
local Object --= struct { }