% ana.unicode
%
% Unicode character representation and classification.
%
%   symbol   - Common Unicode symbols and typographical characters.
%   isspace  - Identify characters with the Unicode White_Space property.
%
% Typical usage:
%
%   import ana.unicode.*
%
%   % Physical quantities with a narrow non-breaking space.
%   fprintf("%g%s%sm\n", 1.0, symbol.space.narrownonbreaking, ...
%       symbol.microsign)
%
%   % Compound units: kg m s^-2, with thin spaces and superscripts.
%   unit = strjoin(["kg", "m", "s" + symbol.superscript.minus + ...
%       symbol.superscript.digit(2)], symbol.space.thin);
%
%   % Chemical formula: H2O, with a subscript.
%   formula = "H" + symbol.subscript.digit(2) + "O";
%
%   % Scientific notation: 1 times 10^-3.
%   number = "1" + symbol.times + "10" + ...
%       symbol.superscript.minus + symbol.superscript.digit(3);
%
%   % Unicode whitespace, including typographical spaces.
%   ana.unicode.isspace("a" + symbol.space.thin + "b")
%   % returns [false true false]
%
% The digit functions accept numeric values from 0 to 9, rather than
% MATLAB array indices. They also accept arrays of digits.
%
% Use the qualified name ana.unicode.isspace to distinguish this
% function from MATLAB's own isspace.
