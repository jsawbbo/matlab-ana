% Physical quantities and units.
%
% Design
%   ANA uses conventional scientific notation that is both human-readable
%   and machine-parsable. The notation used for serialization is also
%   intended for direct use in configuration files and experimental metadata.
%
%   The International System of Units (SI) is the primary reference for
%   unit definitions, symbols, prefixes and conversion factors. ANA also
%   supports selected non-SI units relevant to scientific applications.
%   ANA is not a strict implementation of SI notation: its serialization
%   syntax, dimensional basis and symbol aliases are implementation choices.
%
%   The Unified Code for Units of Measure (UCUM) is an informative
%   reference, particularly for the internal dimensional basis and
%   conversion semantics. ANA does not implement the UCUM coding system.
%
%   ANA supports rational unit exponents, which occur in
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
%   term.catalog - Catalog of SI and selected non-SI unit terms.
%   governor   - Unit-specific transformation and compatibility behavior.
%   unit       - Compound physical unit (under development).
%   quantity   - Numerical value with a unit (under development).
%
% TODO:
%   - Implement compound-unit parsing, serialization and arithmetic.
%   - Implement quantities and numerical conversion.
%   - Define unit-specific prefix restrictions.
%   - Decide whether separate UCUM interchange support is useful.
%   - Extend unit tests as functionality is added.
%
% References:
%   SI (primary):
%   https://www.bipm.org/en/publications/si-brochure
%   https://doi.org/10.59161/AUEZ1291 (SI Brochure, 9th edition, revised June 2026)
%   UCUM (informative):
%   https://ucum.org/ucum
