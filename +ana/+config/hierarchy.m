classdef (Abstract) hierarchy < ana.config.common
    %ana.config.hierarchy       Base class for hierarchical configuration objects.
    %
    %   Branches and configuration files participate in the configuration
    %   hierarchy. Each object is identified by its navigation index,
    %   represented by an ana.fs.path instance. The index identifies a
    %   location in the configuration hierarchy, not in the filesystem.
    %
    %   Absolute indices identify locations in the global configuration
    %   hierarchy (ana.session.Config). The index "/" identifies its root.
    %   Relative indices, including the empty index, allow independent
    %   configuration hierarchies to be constructed.
    %
    %   Unless explicitly supplied, the scheme for a non-root absolute
    %   index is obtained from the scheme registry. No automatic scheme
    %   lookup is performed for relative indices.
    %
    %   By default, construction at an absolute index is intended to
    %   return the canonical object in the global hierarchy, creating it
    %   on demand if necessary. Derived constructors implement this
    %   behavior by calling instance() after superclass construction.
    %
    %   Explicit scheme association and suppression of automatic hierarchy
    %   lookup are supported for programmatic use. These mechanisms bypass
    %   parts of the normal discovery process; the caller is responsible
    %   for the consistency of the supplied arguments and associations.
    %   In particular, supplying a scheme does not invoke scheme linting.
    %
    % See also: ana.config.common, ana.config.branch, ana.config.file,
    %           ana.config.scheme, ana.session, ana.fs.path

    %% PROPERTIES
    properties(SetAccess = protected)
        PrivateIndex_ ana.fs.path = ana.fs.path()   % Navigational path.
    end

    %% INTERNAL
    methods (Access=protected)
        function [obj,foreign] = instance(obj,enabled)
            %INSTANCE   Resolve the canonical object in the global hierarchy.
            %
            %   [obj,foreign] = instance(obj,enabled)
            %
            %   For an absolute index, if enabled, traverse the global
            %   configuration hierarchy and retrieve the corresponding
            %   object. Navigation may trigger lazy instantiation of
            %   subordinate branches and configuration files.
            %
            %   If a hierarchy object is returned, foreign is true and
            %   the derived constructor should return without further
            %   initializing that object. Otherwise, the original object
            %   is returned and foreign is false.
            %
            %   Derived constructors must call this method after all
            %   superclass constructors have completed.
            %
            %   Disable lookup when constructing the global root or
            %   materializing children during hierarchy traversal, to
            %   avoid recursive instance resolution.
            %
            arguments
                obj ana.config.hierarchy
                enabled (1,1) logical
            end

            foreign = false;
            if ~enabled
                return
            end

            % Resolve through the global hierarchy (possibly creating children).
            index = obj.PrivateIndex_;
            if index.isabsolute()
                sess = ana.session();
                node = sess.Config;
                if isscalar(index)
                    foreign = true;
                else
                    for k = 2:numel(index)
                        last = node;
                        try
                            % this triggers automatic node-creation in branch 
                            node = node.(string(index(k)));
                        catch me
                            switch (me.identifier)
                                %TODO if a project is not defined, this needs to throw a different message?
                                otherwise
                                    throwAsCaller(me)
                            end
                        end

                        if ~isa(node, 'ana.config.hierarchy')
                            error("ANA:Config:OutOfHierarchy", "Given index (%s) is outside the hierarchy at: %s.", string(index), string(last.index()))
                        end
                    end

                    foreign = true;
                end

                if ~strcmp(class(obj), class(node))
                    error("ANA:Config:InvalidHierarchy", "Given index (%s) is not a branch.", string(index))
                end

                if foreign
                    obj = node;
                end
            end
        end
    end

    %% PUBLIC
    methods
        function obj = hierarchy(index, options)
            %HIERARCHY   Initialize navigation identity and scheme association.
            %
            % Syntax:
            %   obj = hierarchy(index, Name=Value, ...)
            %
            %   An index may be absolute or relative. Filesystem aliases,
            %   drive paths, network shares and URL paths are not valid
            %   navigation indices.
            %
            %   If no index is supplied, the index of an explicitly
            %   supplied scheme is used, if available.
            %
            %   Options:
            %       Parent      Parent object. Establishes a reference
            %                   but does not insert this object into the
            %                   parent's child collection.
            %
            %       Scheme      Explicit scheme definition, scheme instance
            %                   or registered scheme index. This bypasses
            %                   automatic scheme selection by navigation
            %                   index. It may be ignored if the derived
            %                   constructor returns a canonical instance.
            %                   The caller must ensure compatibility;
            %                   no linting is performed here.
            %
            %       Hierarchy   Controls canonical instance lookup in
            %                   derived constructors (default: true).
            %                   Set to false for internal construction of
            %                   the root or lazily instantiated children.
            %                   The caller assumes responsibility for
            %                   subsequent hierarchy association.
            %
            %   This constructor does not itself resolve a canonical
            %   object. Derived constructors pass the Hierarchy option
            %   to instance() when appropriate.
            %
            arguments
                index = []                      % Navigation path.
                options.Parent = []             % Parent object.
                options.Scheme = []             % Explicit scheme association.
                options.Hierarchy = true        % Canonical instance lookup in derived constructor.
            end

            % check scheme
            sch = options.Scheme;
            if ~isempty(sch) && ~isa(sch, 'ana.config.scheme')
                sch = ana.config.scheme(sch);
            end

            % check index, load scheme if associated
            if isempty(index)
                if ~isempty(sch)
                    index = sch.index();
                end
            else
                index = ana.fs.path(index);
                if index.isabsolute() 
                    if isempty(sch) && ~(index == "/")
                        try
                            sch = ana.config.scheme.load(index);
                        catch me
                            switch (me.identifier)
                                case 'ANA:Scheme:InvalidIndex'
                                    error('ANA:Scheme:InvalidIndex', "No scheme was found for index '%s', either rerun ana.config.scheme.scan or use a relative index.", string(index))
                                otherwise 
                                    throwAsCaller(me)
                            end
                        end

                        sch = ana.config.scheme(sch);
    
                        if ~(sch.index() == index)
                            error("ANA:Config:InvalidIndex", "The schemes index ('%s') deviates from the given index ('%s').", string(sch.index()), string(index))
                        end
                    end
                end                
            end

            if ~isempty(index) && (index.isshare() || index.isurl() || index.isalias() || index.Drive)
                error("ANA:Config:InvalidIndex", "Not a navigational index: %s", string(index))
            end

            % initialize shared parent and scheme association
            obj@ana.config.common(Parent=options.Parent,Scheme=sch);
            obj.PrivateIndex_ = index;
        end

        function res = index(obj)
            %INDEX   Return the complete navigation index as an ana.fs.path.
            %
            arguments
                obj ana.config.hierarchy
            end

            res = obj.PrivateIndex_;
        end

        function res = key(obj)
            %KEY   Return the local navigation key.
            %
            %   Returns the last component of the navigation index as a
            %   string. The global root may return "/", and independent root
            %   will return "".
            %
            arguments
                obj ana.config.hierarchy
            end

            if isempty(obj.PrivateIndex_)
                res = "";
            else
                res = string(obj.PrivateIndex_(end));
            end
        end

        function res = isroot(obj)
            %ISROOT   Check if the object is the root of a hierarchy.
            %
            %   An object is a root if it has no parent. To check for 
            %   ANA's global root, use
            %
            %       obj.index() == "/"
            %
            arguments
                obj ana.config.hierarchy
            end
        
            res = isempty(obj.PrivateParent_);
        end
    end
end