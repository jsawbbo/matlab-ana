classdef (Abstract, HandleCompatible) dot < ...
        matlab.mixin.indexing.RedefinesDot & ...
        matlab.mixin.indexing.OverridesPublicDotMethodCall
    %ana.concept.dot     Struct-like dot indexing for objects.
    %
    %   Abstract base class providing struct-like access to named content
    %   while preserving the identity and methods of the derived class.
    %   Both handle and value classes are supported.
    %
    %   Derived classes must implement the protected methods
    %
    %       value = doGet(obj, name)
    %       obj   = doSet(obj, name, value)
    %       tf    = doHas(obj, name)
    %
    %   and the public method
    %
    %       names = fieldnames(obj)
    %
    %   which returns the field names as a column cell array of
    %   character vectors.
    %
    %   The isfield() method is provided by this base class.
    %
    %   Derived classes may optionally implement the following methods
    %   to provide additional struct-like functionality:
    %
    %       obj = rmfield(obj, name)  Remove named content.
    %       s   = struct(obj)         Convert content to a struct.
    %             disp(obj)           Display encapsulated content.
    %
    %   The representation, storage and validation of the content are
    %   entirely the responsibility of the derived class.
    %
    %   Indexing semantics:
    %
    %       obj.name              Retrieve named content.
    %       obj.name = value      Assign named content.
    %       obj.name(...)         Call a public instance method if one
    %                             exists, otherwise index into the content.
    %       obj.name(...) = val   Assign to indexed content.
    %
    %   Accessible class properties retain their native Matlab semantics.
    %   Public instance methods take precedence over content when called
    %   with parentheses. Without parentheses, external references are
    %   interpreted as references to named content.
    %
    %   Methods can unambiguously be called using function notation:
    %
    %       method(obj, ...)
    %
    %   Only public instance methods are recognized as method calls by
    %   the custom dot indexing implementation. Calls to protected or
    %   private methods may be intercepted and interpreted as references
    %   to named content, even when the caller has sufficient access
    %   privileges.
    %
    %   Therefore, use function notation when invoking non-public
    %   methods on other instances, including instances of related
    %   classes:
    %
    %       method(obj, ...)       % Recommended.
    %       obj.method(...)        % May fail due to custom indexing.
    %
    %   Function notation does not circumvent method access restrictions.
    %
    %   Limitations:
    %
    %   - The indexing implementation assumes a scalar container.
    %   - Intermediate fields are not created automatically.
    %   - Chained indexing involving method calls may not fully support
    %     multiple output arguments and comma-separated lists.
    %   - The custom indexing behavior applies to external access.
    %     Method resolution within the class follows Matlab semantics.
    %   - Method resolution on the instance itself within its class
    %     follows native MATLAB semantics. Access to other instances
    %     may invoke the custom indexing implementation, even from
    %     within related classes.
    %
    %See also: matlab.mixin.indexing.RedefinesDot,
    %          matlab.mixin.indexing.OverridesPublicDotMethodCall

    %% PUBLIC
    methods (Abstract)
        names = fieldnames(obj)
    end

    methods
        function tf = isfield(obj, name)
            tf = obj.doHas(name);
        end
    end

    %% IMPLEMENTATION DEPENDENT
    methods (Abstract, Access = protected)
        %DOGET  Retrieve the content associated with a name.
        %
        %   The name is assumed to exist. Returns a single Matlab value
        %   without any additional wrapping.
        %
        value = doGet(obj, name)
    
        %DOSET  Assign content to a name.
        %
        %   Creates or replaces named content, subject to the semantics
        %   and validation rules of the derived class.
        %
        %   Also called to write back content after chained assignment.
        %   Returns the modified object.
        %
        obj = doSet(obj, name, value)
    
        %DOHAS  Check whether named content exists.
        %
        %   Returns a scalar logical, independently of whether the
        %   associated content is empty.
        %
        tf = doHas(obj, name)
    end

    %% RedefinesDot
    methods(Access=protected)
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

        function varargout = dotReference(obj, indexOp)
            field = indexOp(1).Name;
        
            % method call
            if numel(indexOp) > 1 && ...
                    indexOp(2).Type == "Paren" && ...
                    obj.dotIsMethod(field)
        
                args = indexOp(2).Indices;
        
                if numel(indexOp) == 2
                    [varargout{1:nargout}] = obj.(field)(args{:});
                else
                    result = obj.(field)(args{:});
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
                error("ANA:Dot:NoSuchField", ...
                    "No such field-name: '%s'.", field);
            end
        end

        function obj = dotAssign(obj, indexOp, varargin)
            field = indexOp(1).Name;
        
            if isscalar(indexOp)
                obj = obj.doSet(field, varargin{1});
            elseif obj.doHas(field)
                data = obj.doGet(field);
                [data.(indexOp(2:end))] = varargin{:};
                obj = obj.doSet(field, data);
            else
                error("ANA:Dot:NoSuchField", ...
                    "No such field-name: '%s'.", field);
            end
        end

        function n = dotListLength(obj, indexOp, indexContext)
            field = indexOp(1).Name;
        
            if isscalar(indexOp)
                n = 1;
            elseif indexContext ~= matlab.indexing.IndexingContext.Assignment && ...
                    indexOp(2).Type == "Paren" && ...
                    obj.dotIsMethod(field)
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
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
