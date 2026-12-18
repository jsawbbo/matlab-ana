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
    %   Named files use a YAML envelope with the navigation index, an
    %   optional scheme version and a mapping under the local key.
    %   Anonymous files normally use a flat mapping. If metadata is needed,
    %   their envelope stores the mapping under 'config contents'.
    %   Older named envelopes and flat mappings are accepted on loading.
    %   Stored indices are checked against supplied nonempty indices; they
    %   do not cause automatic scheme selection or hierarchy association.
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
        function load_(obj)
            %LOAD_  Read the file envelope and assign its dictionary contents.
            data = ana.file.yaml.load(obj.PrivateFilename_);
            if ~ana.type.dict.iscompatible(data)
                error("ANA:Config:InvalidFileFormat", ...
                    "Configuration file '%s' must contain a YAML mapping.", ...
                    string(obj.PrivateFilename_))
            end

            key = obj.key();
            if isfield(data, 'scheme')
                % check scheme
                urn = ana.type.urn(data.scheme);

                if urn.NID == "ana"
                    if urn.NSS ~= "scheme"
                        error("ANA:Config:InvalidFileFormat",...
                            "Configuration file '%s' has an invalid scheme urn.", ...
                            string(obj.PrivateFilename_))
                    end
    
                    % check index
                    index = urn.Fragment;
                    if ~isempty(obj.PrivateIndex_) && ~(obj.PrivateIndex_ == index)
                        error("ANA:Config:InvalidIndex", ...
                            "Configuration file '%s' has index '%s', expected '%s'.", ...
                            string(obj.PrivateFilename_), string(index), string(obj.PrivateIndex_))
                    end
    
                    % check version
                    if ~isfield(data, 'version')
                        error("ANA:Config:InvalidFileFormat", ...
                            "Configuration file '%s' must contain a scheme version.", ...
                            string(obj.PrivateFilename_))
                    end
                    obj.Version_ = data.version;

                    %TODO: check version
                else
                    error("ANA:Config:ForeignScheme", ...
                            "Configuration file '%s' was created with a foreign scheme.", ...
                            string(obj.PrivateFilename_))
                end

                % cleanup
                data = rmfield(data,["scheme","version"]);


                FIXME()

                % % The current scheme version takes precedence over a saved
                % % version. The stored index describes the envelope; it does
                % % not determine the object's navigation identity.
                % if isfield(data,'config version')
                %     if isempty(obj.Version_)
                %         obj.Version_ = data.('config version');
                %     end
                %     data = rmfield(data,'config version');
                % end
                % saved = ana.fs.path(data.('config index'));
                % data = rmfield(data,'config index');
                % if ~isempty(obj.PrivateIndex_) && ~(saved == obj.PrivateIndex_)
                %     error("ANA:Config:InvalidIndex", ...
                %         "Configuration file '%s' has index '%s', expected '%s'.", ...
                %         string(obj.PrivateFilename_), string(saved), string(obj.PrivateIndex_))
                % end
                % if isempty(saved)
                %     key = "config contents";
                % else
                %     key = string(saved(end));
                % end
                % if ~isfield(data,key) || ~isscalar(fieldnames(data)) || ...
                %         ~ana.type.dict.iscompatible(data.(key))
                %     error("ANA:Config:InvalidFileContents", ...
                %         "Configuration '%s' must contain a mapping under '%s'.", ...
                %         string(obj.PrivateFilename_), key)
                % end
                % data = data.(key);
            else
                FIXME()

                % Accept older named envelopes and flat mappings. Do not
                % remove a normal data field named 'version'.
                if strlength(key) > 0 && isfield(data,key) && ...
                        ana.type.dict.iscompatible(data.(key))
                    names = fieldnames(data);
                    if isfield(data,'version') && key ~= "version" && numel(names) == 2
                        if isempty(obj.Version_)
                            obj.Version_ = data.version;
                        end
                        data = data.(key);
                    elseif isscalar(names)
                        % Prefer the flat interpretation when the key is
                        % defined as data by the associated scheme.
                        if ~obj.hasscheme() || isempty(obj.PrivateScheme_.get(key))
                            data = data.(key);
                        end
                    end
                end
            end

            % Whole-mapping assignment replaces the defaults. Missing fields
            % in an existing file are not silently restored.
            set(obj,data);
        end

        function save_(obj,wr,options)
            %SAVE_  Write the file envelope and inherited dictionary contents.
            %
            arguments
                obj ana.config.file
                wr (1,1) ana.io.writer
                options.Comment (1,1) logical = true
            end

            FIXME()

            % key = obj.key();
            % envelope = strlength(key) > 0 || ~isempty(obj.Version_) || ...
            %     isfield(obj,'config index') || isfield(obj,'config version');
            % if envelope
            %     if strlength(key) == 0
            %         key = "config contents";
            %     elseif any(key == ["config index", "config version"])
            %         error("ANA:Config:InvalidIndex", ...
            %             "The navigation key '%s' is reserved for file metadata.", key)
            %     end
            %     if ~isempty(obj.Version_)
            %         header = ana.type.dict("config version", obj.Version_);
            %         wr.put("%s", ana.file.yaml.dump(header,Style="block"));
            %         wr.ensureln();
            %     end
            %     header = ana.type.dict("config index", string(obj.PrivateIndex_));
            %     wr.put("%s", ana.file.yaml.dump(header,Style="block"));
            %     wr.ensureln();
            %     wr.put("%s: ", ana.file.yaml.key2str(key));
            %     wr.indent(+1);
            %     serialize_(obj,wr,Comment=options.Comment);
            %     wr.indent(-1);
            % else
            %     serialize_(obj,wr,Comment=options.Comment);
            % end
            % wr.ensureln();
        end
    end

    %% PUBLIC
    methods
        function obj = file(index,options)
            %FILE   Open a configuration file or initialize its defaults.
            %
            % Syntax:
            %   obj = ana.config.file(index, Name=Value, ...)
            %   obj = ana.config.file(File=filename)
            %
            % Options:
            %   File        Physical filename. If omitted, use the scheme's
            %               config.file or derive the filename from the index.
            %   Parent      Parent reference; does not insert the object.
            %   Scheme      Explicit scheme association.
            %   Hierarchy   Resolve canonical instances (default: true).
            %
            %   When canonical lookup is enabled, an absolute index selects
            %   the global object, rather than opening an alternative file.
            %   File and Scheme are not applied to a returned canonical
            %   instance. Use Hierarchy=false for independent construction.
            %
            %   Without a filename, the object is an in-memory dictionary.
            %   A missing file leaves the scheme-defined defaults in place;
            %   an unresolved filename or invalid file is an error.
            %
            arguments
                index = []
                options.File = []
                options.Parent = []
                options.Scheme = []
                options.Hierarchy (1,1) logical = true
            end

            % Both inheritance paths initialize ana.config.common. Construct
            % the dictionary without a scheme first, then establish the actual
            % parent, scheme and navigation identity through hierarchy.
            sch = options.Scheme;
            if ~isempty(sch) && (ischar(sch) || isstring(sch))
                sch = ana.config.scheme.load(sch);
            end
            obj@ana.config.node.dict();
            obj@ana.config.hierarchy(ana.fs.path(index), ...
                Parent=options.Parent, Scheme=sch, ...
                Hierarchy=options.Hierarchy);

            [obj,foreign] = instance(obj,options.Hierarchy);
            if foreign
                return
            end

            if obj.PrivateIndex_ == "/"
                error("ANA:Config:InvalidIndex", ...
                    "A configuration file cannot represent the global root.")
            end

            sch = obj.PrivateScheme_;
            filename = ana.fs.path(options.File);
            if ~isempty(sch)
                if ~strcmp(sch.kind(),'config') || ~strcmp(sch.type(),'dict')
                    error("ANA:Config:InvalidFileScheme", ...
                        "A configuration file requires a dictionary configuration scheme.")
                end
                if isfield(sch.Scheme,'version')
                    obj.Version_ = sch.version();
                end
                if isempty(filename)
                    settings = sch.config();
                    if isfield(settings,'file')
                        filename = ana.fs.path(settings.file);
                    elseif ~isempty(obj.PrivateIndex_)
                        path = obj.PrivateIndex_;
                        if path.isabsolute()
                            path = path(2:end);
                        end
                        if ~isempty(path)
                            filename = ana.os.paths('configdir') / (path + ".yml");
                        end
                    end
                end
            end

            if ~isempty(filename)
                % The config alias must also work during session bootstrap.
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
                obj.PrivateFilename_ = resolved;
            end

            % Initialize scheme-defined nodes only for a newly created object.
            reset(obj);
            if ~isempty(obj.PrivateFilename_) && isfile(obj.PrivateFilename_)
                load_(obj);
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
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
