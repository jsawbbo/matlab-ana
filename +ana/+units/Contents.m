% Physical quantities and units.
%
% Design
%   ANA uses conventional scientific notation that is both human-readable
%   and machine-parsable. The notation used for serialization is also
%   intended for direct use in configuration files and experimental metadata.
%
%   ANA is inspired by the Unified Code for Units of Measure (UCUM), in
%   particular its dimensional basis and conversion semantics. It is not
%   an implementation of the UCUM coding system. Unit symbols, prefix
%   precedence and exponent syntax may deliberately differ.
%
%   Unlike UCUM, ANA supports rational unit exponents, which occur in
%   scientific applications such as amplitude spectral density (V/√Hz)
%   and turbulence scaling. Term exponents are represented by
%   ana.type.rational, subject to its finite-precision limitations.
%
% Notation and serialization
%   Unicode    m², s⁻¹, √Hz, m^(2/3)
%   ASCII      m^2, s^-1, Hz^(1/2), m^(2/3)
%
%   Unicode and ASCII are the serialization formats. The design goal is
%   lossless round trips of unit semantics, not preservation of the original
%   spelling (aliases may denote the same unit). The default format is
%   ana.default.UnitStyle. HTML is intended for presentation only; LaTeX
%   is a possible future presentation format.
%
%   Symbols are case-sensitive. The longest matching unit suffix with a
%   recognized prefix takes precedence. ANA's ASCII notation is not UCUM:
%   for example, ANA writes m^2, whereas UCUM writes m2.
%
% Components
%   dimension  - Dimensional exponents in the UCUM-inspired basis.
%   prefix     - Decimal and binary unit prefixes.
%   term       - Elementary unit with optional prefix and rational exponent.
%   si.terms   - Catalog of SI and selected non-SI unit terms.
%   unit       - Compound physical unit (under development).
%   quantity   - Numerical value with a unit (under development).
%
% TODO:
%   - Implement compound-unit parsing, serialization and arithmetic.
%   - Implement quantities and operation-specific conversion constraints.
%   - Define unit-specific prefix restrictions.
%   - Decide whether separate UCUM interchange support is useful.
%   - Extend unit tests as functionality is added.
%
% See also: https://ucum.org/ucum
