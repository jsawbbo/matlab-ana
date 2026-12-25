classdef type < int32
    %ana.units.si.type       Classification of unit terms relative to SI.
    %
    %   Base and Derived identify SI units, independently of the internal
    %   dimensional basis. The unprefixed gram is classified as Base for
    %   catalog purposes because the SI base unit kg is formed from it.
    %   Related identifies non-SI units closely associated with SI in
    %   scientific practice. This is an ANA classification, not a formal
    %   SI category or an endorsement by the BIPM. Its initial membership
    %   follows the historical list of units accepted for use with SI.
    %   Other identifies remaining non-SI units. Neither classification
    %   implies specific prefix or arithmetic rules.
    %
    %   Reference: https://doi.org/10.59161/AUEZ1291 (SI Brochure, sections 2 and 4)
    %
    enumeration
        Other (0)               % Other non-SI unit.
        Base (1)                % SI base unit.
        Derived (2)             % A derived SI unit.
        Related (3)             % Non-SI unit closely associated with SI.
    end
end