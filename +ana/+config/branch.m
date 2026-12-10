classdef branch < ana.config.hierarchy & ...
                  ana.concept.dot & matlab.mixin.Scalar
    %ana.config.branch      Organizational branch of a configuration tree.
    %
    %   Configurations in ANA are organized hierarchically. Branches
    %   provide the organizational structure of configurations, whereas
    %   nodes represent configuration data.
    %
    %   A branch associates unique navigation keys with subordinate
    %   branches or configuration files. Both are instances of
    %   ana.config.indexed and are identified by their navigation paths.
    %
    %   Individual children are accessed through dot indexing. Unlike
    %   assignment to configuration nodes, assignment to a branch
    %   associates an object rather than assigning configuration data.
    %
    %   Branches manage the association of their children, including
    %   their parent references. Removing a child from a branch does
    %   not modify the child's contents.
    %
    %   Branches may be constructed and manipulated independently of
    %   a scheme. Relative navigation paths allow independently
    %   organized configuration hierarchies, whereas absolute paths
    %   identify locations in the global configuration hierarchy.
    %
    %   The global configuration hierarchy is accessible through the
    %   Config property of ana.session.
    %
    %   Registered schemes extend the navigation interface by
    %   describing available branches and configuration files.
    %   Subordinate objects are instantiated on demand when accessed.
    %   Enumerating available children does not instantiate them.
    %
    % See also: ana.config.indexed, ana.config.file, ana.config.scheme,
    %           ana.config.node, ana.session

    %% PROPERTIES
    properties(SetAccess = protected)
        PrivateData_ = [];              % Representation of encapsulated data.
    end

    %% MATLAB
    methods(Hidden)
        % function disp(obj)
        %     wr = ana.io.writer(FileID=1,Indentation=ana.default.Indentation);
        %     wr.indent(1);
        %     obj.serialize_(wr,Comment=false);
        %     wr.putln();
        % end
        % 
        % function display(obj) %#ok<DISPLAY>
        %     ana.type.display(obj, inputname(1));
        % end
    end        

    %% INTERNAL
    methods (Hidden, Access=protected)
        function serialize_(obj, wr, options)
            %SAVE_ Emit the child nodes as a YAML mapping.
            arguments
                obj
                wr (1,1) ana.io.writer
                options.Comment (1,1) {mustBeNumericOrLogical} = true
            end

            % names = obj.fieldnames();
            % if isempty(names)
            %     if options.Level == 0
            %         fprintf(fd, "{}\n");
            %     else
            %         fprintf(fd, " {}");
            %     end
            %     return
            % end
            % 
            % for k = 1:numel(names)
            %     if k > 1 || options.Level > 0
            %         fprintf(fd, "\n");
            %     end
            %     indent_s = pad("", ana.default.Indentation*options.Level);
            %     fprintf(fd, "%s%s:", indent_s, ana.file.yaml.key2str(names{k}));
            %     child = doGet(obj, names{k});
            %     save_(child, fd, Level=options.Level+1, Comment=options.Comment);
            % end
            % if options.Level == 0
            %     fprintf(fd, "\n");
            % end
        end
    end

    %% PUBLIC
    methods
        function obj = branch(location, options)
            %BRANCH     Construct a branch from an index path or a branch scheme.
            %
            %   A scheme can be supplied as a struct or ana.config.scheme.
            %   Scheme= also accepts a registered scheme index. Parent=
            %   attaches the branch to its parent during construction.
            %
            arguments
                location = []
                options.Parent = []
                options.Scheme = []
            end

            obj.PrivateData_ = ana.type.dict();

            % if isstruct(location) || isa(location, 'ana.config.scheme')
            %     if ~isempty(options.Scheme)
            %         error("ANA:Config:InvalidBranchScheme", "Supply the branch scheme only once.")
            %     end
            %     options.Scheme = location;
            %     location = [];
            % end
            % 
            % if ~isempty(options.Scheme)
            %     sch = ana.config.scheme(options.Scheme);
            %     kind = sch.kind();
            %     if ~strcmp(kind, 'branch') && ~(isa(obj, 'ana.config.file') && strcmp(kind, 'config'))
            %         error("ANA:Config:InvalidBranchScheme", "Expected a scheme for this kind of branch.")
            %     end
            %     obj.PrivateScheme_ = sch;
            %     if strcmp(kind, 'config')
            %         obj.PrivateType_ = sch.type();
            %     end
            %     if isempty(location)
            %         doc = sch.Scheme;
            %         if isfield(doc, 'key')
            %             location = doc.key;
            %         elseif isfield(doc, 'index')
            %             location = doc.index;
            %         elseif ischar(options.Scheme) || isstring(options.Scheme)
            %             location = options.Scheme;
            %         end
            %     end
            % end
            % 
            % parts = ana.config.branch.indexParts(location);
            % if ~isempty(parts)
            %     obj.Index = parts(end);
            %     obj.IndexPrefix_ = parts(1:end-1);
            % end
            % 
            % if ~isempty(options.Parent)
            %     obj.attachTo(options.Parent);
            % end
        end

        function data = get(obj)
            %GET    Return the values of the branch's immediate children.
            %
            names = obj.fieldnames();
            if all(cellfun(@isvarname, names))
                data = struct();
            else
                data = ana.type.dict();
            end
            for k = 1:numel(names)
                child = doGet(obj, names{k});
                data.(names{k}) = child.get();
            end
        end

        function set(obj,name,child)
            %SET    Attach child by key.
            %
            % FIXME
            %
            arguments
                obj ana.config.branch
                name
                child
            end

            % FIXME

            obj.PrivateData_.(name) = child;
        end

        function [complete, missing] = iscomplete(obj, missing, key)
            %ISCOMPLETE     FIXME
            %
            arguments
                obj
                missing = {}
                key = {}
            end

            complete = true;
            names = obj.fieldnames();
            for k = 1:numel(names)
                child = doGet(obj, names{k});
                [childcomplete, missing] = child.iscomplete(missing, [key; names(k)]);
                if ~childcomplete
                    complete = false;
                    missing{end+1} = strjoin([key;names(k)],'.');
                end
            end
        end
    end

    %% DOT ACCESS
    methods(Access=protected)
        function value = doGet(obj, name)
            value = obj.PrivateData_.(name);
        end

        function tf = doHas(obj, name)
            tf = isfield(obj.PrivateData_, name);
        end

        function obj = doSet(obj, name, child)
            % chained dot assignment has already updated the child handle
            if isa(child, 'ana.config.node.base') && doHas(obj, name) && ...
                    isequal(doGet(obj, name) == child, true)
                return
            end
            attach(obj, name, child);
        end
    end

    methods
        function fields = fieldnames(obj)
            if obj.hasscheme()
                % FIXME
            end
            
            fields = fieldnames(obj.PrivateData_);
        end

        function obj = rmfield(obj, field)
            clear(obj,field);
        end
    end

end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
