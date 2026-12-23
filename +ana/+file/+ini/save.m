function save(filename, data)
    %ana.file.ini.save     Save a mapping as a UTF-8 INI file.
    %
    % See also: ana.file.ini.dump

    arguments
        filename (1, :)
        data
    end

    bytes = unicode2native(char(ana.file.ini.dump(data)), "UTF-8");
    filename = string(ana.fs.path(filename));
    [fid, msg] = fopen(filename, "wb");
    if fid == -1
        error("ANA:ini:OpenFailed", "%s", msg);
    end
    cleanup = onCleanup(@() fclose(fid));
    if fwrite(fid, bytes, "uint8") ~= numel(bytes)
        error("ANA:ini:WriteFailed", "Could not write '%s'.", filename);
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
