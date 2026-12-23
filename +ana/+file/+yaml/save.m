function save(filename,data,options)
    %ana.file.yaml.save     Save a YAML file.
    %
    % Indentation sets the number of spaces per block level (default 2).
    %
    % See also: ana.file.yaml.dump
    %
    
    arguments
        filename (1, :) 
        data
        options.Style {mustBeMember(options.Style, ["flow", "block", "auto"])} = ana.default.YAMLStyle
        options.Indentation (1,1) double {mustBeMember(options.Indentation, 2:9)} = ana.default.Indentation
    end
    
    filename = ana.fs.path(filename);
    yamlString = ana.file.yaml.dump(data, Style=options.Style, Indentation=options.Indentation);

    folder = fileparts(filename);
    if strlength(folder) > 1 && ~isfolder(folder)
        mkdir(folder);
    end
    
    if filename.isabsolute()
        [fid, msg] = fopen(string(filename), "wt"); % (avoids ana.session)
    else
        [fid, msg] = fopen(+filename, "wt");
    end
    if fid == -1
        error("ANA:runtime", msg)
    end
    fprintf(fid, "%s", yamlString);
    fclose(fid);
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% Copyright (c) 2022 Martin Koch
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Martin Koch
%   Jürgen "George" Sawinski
%
% Originally licensed under MIT License, see accompanying file in this folder.
