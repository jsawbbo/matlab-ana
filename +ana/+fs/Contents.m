% File-system tools.
%
% Paths
%   path             - Represent a hierarchical path independently of the
%                      operating system.
%   <a href="matlab:help ana.fs.path.separator">path.separator</a>   - Canonical path separator ('/').
%   pwd              - Return the current working directory as an ana.fs.path.
%   canonicalize     - Normalize separators in path text.
%
% Search and storage
%   find             - Find files matching a regular expression in a directory.
%   searchpath       - Search locations in order for a file or directory.
%   category         - Classify storage locations by availability and access.
%   cache            - Cache files and metadata.
%
% Aliases
%   alias            - Refer to storage locations by name across systems.
%   <a href="matlab:help ana.fs.alias.expand">alias.expand</a>     - Expand an alias into candidate paths.
%   <a href="matlab:help ana.fs.alias.locate">alias.locate</a>     - Return the first existing candidate path or [].
%   <a href="matlab:help ana.fs.alias.collapse">alias.collapse</a>   - Replace a matching path prefix with an alias.
%
% An empty path, ana.fs.path(), has no components. Use ana.fs.path(".")
% for the current working directory. On Unix-like systems (Linux, macOS),
% ana.fs.path("/") represents the file-system root. On Windows, use a
% drive root, e.g. ana.fs.path("C:/"). ANA uses "/" as its canonical
% separator on all operating systems.
%
% Use parentheses to select search locations. For example,
%
%   sp = ana.fs.searchpath("data", "backup");
%   first = sp(1);              % One path.
%   reversed = sp([2 1]);       % A search path with reversed precedence.
%   file = sp.find("notes.txt");
%
% An alias can identify a single location or an ordered search path.
% For example, to find a file under the configured storage locations:
%
%   p = ana.fs.path("{storage}/data/example.tif");
%   file = ana.fs.alias.locate(p);
%
% 
