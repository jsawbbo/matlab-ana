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
    % after a hyphen. Text accepts a hyphen-separated tweak or a textual
    % fourth dot-separated component. A purely numeric fourth component
    % remains part of Number. Use a hyphen for an explicitly numeric tweak.
    % Instances have value semantics.
    % This is not a Semantic Versioning parser.
    %
    % Example:
    %   v = ana.type.version("1.2.3");
    %   v >= "1.2"

    properties (SetAccess = protected)
        Number = []         % Numeric version components.
    end

    properties
        Tweak = []          % Tweak version (may be string, such as a git ID).
    end

    methods (Static, Access = private)
        function [number,tweak] = parse(s)
            arguments
                s (1,1) string
            end

            tweak = [];
            % Prefer numeric components, optionally followed by a hyphen
            % suffix. A nonnumeric fourth component is a textual tweak.
            parts = regexp(char(s), ...
                '^(?<number>[0-9]+(?:\.[0-9]+){0,3})(?:-(?<tweak>\S+))?(value)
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
                [obj.Number,obj.Tweak] = ana.type.version.parse(value);
            elseif isa(value,'double')
                n = numel(value);
                if (n < 1) || (n>4) 
                    error("ANA:runtime:invalidArguments", "invalid version format")
                end
                obj.Number = value;
            else
                error("ANA:runtime:invalidArguments", "parameter 'value' must be empty, text, double or version")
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

            res = join(string(obj.Number),'.');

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

, ...
                'names','once');
            if isempty(parts)
                parts = regexp(char(s), ...
                    '^(?<number>[0-9]+\.[0-9]+\.[0-9]+)\.(?<tweak>[^.\s]+)(value)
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

, ...
                    'names','once');
            end
            if isempty(parts)
                error("ANA:runtime:invalidArguments", "invalid version format")
            end

            number = str2double(split(string(parts.number),'.'));
            if isscalar(number)
                number = [number,0];
            end
            if ~isempty(parts.tweak)
                tweak = string(parts.tweak);
            end
        end
    end

    methods (Hidden)
        function res = compare(a,b)
            b = ana.type.version(b);
            x = a.Number;
            y = b.Number;
            n = max(numel(x),numel(y));
            x(end+1:n) = 0;
            y(end+1:n) = 0;

            d = x - y;
            idx = find(d ~= 0,1);
            if isempty(idx)
                res = 0;
            else
                res = d(idx);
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

