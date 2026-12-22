classdef version
    %ana.type.version    Represent and compare numeric version numbers.
    %
    % Construct from dot-separated text, a double array of one to four
    % components, or another version object. Empty input defaults to 0.0.
    % A single textual component is extended with a zero component.
    %
    % Comparisons are numeric, component by component, treating missing
    % trailing components as zero. Tweak is ignored in comparisons.
    % string() joins components with dots and appends a nonempty Tweak
    % after a hyphen. Tweak suffixes are not parsed from input text.
    % This is not a Semantic Versioning parser.
    %
    % Example:
    %   v = ana.type.version("1.2.3");
    %   v >= "1.2"

    properties (SetAccess = protected)
        Number = []         % Version array (major,minor,patch).
    end

    properties
        Tweak = []          % Tweak version (may be string, such as a git ID).
    end

    methods(Hidden)
        function parse(obj,s)
            arguments
                obj (1,1) ana.type.version;
                s (1,1) string;
            end

            p = strsplit(s, '.');
            n = numel(p);
            if (n < 1) || (n>4) 
                error("ANA:runtime:invalidArguments", "invalid version format")
            elseif n < 2
                obj.Number = [str2double(p{1}), 0];
            else
                obj.Number = str2double(p);
            end

            if any(isnan(obj.Number))
                error("ANA:runtime:invalidArguments", "invalid version format")
            end
        end

        function res = compare(a, b)
            b = ana.type.version(b);
            if numel(a.Number) < numel(b.Number)
                a = copy(a);
                while numel(a.Number) < numel(b.Number)
                    a.Number(end+1) = 0;
                end
            elseif numel(a.Number) > numel(b.Number)
                while numel(a.Number) > numel(b.Number)
                    b.Number(end+1) = 0;
                end
            end


            for i = 1:numel(a.Number)
                res = a.Number(i) - b.Number(i);
                if res ~= 0
                    break
                end
            end
        end
    end

    methods
        function obj = version(value)
            %VERSION Construct from numeric components, text or another version.
            arguments
                value = [];
            end

            if isempty(value)
                obj.Number = [0 0];
            elseif isa(value,'ana.type.version')
                obj.Number = value.Number;
                obj.Tweak = value.Tweak;
            elseif isstring(value) || ischar(value)
                obj.parse(value);
            elseif isa(value,'double')
                n = numel(value);
                if (n < 1) || (n>4) 
                    error("ANA:runtime:invalidArguments", "invalid version format")
                end
                obj.Number = value;
            else
                error("ANA:runtime:invalidArguments", "parameter 'value' must empty, string or version")
            end

            mustBeVector(obj.Number);
            mustBeReal(obj.Number);
            mustBeFinite(obj.Number);
            mustBeInteger(obj.Number);
            mustBeNonnegative(obj.Number);

            obj.Number = reshape(obj.Number,1,[]);
        end

        function res = string(obj)
            %STRING   Convert to string.
            %
            arguments
                obj ana.type.version
            end

            res = num2cell(obj.Number);
            res = cellfun(@string,res);
            res = strjoin(res,'.');

            if ~isempty(obj.Tweak)
                res = res + "-" + string(obj.Tweak);
            end
        end
    end

    methods
        function res = lt(obj,other)
            res = obj.compare(other) < 0;
        end

        function res = gt(obj,other)
            res = obj.compare(other) > 0;
        end

        function res = le(obj,other)
            res = obj.compare(other) <= 0;
        end

        function res = ge(obj,other)
            res = obj.compare(other) >= 0;
        end

        function res = ne(obj,other)
            res = obj.compare(other) ~= 0;
        end

        function res = eq(obj,other)
            res = obj.compare(other) == 0;
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski

