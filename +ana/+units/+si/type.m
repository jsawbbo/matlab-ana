classdef type < int32
    %ana.units.si.type       Classification of unit terms relative to SI.
    %
    %   Base and Derived identify SI units, independently of the internal
    %   dimensional basis. The unprefixed gram is classified as Base for
    %   catalog purposes because the SI base unit kg is formed from it.
    %   Accepted retains the historical SI Brochure grouping of non-SI
    %   units accepted for use with SI. Since June 2026 the brochure
    %   explicitly assigns non-SI units no special status within SI.
    %   Other identifies additional non-SI units.
    %
    %   Reference: https://doi.org/10.59161/AUEZ1291 (SI Brochure, sections 2 and 4)
    %
    enumeration
        Other (0)               % Non-SI Unit.
        Base (1)                % SI base unit.
        Derived (2)             % A derived SI unit.
        Accepted (3)            % Historically accepted non-SI unit (e.g. liter).
    end
end