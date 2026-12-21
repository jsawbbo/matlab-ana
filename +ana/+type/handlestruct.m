classdef handlestruct < handle & matlab.mixin.Scalar & ...
        matlab.mixin.indexing.RedefinesDot
    %ana.type.handlestruct  Shared data struct.
    %
    % A scalar handle to a scalar struct. Fields may contain arrays.
    %
    % The main purpose of this class is to facilitate global static
    % class members (in terms of C++). This class behaves like a struct.
    %
    % Example:
    %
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
    % Note: When accessing shared data through a package-qualified class property, 
    % retrieve the shared object into a local variable first. MATLAB may not correctly 
    % resolve chained dot indexing involving overloaded indexing methods.
    %

    properties (Hidden,Access=private)
        InternalData = struct()
    end

    methods(Hidden)
        function res = properties(obj)
            res = fieldnames(obj.InternalData);
        end        

        function res = fieldnames(obj)
            res = fieldnames(obj.InternalData);
        end

        function disp(obj)
            fprintf('  <a href="matlab:help ana.type.handlestruct">ana.type.handlestruct</a> with properties:\n\n')
            fn = fieldnames(obj.InternalData);
            for i = 1:length(fn)
                val = obj.InternalData.(fn{i});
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
            n = listLength(obj.InternalData,indexOp,indexContext);
        end

        function varargout = dotReference(obj,indexOp)
            [varargout{1:nargout}] = obj.InternalData.(indexOp);
        end

        function obj = dotAssign(obj,indexOp,varargin)
            [obj.InternalData.(indexOp)] = varargin{:};
        end
    end
    
    methods
        function obj = handlestruct(data)
            %HANDLESTRUCT Initialize from a scalar struct or start with no fields.
            if nargin > 0
                assert(isstruct(data) && isscalar(data), ...
                    'ANA:HandleStruct:InvalidData', 'Expected a scalar struct.');
                obj.InternalData = data;
            end
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
