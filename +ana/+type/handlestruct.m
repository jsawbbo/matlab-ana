classdef handlestruct < handle & matlab.mixin.Scalar & ...
        matlab.mixin.indexing.RedefinesDot
    %ana.type.handlestruct  Scalar structure with reference semantics.
    %
    % Encapsulates a scalar MATLAB struct in a handle object. Assigning
    % the object to another variable shares the underlying structure
    % rather than copying it.
    %
    % Dot indexing is delegated to the underlying struct, preserving
    % native field access and assignment semantics, including implicit
    % creation of intermediate fields and assignment of empty values.
    % Field values may contain arbitrary MATLAB data, including arrays.
    %
    % Syntax:
    %     obj = ana.type.handlestruct()
    %     obj = ana.type.handlestruct(data)
    %
    % Without an input argument, the structure has no fields. Otherwise,
    % data must be a scalar struct.
    %
    % Example:
    %     a = ana.type.handlestruct(struct(x=1));
    %     b = a;
    %     b.x = 2;
    %     a.x                         % returns 2
    %     b.settings.enabled = true;  % creates intermediate fields
    %
    % A handlestruct can also be used as a constant class property to
    % maintain mutable data shared by all instances of a class.
    %
    % Example:
    %     classdef MyClass
    %         properties (Constant)
    %             AppData = ana.type.handlestruct(...
    %                 struct(initialized=false))
    %         end
    %         
    %         methods
    %             function obj = MyClass()
    %                 if ~obj.AppData.initialized
    %                     % ...
    %                 end
    %             end
    %         end
    %     end
    %
    % Note: When accessing a handlestruct through a package-qualified
    % class property, retrieve the object into a local variable first
    % if MATLAB fails to resolve chained overloaded dot indexing.
    %
    % See also struct, handle, ana.type.dict

    properties (Hidden,Access=private)
        PrivateData_ = struct()
    end

    methods(Hidden)
        function res = properties(obj)
            res = fieldnames(obj.PrivateData_);
        end        

        function res = fieldnames(obj)
            res = fieldnames(obj.PrivateData_);
        end

        function disp(obj)
            fprintf('  <a href="matlab:help ana.type.handlestruct">ana.type.handlestruct</a> with properties:\n\n')
            fn = fieldnames(obj.PrivateData_);
            for i = 1:length(fn)
                val = obj.PrivateData_.(fn{i});
                try
                    fprintf("    %s: %s\n", fn{i}, string(val))
                catch
                    fprintf("    %s: [%s]\n", fn{i}, class(val))
                end
            end
            fprintf("\n")
        end
    end

    methods (Access=protected)
        function n = dotListLength(obj,indexOp,indexContext)
            n = listLength(obj.PrivateData_,indexOp,indexContext);
        end

        function varargout = dotReference(obj,indexOp)
            [varargout{1:nargout}] = obj.PrivateData_.(indexOp);
        end

        function obj = dotAssign(obj,indexOp,varargin)
            [obj.PrivateData_.(indexOp)] = varargin{:};
        end
    end
    
    methods
        function obj = handlestruct(data)
            %HANDLESTRUCT Construct from a scalar struct or without fields.
            if nargin > 0
                assert(isstruct(data) && isscalar(data), ...
                    'ANA:HandleStruct:InvalidData', 'Expected a scalar struct.');
                obj.PrivateData_ = data;
            end
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
