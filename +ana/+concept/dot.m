classdef (Abstract, HandleCompatible) dot < ...
        matlab.mixin.indexing.RedefinesDot & ...
        matlab.mixin.indexing.OverridesPublicDotMethodCall
    %ana.concept.dot        FIXME
    %
    %   undefined
    %

    %% IMPLEMENTATION DEPENDENT
    methods (Abstract, Access = protected)
        value = doGet(obj, name)
        obj = doSet(obj, name, value)
        tf = doHas(obj, name)
    end

    methods (Access = protected)
        function tf = dotIsMethod(obj, name)
            mc = metaclass(obj);
            ml = mc.MethodList;

            tf = false;

            for k = 1:numel(ml)
                if strcmp(ml(k).Name, name) && ...
                        isequal(ml(k).Access, 'public') && ...
                        ~ml(k).Static
                    tf = true;
                    return
                end
            end
        end
    end

    %% RedefinesDot
    methods(Access=protected)
        function varargout = dotReference(obj, indexOp)
            field = indexOp(1).Name;

            % method call
            if numel(indexOp) > 1 && ...
                    indexOp(2).Type == "Paren" && ...
                    obj.dotIsMethod(field)
            
                args = indexOp(2).Indices;
            
                if numel(indexOp) == 2
                    [varargout{1:nargout}] = feval(field, obj, args{:});
                else
                    result = feval(field, obj, args{:});
                    [varargout{1:nargout}] = result.(indexOp(3:end));
                end
                return
            end

            % regular indexing
            if obj.doHas(field)
                retval = obj.doGet(field);

                if isscalar(indexOp)
                    varargout{1} = retval;
                else
                    [varargout{1:nargout}] = retval.(indexOp(2:end));
                end
            else
                error("ANA:Dot:NoSuchField", "No such field-name: '%s'.", field);
            end
        end

        function obj = dotAssign(obj, indexOp, varargin)
            field = indexOp(1).Name;
        
            if isscalar(indexOp)
                obj = obj.doSet(field, varargin{1});
            else
                data = obj.doGet(field);
                [data.(indexOp(2:end))] = varargin{:};
                obj = obj.doSet(field, data);
            end
        end

        function n = dotListLength(obj, indexOp, indexContext)
            field = indexOp(1).Name;
        
            if isscalar(indexOp)
                n = 1;
            elseif obj.doHas(field)
                data = obj.doGet(field);
                n = listLength(data, indexOp(2:end), indexContext);
            else
                error("ANA:Dot:NoSuchField", ...
                    "No such field-name: '%s'.", field);
            end
        end
    end
end