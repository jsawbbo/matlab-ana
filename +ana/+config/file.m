classdef file < ana.config.node.dict & ana.config.hierarchy
    %ana.config.file      Persistent configuration dictionary.
    %
    %   A configuration file is a dictionary node participating in the
    %   configuration hierarchy. Its dictionary operations are inherited
    %   from ana.config.node.dict. Use dump() to serialize the contents
    %   alone, and save() to write the associated YAML file.
    %
    %   The navigation index and the physical filename are independent.
    %   Absolute indices normally select canonical objects in the global
    %   configuration hierarchy. Independently constructed objects do not
    %   share instances merely because their filenames are identical.
    %
    %   Files contain a flat dictionary. Registered schemes are identified
    %   by a scheme URN and version in the file header.
    %
    %   Note: External modifications to configuration files are not
    %   detected automatically. Once loaded, a configuration remains
    %   in memory until explicitly removed from the hierarchy or the
    %   ANA session is terminated.
    %
    % See also: ana.config.hierarchy, ana.config.node.dict, ana.config.scheme

    %% PROPERTIES
    properties (SetAccess=protected)
        PrivateFilename_ ana.fs.path = ana.fs.path()   % Resolved filename.
    end

    properties (Access=private)
        Version_ = []
    end

    %% INTERNAL
    methods (Access=protected)
        function save_(obj,wr,options)
            %SAVE_  Write the file envelope and inherited dictionary contents.
            %
            arguments
                obj ana.config.file
                wr (1,1) ana.io.writer
                options.Comment (1,1) logical = true
            end

            sch = obj.PrivateScheme_;
            if ~isempty(sch) && ~isempty(sch.Identity)
                header = struct(...
                    scheme = "urn:ana:scheme#" + sch.Identity, ...
                    version = sch.version);
                wr.put("%s", ana.file.yaml.dump(header,Style="block"));
                wr.ensureln();
                wr.put("\n");

                % comment
                if options.Comment
                    sch.describe(wr,Format="text",Detail=true,Prefix="# ");
                    wr.ensureln();
                end

                if isempty(fieldnames(obj))
                    return
                end
            end
            serialize_(obj,wr,Comment=options.Comment);
            wr.ensureln();
        end
    end

    %% PUBLIC
    methods
        function obj = file(identity,options)
            %FILE   Open a configuration file or initialize its defaults.
            %
            %   file(identity) and file(Scheme=identity) select a scheme.
            %   file(File=filename) reads a scheme designation from the file,
            %   if present. Otherwise it opens an untyped dictionary.
            %   An explicit filename cannot override an indexed scheme.
            %   Hierarchy=false is used internally for lazy construction.
            arguments
                identity = []
                options.File = []
                options.Parent = []
                options.Scheme = []
                options.Hierarchy (1,1) logical = true
            end

            sch = options.Scheme;
            if ~isempty(identity)
                if ~isempty(sch)
                    error("ANA:Config:InvalidFileScheme", "Specify either identity or Scheme, not both.")
                end
                sch = identity;
            end
            if ~isempty(sch)
                if ischar(sch) || isstring(sch)
                    sch = ana.config.scheme.load(sch);
                else
                    sch = ana.config.scheme(sch);
                end
            end

            filename = ana.fs.path(options.File);
            explicit = ~isempty(filename);
            if ~isempty(sch) && explicit && ~isempty(sch.index())
                error("ANA:Config:InvalidFileScheme", "An explicit filename cannot override an indexed scheme.")
            end
            if ~isempty(sch) && isempty(filename)
                settings = sch.config();
                if isfield(settings,'file')
                    filename = ana.fs.path(settings.file);
                elseif ~isempty(sch.index())
                    path = sch.index();
                    if path.isabsolute()
                        path = path(2:end);
                    end
                    filename = ana.os.paths('configdir') / (path + ".yml");
                end
            end

            data = [];
            if ~isempty(filename)
                if isequal(filename.alias(),"config")
                    aliases = struct('config',ana.os.paths('configdir'));
                    resolved = filename.resolve(MustExist=false,Aliases=aliases);
                else
                    resolved = filename.resolve(MustExist=false);
                end
                if isempty(resolved) || isfolder(resolved)
                    error("ANA:Config:UnresolvedFilename", ...
                        "Could not resolve configuration filename '%s'.", string(filename))
                end
                filename = resolved;
                if isfile(filename)
                    data = ana.file.yaml.load(filename);
                    if ~ana.type.dict.iscompatible(data)
                        error("ANA:Config:InvalidFileFormat", "Configuration file '%s' must contain a YAML mapping.", string(filename))
                    end
                    if isfield(data,'scheme')
                        urn = ana.type.urn(data.scheme);
                        if urn.NID ~= "ana" || urn.NSS ~= "scheme" || isempty(urn.Fragment)
                            error("ANA:Config:InvalidFileFormat", "Invalid configuration scheme designation.")
                        end
                        if isempty(sch)
                            sch = ana.config.scheme.load(urn.Fragment);
                        elseif ~strcmp(sch.Identity,urn.Fragment)
                            error("ANA:Config:InvalidFileScheme", "Stored and supplied scheme identities differ.")
                        end
                        if ~isfield(data,'version') || ~strcmp(string(sch.version()),string(data.version))
                            error("ANA:Config:Version", "Missing or incompatible scheme version.")
                        end
                        data = rmfield(data,["scheme","version"]);
                    end
                end
            end

            if ~isempty(sch) && (~strcmp(sch.kind(),'config') || ~strcmp(sch.type(),'dict'))
                error("ANA:Config:InvalidFileScheme", "A configuration file requires a dictionary configuration scheme.")
            end

            obj@ana.config.node.dict();
            obj@ana.config.hierarchy([],Parent=options.Parent,Scheme=sch,Hierarchy=options.Hierarchy);
            % Explicit file discovery is independent of the session.
            if explicit
                obj.PrivateIndex_ = ana.fs.path();
            end
            if obj.PrivateIndex_ == "/"
                error("ANA:Config:InvalidIndex", "A configuration file cannot represent the global root.")
            end
            [obj,foreign] = instance(obj,options.Hierarchy && ~explicit);
            if foreign
                return
            end
            obj.PrivateFilename_ = filename;
            if ~isempty(sch) && isfield(sch.Scheme,'version')
                obj.Version_ = sch.version();
            end
            reset(obj);
            if ~isempty(data)
                set(obj,data);
            end
        end

        function res = filename(obj)
            %FILENAME   Return the resolved filename (empty path if none).
            arguments
                obj ana.config.file
            end
            res = obj.PrivateFilename_;
        end

        function save(obj,options)
            %SAVE   Save the configuration to its associated YAML file.
            %
            %   Force=true permits creating a new file even when required
            %   entries are missing. Existing files are backed up to .bak.
            %   Comment=false omits scheme-derived comments from the file.
            %   dump() remains independent of the file envelope.
            %
            arguments
                obj ana.config.file
                options.Force (1,1) logical = false
                options.Comment (1,1) logical = true
            end

            if isempty(obj.PrivateFilename_)
                error("ANA:Config:MissingFilename", ...
                    "No filename is associated with this configuration.")
            end
            filename = string(obj.PrivateFilename_);
            if ~isfile(filename) && ~options.Force
                [complete,missing] = iscomplete(obj);
                if ~complete
                    msg = "Required fields in the configuration are missing:" + newline;
                    for k = 1:numel(missing)
                        msg = msg + sprintf("- %s\n",missing{k});
                    end
                    warning("ANA:Config:Incomplete", "%s", msg + "File not saved.");
                    return
                end
            end

            % Serialize before touching the destination file.
            wr = ana.io.writer(Indentation=ana.default.Indentation);
            save_(obj,wr,Comment=options.Comment);
            content = string(wr);

            folder = fileparts(filename);
            if ~isfolder(folder)
                [created,message] = mkdir(folder);
                if ~created
                    error("ANA:Config:DirectoryCreationFailed", ...
                        "Could not create '%s': %s",folder,message)
                end
            end

            % Write in the destination directory before replacing the file.
            temporary = string(tempname(folder));
            cleanup = onCleanup(@() ana.config.file.removeTemporary_(temporary)); %#ok<NASGU>
            [fd,message] = fopen(temporary,'w','n','UTF-8');
            if fd < 0
                error("ANA:Config:FileOpenFailed", ...
                    "Could not open '%s': %s",temporary,message)
            end
            try
                fprintf(fd,'%s',content);
                [message,err] = ferror(fd);
            catch me
                fclose(fd);
                rethrow(me)
            end
            status = fclose(fd);
            if err ~= 0 || status ~= 0
                error("ANA:Config:FileWriteFailed", ...
                    "Could not write '%s': %s",temporary,message)
            end

            if isfile(filename)
                [ok,message] = copyfile(filename,filename + ".bak",'f');
                if ~ok
                    error("ANA:Config:BackupFailed", ...
                        "Could not back up '%s': %s",filename,message)
                end
            end
            [ok,message] = movefile(temporary,filename,'f');
            if ~ok
                error("ANA:Config:FileWriteFailed", ...
                    "Could not replace '%s': %s",filename,message)
            end
        end
    end

    methods (Static, Access=private)
        function removeTemporary_(filename)
            if isfile(filename)
                delete(filename);
            end
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
