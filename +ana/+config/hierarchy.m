classdef (Abstract) hierarchy < ana.config.common
    %ana.config.hierarchy       Base class for hierarchy navigation.
    %
    %   undefined
    %

    %% PROPERTIES
    properties(SetAccess = protected)
        PrivateIndex_ ana.fs.path = ana.fs.path()   % Navigational path.
    end

    %% INTERNAL
    methods (Access=protected)
        function place(obj)
            %PLACE      Place the node in the global configuration tree (if applicable).
            %
            % This method must be called from branch and file.
            %
            arguments
                obj ana.config.hierarchy
            end

            if obj.PrivateIndex_.isrelative
                return
            end

            % FIXME
        end
    end

    %% PUBLIC
    methods
        function obj = hierarchy(index, options)
            %INDEX      Create an instance of this class.
            %
            arguments
                index = []
                options.Parent = []
                options.Scheme = []
                options.AutoHierarchy = true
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

            % instantiate parent
            obj@ana.config.common(Parent=options.Parent,Scheme=sch);
            obj.PrivateIndex_ = index;

            % retrieve existing object or insert
            if index.isabsolute() && options.AutoHierarchy
                if isscalar(index)
                    sess = ana.session();
                    obj = sess.Config;
                    return
                else
                    % FIXME
                end
            end
        end

        function res = index(obj)
            %INDEX      Get the navigation path.
            %
            arguments
                obj ana.config.hierarchy
            end

            res = obj.PrivateIndex_;
        end

        function res = key(obj)
            %KEY        Get the navigation key of this branch.
            %
            arguments
                obj ana.config.hierarchy
            end

            if isempty(obj.PrivateIndex_)
                res = "/";
            else
                res = string(obj.PrivateIndex_(end));
            end
        end

        function res = isroot(obj)
            %ROOT       Check if this branch is the root.
            %
            arguments
                obj ana.config.hierarchy
            end

            if isempty(obj.PrivateIndex_)
                res = false;
                return
            end

            res = obj.PrivateIndex_(1) == "/";
        end
    end
end