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
% Architecture
%   Representation of experimental metadata is the primary purpose of
%   this package; numerical conversion and arithmetic are separate concerns.
%   A term describes an elementary unit expression (symbol, prefix and
%   rational exponent), its underlying dimension and its governor.
%   Dimensions are represented by seven rational exponents in the ANA
%   conversion basis, independently of SI classification.
%
%   A governor provides numerical transformations for an unprefixed,
%   unexponentiated unit. FORWARD converts to the ANA basis; INVERSE
%   converts back. SI classification is informative. Compatibility with
%   ANA arithmetic is a separate concern.
%   The default governor implements identity, affine implements scaling
%   and displacement, and opaque represents units whose conversion is
%   unavailable (e.g. dB and Np). UNIT.ISCOMPATIBLE checks numerical
%   convertibility independently of UNIT.COMPATIBLE (equal dimensions).
%   UNIT.AS combines governor and prefix scales and offsets before applying
%   the conversion in QUANTITY.AS.
%
%   TERM.CATALOG initializes and caches the unit vocabulary defined in
%   private/anaUnits.m. The private/anaSupplement.m hook can replace
%   entries with specialized implementations before lookup indexes are
%   generated. No supplements are currently installed.
%
% Notation and serialization
%   Unicode    m², s⁻¹, √Hz, m^(2/3)
%   ASCII      m^2, s^-1, Hz^(1/2), m^(2/3)
%   Compound output uses '*' (ASCII) or '·' (Unicode/HTML). Parsing also
%   accepts ⋅, ×, whitespace, division and parenthesized groups. Operators
%   associate left to right; group compound denominators explicitly.
%   Fraction=true optionally formats negative powers as a denominator.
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
%   dimension        - Dimensional exponents in the UCUM-inspired basis.
%   prefix           - Decimal and binary unit prefixes.
%   term             - Elementary unit with optional prefix and rational exponent.
%   term.catalog     - Catalog of SI and selected non-SI unit terms.
%   governor         - Identity transformation and governor interface.
%   governors.affine - Affine numerical transformation.
%   governors.opaque - Representation without numerical conversion.
%   si.type          - Informative classification relative to SI.
%   unit             - Compound physical unit and symbolic arithmetic.
%   quantity         - Numerical array with one common unit.
%
% TODO:
%   - Extend numerical conversion to specialized governors.
%   - Define annotation syntax (braces) and unit-specific restrictions.
%   - Integrate governor-specific syntactic checks.
%   - Implement specialized conversions where required.
%   - Decide whether separate UCUM interchange support is useful.
%   - Extend unit tests as functionality is added.
%
% Status
%   Elementary term parsing, formatting, dimensional arithmetic and
%   individual governor transformations are implemented, as are compound
%   unit parsing, formatting and symbolic arithmetic. Quantities support
%   numeric arrays, scalar/2-D text and multiplicative and affine conversion.
%   Nonzero offsets are permitted only on standalone terms at exponent one
%   for numerical conversion. Annotation parsing is pending.
%
% References:
%   SI (primary):
%   https://www.bipm.org/en/publications/si-brochure
%   https://doi.org/10.59161/AUEZ1291 (SI Brochure, 9th edition, revised June 2026)
%   UCUM (informative):
%   https://ucum.org/ucum
