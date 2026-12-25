function res = superscript(value)
    %ana.unicode.superscript    Convert a value to Unicode superscript.
    %
    %   RES = ana.unicode.superscript(VALUE) converts an integer or
    %   string to its Unicode superscript representation.
    %
    %   Greek letters are specified using backslash-prefixed names
    %   (e.g. "\alpha"). An escape sequence may be explicitly
    %   terminated by "{}".
    %
    %   An error is raised if a character or escape sequence has no
    %   supported Unicode superscript representation.
    %
    %   Examples:
    %       ana.unicode.superscript(-12)          % "⁻¹²"
    %       ana.unicode.superscript("n+1")        % "ⁿ⁺¹"
    %       ana.unicode.superscript("\alpha{}n")  % "ᵅⁿ"
    %
    %   See also ana.unicode.symbol.superscript

    if isnumeric(value)
        mustBeScalarOrEmpty(value)
        mustBeReal(value)
        mustBeFinite(value)
        mustBeInteger(value)
    end

    value = string(value); 
    mustBeScalarOrEmpty(value)

    res = "";

    superscript = ana.unicode.symbol.superscript;

    len = strlength(value);
    pos = 1;

    while pos <= len
        c = char(extract(value,pos));
        if (c >= '0') && (c <= '9')
            s = superscript.digit(double(c) - double('0'));
        elseif isfield(superscript, c)
            s = superscript.(c);
        else
            switch (c)
                case '-'
                    s = superscript.minus;
                case '+'
                    s = superscript.plus;
                case '='
                    s = superscript.equal;
                case '('
                    s = superscript.lparen;
                case ')'
                    s = superscript.rparen;
                case '{'
                    assert(extract(value,pos+1) == "}", ...
                        "ANA:Unicode:InvalidCharacter", ...
                        "Expected closing brace at position %d.", pos+1)
                    pos = pos + 2;
                    continue
                case '\'
                    idx = regexp(extractAfter(value,pos), '[^a-z]', 'once');
                    if isempty(idx)
                        idx = strlength(value) + 1;
                    else
                        idx = pos + idx;
                    end

                    if idx == pos + 1
                        error("ANA:Unicode:InvalidCharacter", ...
                            "Expected escape sequence at position %d.", pos);
                    end

                    token = extractBetween(value, pos+1, idx-1);

                    if isfield(superscript, token)
                        s = superscript.(token);
                    else
                        error("ANA:Unicode:UnsupportedCharacter", ...
                            "No Unicode superscript representation exists for '\\%s'.", token);
                    end

                    pos = idx - 1;
                otherwise
                    error("ANA:Unicode:UnsupportedCharacter", ...
                        "No Unicode superscript representation exists for '%s'.", c);
            end
        end

        res = res + s;
        pos = pos + 1;
    end
end