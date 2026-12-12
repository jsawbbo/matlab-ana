classdef (Abstract) common < handle
    %ana.config.common      Common base class for branches and nodes.
    %
    %   Provides parent association and optional scheme association,
    %   independently of the semantics of the derived class.
    %

    %% PROPERTIES
    properties (SetAccess=protected)
        PrivateParent_ = [];        % Parent object.
        PrivateScheme_ = [];        % Associated scheme (if available).
    end

    %% MATLAB
    methods(Hidden)
        function disp(obj)
            wr = ana.io.writer(FileID=1,Indentation=ana.default.Indentation);
            wr.indent(1);
            obj.serialize_(wr,Comment=false);
            wr.putln();
        end

        function display(obj) %#ok<DISPLAY>
            ana.type.display(obj, inputname(1));
        end
    end        

    %% INTERNAL
    methods (Abstract, Access=protected)
        %SERIALIZE_     Serialize node contents in YAML format.
        %
        % This method serializes the content using ana.io.writer. 
        %
        % Options:
        %   Comment     Logical flag indicating whether to include comments in the output.
        %
        serialize_(obj, writer, options)
    end
    
    methods (Access=protected)
        function unlink(obj)
            %UNLINK     Remove the reference to the parent.
            %
            arguments
                obj ana.config.common
            end

            obj.PrivateParent_ = [];
        end
    end

    %% PUBLIC
    methods
        function obj = common(options)
            %COMMON     Construct an instance of this class.
            %
            arguments
                options.Parent = [];
                options.Scheme = [];
            end

            obj.PrivateParent_ = options.Parent;

            if ~isempty(options.Scheme)
                obj.PrivateScheme_ = ana.config.scheme(options.Scheme);
            end
        end

        function res = parent(obj)
            %PARENT     Return the parent object.
            %
            %   Returns an empty array if the object has no parent.
            %
            arguments
                obj ana.config.common
            end

            res = obj.PrivateParent_;
        end

        function res = hasscheme(obj)
            %HASSCHEME  Check if a scheme is associated.
            %
            res = ~isempty(obj.PrivateScheme_);
        end

        function sch = getscheme(obj)
            %GETSCHEME  Get associated scheme.
            %
            arguments
                obj ana.config.common
            end

            sch = obj.PrivateScheme_;
        end
    end
end