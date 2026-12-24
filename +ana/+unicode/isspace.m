function res = isspace(c)
    %ISSPACE    Identify Unicode whitespace characters.
    %
    %   RES = ana.unicode.isspace(C) returns a logical array identifying
    %   UTF-16 code units with the Unicode White_Space property. C is a
    %   character array or a scalar string. The shape of the character
    %   array is preserved; a scalar string is converted to char.
    %
    %   Zero-width space (U+200B) and BOM (U+FEFF) are not whitespace.
    %
    arguments
        c {mustBeText}
    end
    if isstring(c)
        mustBeScalarOrEmpty(c)
        c = char(c);
    end

    res = ismember(double(c), [ ...
        9:13, 32, 133, 160, 5760, ...
        8192:8202, 8232:8233, 8239, 8287, 12288]);
end
