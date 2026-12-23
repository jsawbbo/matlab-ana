classdef urn
    %ana.type.urn       Parse and represent Uniform Resource Names.
    %
    %   u = ana.type.urn()
    %   u = ana.type.urn(text)
    %
    %   Text is a character vector or scalar string of the form
    %
    %       urn:NID:NSS[?+Resolution][?=Query][#Fragment]
    %
    %   NID is the namespace identifier. NSS is the namespace-specific
    %   string, including any embedded colons or slashes. Components
    %   retain their spelling and percent escapes without delimiters,
    %   except that Scheme and NID are normalized to lowercase.
    %   A UUID object is converted to a URN in the uuid namespace.
    %   Absent components are [], whereas a trailing # gives Fragment = "".
    %
    %   Parsing checks generic syntax only. Namespace registration and
    %   namespace-specific rules are outside the scope of this class.
    %
    % See: https://www.rfc-editor.org/rfc/rfc8141.html#section-2

    properties
        Scheme
        NID
        NSS
        Resolution
        Query
        Fragment
    end

    methods
        function obj = urn(str)
            %URN    Construct from text, an existing URN or empty input.
            arguments
                str = []
            end

            if isa(str, 'ana.type.urn')
                obj = str;
                return
            elseif isempty(str)
                return
            end

            if isa(str,'ana.type.uuid')
                obj.Scheme = "urn";
                obj.NID = "uuid";
                obj.NSS = string(str);
                return
            end

            assert((ischar(str) && isrow(str)) || ...
                (isstring(str) && isscalar(str) && ~ismissing(str)), ...
                'ana:type:urn:InvalidInput', 'Expected a text scalar.');
            if ~ana.string.hastext(str)
                return
            end

            % RFC 3986 pchar, with slash and question mark allowed only
            % where the corresponding URN component permits them.
            pchar = "(?:[a-zA-Z0-9._~!$&'()*+,=:@-]|%[0-9a-fA-F]{2})";
            tail = "(?:" + pchar + "|[/?])*";
            % MATLAB captures only outermost tokens, so include delimiters.
            pattern = "^(?<scheme>[uU][rR][nN]):" + ...
                "(?<nid>[a-zA-Z0-9][a-zA-Z0-9-]{0,30}[a-zA-Z0-9]):" + ...
                "(?<nss>" + pchar + "(?:" + pchar + "|/)*)" + ...
                "(?<resolution>\?\+" + pchar + "(?:" + pchar + "|/|\?(?!=))*)?" + ...
                "(?<query>\?=" + pchar + tail + ")?" + ...
                "(?<fragment>#" + tail + ")?$";

            parts = regexp(char(str), char(pattern), 'names', 'once');
            if isempty(parts)
                error('ana:type:urn:InvalidURN', 'Invalid URN: %s', str);
            end

            obj.Scheme = "urn";
            obj.NID = lower(string(parts.nid));
            obj.NSS = string(parts.nss);
            if ~isempty(parts.resolution)
                obj.Resolution = extractAfter(string(parts.resolution), 2);
            end
            if ~isempty(parts.query)
                obj.Query = extractAfter(string(parts.query), 2);
            end
            if ~isempty(parts.fragment)
                obj.Fragment = extractAfter(string(parts.fragment), 1);
            end
        end

        function res = string(obj)
            %STRING     Reconstruct a scalar URN from its components.
            arguments
                obj (1,1) ana.type.urn
            end

            if isempty(obj.Scheme)
                res = "";
                return
            end

            res = string(obj.Scheme) + ":" + obj.NID + ":" + obj.NSS;
            if ~isempty(obj.Resolution)
                res = res + "?+" + obj.Resolution;
            end
            if ~isempty(obj.Query)
                res = res + "?=" + obj.Query;
            end
            if ~isempty(obj.Fragment)
                res = res + "#" + obj.Fragment;
            end
        end

        function res = isempty(obj)
            %EMPTY      Check if empty.
            %
            arguments
                obj ana.type.urn
            end

            if ~isscalar(obj)
                res = builtin('isempty',obj);
                return
            end
            
            res = ~ana.string.hastext(obj.Scheme) && ...
                ~ana.string.hastext(obj.NID) && ...
                ~ana.string.hastext(obj.NSS) && ...
                ~ana.string.hastext(obj.Resolution) && ...
                ~ana.string.hastext(obj.Query) && ...
                ~ana.string.hastext(obj.Fragment);
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
