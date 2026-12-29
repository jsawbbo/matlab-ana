function cat = anaUnits()
%ANAUNITS   Define the elementary unit vocabulary of ANA.
%
%   Return unprefixed terms with exponent one. Alternative symbols have
%   separate entries. Persistence and indexing belong to term.catalog().
%   Entries select an identity or affine governor from their conversion
%   coefficients, or an opaque governor if conversion is unavailable.
%   Unit-specific extensions belong to anaSupplement.m.
%
%   The SI Brochure is the primary reference for unit definitions and
%   symbols. The catalog supplements SI with selected non-SI units and
%   favors conventional scientific and laboratory notation.
%   It is not a UCUM atom table: symbols may have different meanings
%   (e.g. b for bit, B for byte and D for diopter). The ASCII aliases are
%   ANA serialization spellings, not necessarily UCUM codes.
%
%   The ANA conversion basis is inspired by UCUM: m, s, g, rad, K, C, cd.
%   For an ordinary unprefixed unit at exponent one, the value in this
%   basis is factor * value + offset, as implemented by its governor.
%   In particular, 1 N = 1000 g*m/s^2.
%   The mole is a dimensionless count of 6.02214076e23 entities.
%   The radian is an independent dimension and the steradian is rad^2.
%
%   Governor.SI classifies the unit relative to SI, not the ANA basis.
%   The entry g is classified as Base because it is the unprefixed stem
%   of kg; kg itself is formed by applying the prefix k to g.
%   Related identifies non-SI units closely associated with SI in
%   scientific practice. Its membership is based on the historical
%   (pre-June 2026) SI Brochure grouping. Related is an ANA classification,
%   not a formal SI category, and implies no specific operational rules.
%   Other includes remaining non-SI units, including additional units
%   listed in the 2026 SI Brochure and selected laboratory units.
%
%   Logarithmic units are represented by opaque governors until a
%   supplement supplies their conversion semantics. For information units,
%   b and B denote bit and byte; dB is a separate, complete unit symbol.
%   Pixel and information units are dimensionless counts.
%   Affine conversions of degrees Celsius and Fahrenheit are defined here;
%   quantity arithmetic resolves offsets using the ANA basis. No separate
%   temperature difference type is defined.
%
%   References:
%   https://www.bipm.org/en/publications/si-brochure
%   https://doi.org/10.59161/AUEZ1291 (SI Brochure, 9th ed., v4.01; primary)
%   https://ucum.org/ucum#section-Base-Units (informative)
%   https://www.nist.gov/pml/us-surveyfoot/revised-unit-conversion-factors
%
%   See also ana.units.term, ana.units.dimension, ana.units.si.type.

    import ana.units.dimension
    import ana.units.si.type

    % Dimensional basis: length, time, mass, angle, temperature, charge,
    % luminous intensity. Use the indices defined by dimension.
    basis = eye(7);
    one = dimension();
    L = dimension(basis(dimension.Length,:));
    T = dimension(basis(dimension.Time,:));
    M = dimension(basis(dimension.Mass,:));
    R = dimension(basis(dimension.Angle,:));
    K = dimension(basis(dimension.Temperature,:));
    Q = dimension(basis(dimension.Charge,:));
    I = dimension(basis(dimension.Intensity,:));

    % Conversion constants and recurring derived dimensions.
    kg = 1e3;                  % gram per kilogram
    NA = 6.02214076e23;        % entities per mole (exact)
    e = 1.602176634e-19;       % elementary charge in coulombs (exact)
    Da = 1.66053906892e-24;    % dalton in grams (CODATA 2022)
    degree = pi/180;

    frequency = one/T;
    area = L^2;
    volume = L^3;
    velocity = L/T;
    acceleration = L/T^2;
    force = M*acceleration;
    pressure = force/area;
    energy = force*L;
    power = energy/T;
    current = Q/T;
    voltage = energy/Q;
    resistance = voltage/current;
    magneticFlux = voltage*T;
    magneticField = magneticFlux/area;
    solidAngle = R^2;
    luminousFlux = I*solidAngle;
    dose = energy/M;
    concentration = one/volume;

    % Unit symbol, dimension, SI classification, factor, offset.
    % Factor and offset default to 1 and 0, respectively.
    cat = [
        % SI base units (g is the unprefixed mass unit).
        entry("m",   L,                type.Base)                 % meter
        entry("s",   T,                type.Base)                 % second
        entry("g",   M,                type.Base)                 % gram
        entry("A",   current,          type.Base)                 % ampere
        entry("K",   K,                type.Base)                 % kelvin
        entry("mol", one,              type.Base, NA)             % mole
        entry("cd",  I,                type.Base)                 % candela

        % SI derived units (all 22 named units).
        entry("rad", R,                type.Derived)              % radian
        entry("sr",  solidAngle,       type.Derived)              % steradian
        entry("Hz",  frequency,        type.Derived)              % hertz
        entry("N",   force,            type.Derived, kg)          % newton
        entry("Pa",  pressure,         type.Derived, kg)          % pascal
        entry("J",   energy,           type.Derived, kg)          % joule
        entry("W",   power,            type.Derived, kg)          % watt
        entry("C",   Q,                type.Derived)              % coulomb
        entry("V",   voltage,          type.Derived, kg)          % volt
        entry("F",   Q/voltage,        type.Derived, 1/kg)        % farad
        entry("Ω",   resistance,       type.Derived, kg)          % ohm
        entry("S",   one/resistance,   type.Derived, 1/kg)        % siemens
        entry("Wb",  magneticFlux,     type.Derived, kg)          % weber
        entry("T",   magneticField,    type.Derived, kg)          % tesla
        entry("H",   magneticFlux/current, type.Derived, kg)      % henry
        entry("°C",  K,                type.Derived, 1, 273.15)   % degree Celsius
        entry("lm",  luminousFlux,     type.Derived)              % lumen
        entry("lx",  luminousFlux/area,type.Derived)              % lux
        entry("Bq",  frequency,        type.Derived)              % becquerel
        entry("Gy",  dose,             type.Derived)              % gray
        entry("Sv",  dose,             type.Derived)              % sievert
        entry("kat", frequency,        type.Derived, NA)          % katal

        % Unit one and alternative SI symbols (UCUM ASCII).
        entry("1",   one,              type.Derived)
        entry("Ohm", resistance,       type.Derived, kg)
        entry("Cel", K,                type.Derived, 1, 273.15)

        % SI-related non-SI units.
        entry("min", T,                type.Related, 60)         % minute
        entry("h",   T,                type.Related, 3600)       % hour
        entry("d",   T,                type.Related, 86400)      % day
        entry("°",   R,                type.Related, degree)     % degree
        entry("′",   R,                type.Related, degree/60)  % arcminute
        entry("″",   R,                type.Related, degree/3600)% arcsecond
        entry("deg", R,                type.Related, degree)
        entry("arcmin", R,             type.Related, degree/60)
        entry("arcsec", R,             type.Related, degree/3600)
        entry("ha",  area,             type.Related, 1e4)        % hectare
        entry("L",   volume,           type.Related, 1e-3)       % liter
        entry("l",   volume,           type.Related, 1e-3)
        entry("t",   M,                type.Related, 1e6)        % metric ton
        entry("Da",  M,                type.Related, Da)         % dalton
        entry("u",   M,                type.Related, Da)         % unified atomic mass unit
        entry("au",  L,                type.Related, 149597870700)% astronomical unit
        entry("eV",  energy,           type.Related, e*kg)       % electronvolt

        % Additional linear units listed in the 2026 SI Brochure.
        entry("a",   area,             type.Other, 100)           % are (not year)
        entry("barn",area,             type.Other, 1e-28)         % barn (b reserved for bit)
        entry("Å",   L,                type.Other, 1e-10)         % angstrom
        entry("Angstrom",L,            type.Other, 1e-10)         % ASCII alias
        entry("Gal", acceleration,     type.Other, 1e-2)          % gal
        entry("bar", pressure,         type.Other, 1e5*kg)        % bar
        entry("nmi", L,                type.Other, 1852)          % nautical mile
        entry("kn",  velocity,         type.Other, 1852/3600)     % knot
        entry("var", power,            type.Other, kg)            % reactive power

        % Selected laboratory, optics and engineering units.
        entry("°F",  K,                type.Other, 5/9, 273.15-32*5/9) % degree Fahrenheit
        entry("degF",K,                type.Other, 5/9, 273.15-32*5/9) % ASCII alias
        entry("in",  L,                type.Other, 0.0254)        % international inch
        entry("ft",  L,                type.Other, 0.3048)        % international foot
        entry("atm", pressure,         type.Other, 101325*kg)     % standard atmosphere
        entry("Torr",pressure,         type.Other, 101325*kg/760) % torr
        entry("mmHg",pressure,         type.Other, 133.322387415*kg)% conventional mm Hg
        entry("cmH2O",pressure,        type.Other, 98.0665*kg)    % conventional cm H2O
        entry("M",   concentration,    type.Other, NA*1e3)        % molar (mol/L)
        entry("Osm", one,              type.Other, NA)            % osmole
        entry("D",   one/L,            type.Other)                % diopter
        entry("rev", R,                type.Other, 2*pi)          % revolution
        entry("rpm", R/T,              type.Other, 2*pi/60)       % revolutions/minute
        entry("G",   magneticField,    type.Other, 1e-4*kg)       % gauss
        entry("dyn", force,            type.Other, 1e-5*kg)       % dyne
        entry("erg", energy,           type.Other, 1e-7*kg)       % erg
        entry("P",   pressure*T,       type.Other, 0.1*kg)        % poise
        entry("St",  area/T,           type.Other, 1e-4)          % stokes

        % Logarithmic units (representation only).
        opaque("dB",  one,             type.Related)            % decibel
        opaque("Np",  one,             type.Related)            % neper

        % Ratios and counts.
        entry("%",   one,              type.Other, 1e-2)          % percent
        entry("‰",   one,              type.Other, 1e-3)          % per mille
        entry("permille",one,          type.Other, 1e-3)          % ASCII alias
        entry("ppm", one,              type.Other, 1e-6)          % parts per million
        entry("px",  one,              type.Other)                % pixel count
        entry("b",   one,              type.Other)                % bit
        entry("B",   one,              type.Other, 8)             % byte (8 bits)
        entry("bit", one,              type.Other)                % bit
        entry("byte",one,              type.Other, 8)             % byte
    ];

end

function res = entry(name,dim,si,factor,offset)
    %ENTRY   Construct an unprefixed term with an identity or affine governor.
    %   Select identity when factor=1 and offset=0; otherwise use affine.
    arguments
        name (1,1) string
        dim (1,1) ana.units.dimension
        si (1,1) ana.units.si.type
        factor (1,1) double = 1
        offset (1,1) double = 0
    end

    if factor == 1 && offset == 0
        governor = ana.units.governor(SI=si);
    else
        governor = ana.units.governors.affine(factor,offset,SI=si);
    end
    res = ana.units.term(Name=name,Dimension=dim,Governor=governor);
end
function res = opaque(name,dim,si)
    %OPAQUE   Define a recognized unit without numerical conversion.
    res = ana.units.term(Name=name,Dimension=dim, ...
        Governor=ana.units.governors.opaque(SI=si));
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
