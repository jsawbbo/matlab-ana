function data = load(filename)
    %ana.file.ini.load     Load a UTF-8 INI file.
    %
    % See also: ana.file.ini.parse

    arguments
        filename (1, :)
    end

    filename = string(ana.fs.path(filename));
    data = ana.file.ini.parse(fileread(filename, Encoding="UTF-8"));
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
