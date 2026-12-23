classdef (HandleCompatible) dict < ana.concept.dot & ...
                matlab.mixin.Scalar
    %ana.type.dict      Variant dictionary with struct semantics.
    % 
    % This class wraps Matlab's dictionary allowing any type to be stored and
    % retrieved without unpacking cells (as <a href="matlab:help dictionary">dictionary</a> would require).
    %
    % Assignment semantics:
    %
    %   d.(key) = []  Removes the key (dictionary semantics).
    %   Other empty values, such as {}, are stored normally.
    %   Constructor inputs may also contain [].
    %
    % This is a value class; derived classes may use handle semantics.
    %
    % Example:
    %     d = ana.type.dict();
    %     d.foo = 42;
    %     d.("bar-baz") = magic(3);
    %
    %     d.('foo')      % -> 42
    %     d.("bar-baz")  % -> magic(3)
    %     fieldnames(d) % -> {'foo'; 'bar-baz'}
    %

    %% Properties
    properties (Access = private)
        PrivateData_ dictionary = dictionary(string.empty(1,0), cell.empty(1,0))
    end

    %% 
    methods (Static)
        function res = iscompatible(s)
            %ISCOMPATIBLE   Check if value is compatible with a dictionary.
            %
            res = (isstruct(s) && isscalar(s)) || isa(s, 'ana.type.dict');
        end
    end

    %% Helper
    methods
        function disp(obj)
            fn = fieldnames(obj);    
            if isempty(fn)
                return
            end
    
            pad = max(cellfun(@length, fn));

            for k = 1:numel(fn)    
                value = obj.(fn{k});
    
                fprintf('    %*s: %s\n', ...
                    pad, fn{k}, ana.type.describe(value));
            end

            fprintf('\n');
        end
    
        function display(obj) %#ok<DISPLAY>
            ana.type.display(obj, inputname(1));
        end
    end

    %% IMPLEMENTATION
    methods (Access = protected)
        function value = doGet(obj, name)
            value = obj.PrivateData_(string(name));
            value = value{1};
        end
    
        function obj = doSet(obj, name, value)
            if isa(value, 'double') && isequal(value, [])
                obj.PrivateData_ = remove(obj.PrivateData_, string(name));
            else
                obj.PrivateData_(string(name)) = {value};
            end
        end
    
        function tf = doHas(obj, name)
            tf = isKey(obj.PrivateData_, string(name));
        end
    end

    %% PUBLIC
    methods
        function obj = dict(varargin)
            % dict      Construct an ana.type.dict.
            %
            %   d = ana.type.dict()
            %   d = ana.type.dict(s)              % from scalar struct
            %   d = ana.type.dict(keys, values)   % values may be cell array
            %   d = ana.type.dict("a", 1, "b", 2) % name/value pairs

            if nargin == 0
                return
            end

            if nargin == 1 && isstruct(varargin{1})
                s = varargin{1};
                f = string(fieldnames(s));
                for k = reshape(f, 1, [])
                    obj.PrivateData_(k) = {s.(k)};
                end
                return
            end

            if nargin == 2 && (isstring(varargin{1}) || iscellstr(varargin{1}))
                ks = string(varargin{1});
                vs = varargin{2};

                if ~iscell(vs)
                    if isscalar(ks)
                        vs = {vs};
                    else
                        vs = num2cell(vs);
                    end
                end

                for i = 1:numel(ks)
                    obj.PrivateData_(ks(i)) = {vs{i}};
                end
                return
            end

            if mod(nargin, 2) ~= 0
                error("ANA:type:dict:InvalidConstructor", ...
                    "Name/value construction requires an even number of inputs.");
            end

            for i = 1:2:nargin
                obj.PrivateData_(string(varargin{i})) = {varargin{i+1}};
            end
        end

        function out = fieldnames(obj)
            % fieldnames        Return dictionary keys as a cellstr, like struct.
            out = cellstr(keys(obj.PrivateData_));
            out = out(:);
        end

        function tf = isfield(obj, name)
            % isfield           True if key exists.
            tf = isKey(obj.PrivateData_, name);
        end

        function obj = rmfield(obj, name)
            % rmfield           Remove one or more keys.
            obj.PrivateData_ = remove(obj.PrivateData_, string(name));
        end

        function s = struct(varargin)
            %STRUCT    Convert dictionary to scalar struct (if possible).
        
            if nargin == 1 && isa(varargin{1}, "ana.type.dict")
                obj = varargin{1};
        
                s = builtin('struct');
                ks = keys(obj.PrivateData_);
                for k = reshape(ks, 1, [])
                    value = obj.PrivateData_(k);
                    s.(k) = value{1};
                end
            else
                s = builtin('struct', varargin{:});
            end
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
