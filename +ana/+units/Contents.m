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
%   UNIT.BASIS constructs the unscaled unit product in the ANA basis
%   (m, s, g, rad, K, C, cd), even for units that cannot be converted.
%   UNIT.AS determines the combined source-to-target scale and offset;
%   QUANTITY.AS combines the unit scale with its shared decimal exponent
%   before scaling the mantissas, then applies the target-scaled offset.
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
%   Quantity input accepts a scalar or parenthesized rectangular numeric array
%   with an optional shared base-10 exponent and unit. For example:
%       1.5×10⁸ m                 1.5e8 m
%       (1 2; 3 4)×10⁻⁹ m         (1 2; 3 4)e-9 m
%   Both forms store the mantissa(s) and the shared exponent separately.
%   Individual entries inside parentheses may also use scientific notation;
%   those exponents are incorporated into their double mantissas.
%   ASCII output uses e notation, Unicode uses ×10 with superscript digits,
%   and HTML uses ×10 with an HTML superscript for the shared exponent.
%   A scalar needing e notation within its mantissa is parenthesized so the
%   mantissa and shared exponent round-trip independently. Square brackets
%   are accepted on input but not emitted on output. Unicode output
%   separates the number and unit by U+202F, ASCII uses an ordinary space.
%   No MATLAB expressions are evaluated. N-D numerical arrays can be stored,
%   converted, operated on and displayed but have no quantity text syntax.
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
% Arithmetic
%   UNIT implements symbolic multiplication, division and rational powers.
%   Unit equality compares reduced symbolic expressions, while dimensional
%   compatibility is independent of symbol spelling and scale.
%   QUANTITY stores a real double array (Value), a common integer base-10
%   exponent (Exponent, default zero), and one Unit. DOUBLE returns the
%   numerical array Value * 10^Exponent in Unit, without converting units.
%   AS explicitly selects a new unit and optionally its Exponent (default
%   zero), combining the unit and quantity scales before multiplying.
%   For a new exponent alone, use the original unit as the target.
%
%   Addition, subtraction and comparisons implicitly convert compatible
%   units. The right operand is converted to the left operand's linear unit
%   and exponent. Sums and differences retain the left exponent; products
%   add exponents and quotients subtract them. Rational powers multiply
%   the exponent, applying any fractional residual to the mantissas.
%   Products and quotients combine units without forcing them to the basis;
%   * / \ ^ follow MATLAB matrix semantics, and .* ./ .\ .^ are element-wise.
%   A power has one rational, dimensionless exponent. Plain numeric operands
%   are dimensionless quantities. Comparisons return logical arrays.
%
%   An offset is convertible only for a standalone term at exponent one.
%   Arithmetic first expresses offset readings in the basis (e.g. kelvin);
%   addition then returns the left operand's original unit, subtraction
%   returns a difference in the left operand's linear unit, and products,
%   quotients, powers and unary negation use the resulting linear units.
%   Unary plus preserves the original quantity. No distinct temperature
%   interval type or additional absolute-temperature rules are imposed.
%
%   Arithmetic uses ordinary double precision. Cancellation, overflow,
%   underflow and rounding can occur; exact comparisons across unit scales
%   may depend on operand order. Use appropriate scaling or extract numeric
%   arrays explicitly for precision-sensitive or large calculations.
%
% Examples
%   import ana.units.*
%   q = quantity("1.5×10⁸ mm");
%   q.as("m",Exponent=5)  % Value=1.5, Exponent=5
%   double(q.as("m"))     % 150000
%   quantity("(1 2; 3 4)e-9 m")
%   quantity("1°C").as("K").as("°F")
%   quantity(1,"m") + quantity(20,"cm")
%   unit("N").basis()
%   unit.compatible(unit("N*m"),unit("J"))   % true
%   unit("dB").iscompatible()               % false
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
%   unit             - Compound unit, basis, conversion and symbolic arithmetic.
%   quantity         - Numerical array with a common unit, conversion and operators.
%
% TODO:
%   - Extend numerical conversion to specialized governors.
%   - Define annotation syntax and unit-specific restrictions.
%   - Integrate governor-specific syntactic checks.
%   - Decide whether separate UCUM interchange support is useful.
%   - Extend unit tests as functionality is added.
%
% Status
%   Elementary term parsing, formatting, dimensional arithmetic and
%   individual governor transformations are implemented, as are compound
%   unit parsing, formatting and symbolic arithmetic. Quantities support
%   numeric arrays, scalar/2-D text, shared base-10 scaling, multiplicative
%   and affine conversion, arithmetic and comparisons. Annotation parsing,
%   governor-specific syntactic checks and specialized nonlinear
%   transformations are pending.
%
% References:
%   SI (primary):
%   https://www.bipm.org/en/publications/si-brochure
%   https://doi.org/10.59161/AUEZ1291 (SI Brochure, 9th edition, revised June 2026)
%   UCUM (informative):
%   https://ucum.org/ucum
