function s = canonicalize(s)
    %ana.fs.canonicalize       Normalize path separators in text.
    %
    % Replace each consecutive sequence of forward or backward slashes
    % with a single forward slash, ANA's canonical path separator.
    %
    % This is a textual operation. It does not resolve aliases, relative
    % components or symbolic links, or check whether a location exists.
    % Leading double separators of network share paths are also collapsed.
    %
    % See also: ana.fs.path

    s = regexprep(s, '[\\/]+', '/');
end
