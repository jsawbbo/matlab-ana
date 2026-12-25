classdef type < int32
    %ana.units.si.type       FIXME
    %
    %   Detailed explanation goes here
    %
    enumeration
        Other (0)               % Non-SI Unit.
        Base (1)                % SI base unit.
        Derived (2)             % A derived SI unit.
        Accepted (3)            % Non-SI Unit, but accept by SI (e.g. liter).
    end
end