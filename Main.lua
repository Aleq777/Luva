

Human = class {
    prototype = {
        Name = readonly "string",
    },
    ["string"] = function (self)
        return self.Name
    end
}

local x = Human()

x.Name = "etsadgdgs"



print(as(x, "string"))

-- x.Name = nil
-- -- x.Name = "s"
-- print(x.Name)
-- x:Greet()

-- Human.Count = 15

-- print(Human.Count)

--[[
Human = class {
    prototype = {
        _Parent = maybe("table"),
        Parent = accessor {
            get = function (self)
                return self._Parent
            end,
            set = function (self, value)
                param (value, Human)
                self._Parent = value
            end
        },
        Name = readonly("string"),
        Age = accessor {
            get = function (self)
                return self._Age
            end,

            set = function (self, value)
                print "I am older!"
                self._Age = value
            end
        },
        _Age = "number",
        Greet = function (self)
            print ("Hello, I am " .. self.Name)
        end,
    },

    constructor = function (setPrototype, name, age, parent)
        setPrototype {
            Name = name,
            Age = age,
            -- Parent = parent
        }
        Human.HumansCreated = Human.HumansCreated + 1
    end,

    default = function ()
        Human.HumansCreated = Human.HumansCreated + 1
        print "Human created"
    end,

    static = {
        HumansCreated = 0,
        WhoIsOlder = function (humanA, humanB)
            if humanA.Age > humanB.Age then
                print (humanA.Name .. " is older")
            elseif humanA.Age < humanB.Age then
                print (humanB.Age .. " is older")
            else
                print("Same age")
            end
        end
    },

    ["number"] = function (self)
        return self.Age
    end,

    __add = function (self, h2)
        return self.Age + h2.Age
    end
}



local moose = Human()
local aleq = Human()

aleq {
    Name = "aleq",
    Age = 20
}

moose {
    Name = "moose",
    Age = 20
}

-- moose.RealName = ""

-- print(moose + aleq)
]]
