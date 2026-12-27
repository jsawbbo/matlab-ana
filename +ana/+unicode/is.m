function res = is(str)
    %ana.unicode.is     Check which characters in a string are unicode characters.
    %
    %   FIXME
    %
    res = double(char(str)) > 127;
end
