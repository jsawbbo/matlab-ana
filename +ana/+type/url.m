classdef url
    %ana.type.url       Parse and represent URLs and filesystem locations.
    %
    %   u = ana.type.url()
    %   u = ana.type.url(text)
    %   u = ana.type.url(path)
    %
    %   Text may be a scalar string or character vector. Path may be an
    %   ana.fs.path instance. The supported URL syntax is:
    %
    %       scheme ":" ["//" authority] path ["?" query] ["#" fragment]
    %       authority = [userinfo "@"] host [":" port]
    %
    %   Plain paths without a scheme are retained as paths, including
    %   Windows drive-qualified paths. UNC paths are represented using
    %   the ANA-specific share scheme. An ana.fs.path instance uses the
    %   file scheme unless it represents a network share.
    %
    %   For URLs with a nonempty host, Path excludes the separating slash.
    %   URL and share paths are canonicalized to forward slashes; plain
    %   textual paths are retained unchanged. Query and Fragment contain
    %   raw text without their leading delimiters. Port is numeric.
    %
    %   string(u) reconstructs a URL from its components, not necessarily
    %   the original spelling. Empty authority and trailing slash markers
    %   are not retained. Nonempty query and fragment components are emitted
    %   independently of the path.
    %
    %   SCP-like locations (user@host:path) are parsed as SSH URLs.
    %   Use string(u, Format="scp") to reconstruct SCP-like text.
    %
    %   This is a practical parser, not a full RFC 3986 validator.
    %   Percent-encoded characters are not decoded. Bracketed IP literals
    %   (e.g. IPv6) retain their brackets in Host and are not validated.
    %   Repeated query/fragment delimiters are not generally supported.
    %
    % See: https://www.rfc-editor.org/rfc/rfc3986.html

    %% PROPERTIES
    properties
        Scheme
        Userinfo
        Host
        Port
        Path
        Query 
        Fragment
    end

    %% HELPER
    methods
        function res = string(obj, options)
            %STRING     Reconstruct a URL from its stored components.
            % Format="url" (default) or "default" produces URL text.
            % Format="scp" produces user@host:path text.
            arguments
                obj ana.type.url
                options.Format (1,1) string = 'url'
            end

            switch (options.Format)
                case {'url','default'}
                    if ana.string.hastext(obj.Scheme)
                        res = string(obj.Scheme) + ":";
                    else
                        res = "";
                    end
        
                    % authority
                    if ana.string.hastext(obj.Host)
                        res = res + "//";
                    
                        if ana.string.hastext(obj.Userinfo)
                            res = res + string(obj.Userinfo) + "@";
                        end
        
                        res = res + string(obj.Host);
        
                        if ~isempty(obj.Port)
                            res = res + ":" + string(obj.Port);
                        end
                    end
        
                    % path, query, fragment
                    if ana.string.hastext(obj.Path)
                        if ana.string.hastext(obj.Host)
                            res = res + "/";
                        end
                        res = res + obj.Path;
                    end
        
                    if ana.string.hastext(obj.Query)
                        res = res + "?" + string(obj.Query);
                    end
        
                    if ana.string.hastext(obj.Fragment)
                        res = res + "#" + string(obj.Fragment);
                    end
                case 'scp'
                    res = obj.Userinfo + "@" + obj.Host + ":" + obj.Path;

                otherwise
                    error("ana:type:url:InvalidFormat", ...
                        "Unsupported format: %s", options.Format);
            end
        end

        function res = isempty(obj)
            %EMPTY      Check if empty.
            %
            arguments
                obj ana.type.url
            end

            if ~isscalar(obj)
                res = builtin('isempty',obj);
                return
            end
            
            res = ~ana.string.hastext(obj.Scheme) && ...
                ~ana.string.hastext(obj.Userinfo) && ...
                ~ana.string.hastext(obj.Host) && ...
                isempty(obj.Port) && ...
                ~ana.string.hastext(obj.Path) && ...
                ~ana.string.hastext(obj.Query) && ...
                ~ana.string.hastext(obj.Fragment);
        end
    end

    %% OPERATORS
    methods
    end

    %% PUBLIC
    methods
        function obj = url(str)
            %URL     Construct from text or an ana.fs.path instance.
            arguments
                str = []
            end

            if isa(str,'ana.type.url')
                obj = str;
                return
            elseif isa(str, 'ana.fs.path')
                if str.isshare()
                    str = string(str);
                else
                    obj.Scheme = "file";
                    obj.Path = string(str);
                    return
                end
            elseif isempty(str)
                str = "";
            else 
                assert(ischar(str) || isstring(str))
            end

            % SCP-like format
            pattern = ['^(?<user>[^@/:\s]+)@' ...
                       '(?<host>\[[^\]]+\]|[^@/:\s]+):' ...
                       '(?<path>.+)$'];
            parts = regexp(str, pattern, 'names', 'once');
            
            if ~isempty(parts)
                obj.Scheme = "ssh";
                obj.Userinfo = string(parts.user);
                obj.Host = string(parts.host);
                obj.Path = string(parts.path);

                % Note: canonical format (i.e. /~/relative/path) is very uncommon,
                %       and therefore not used.
            
                return
            end

            % Parse the input string and assign properties
            str = string(str);
            parts = regexp(str, ':', 'split', 'once');

            if strlength(parts(1)) == 1     % Windows drive letter
                parts = str;
            end

            if numel(parts) > 1
                obj.Scheme = parts(1);

                rest = parts(2);
                if startsWith(rest, '//')
                    rest = extractAfter(parts(2), 2);

                    if startsWith(rest, '/')
                        parts = ["";rest];
                    else
                        qfidx = regexp(rest, '[?#]', 'once');
                        if ~isempty(qfidx)
                            slash = strfind(rest, "/");
                    
                            if isempty(slash) || (qfidx(1) < slash(1))
                                rest = insertBefore(rest, qfidx(1), "/");
                            end
                        end

                        parts = regexp(rest, '/', 'split', 'once');
                        assert((numel(parts) == 2) || ana.string.hastext(parts(1)), "invalid url");
                    end

                    authority = parts(1);
                    if numel(parts) > 1
                        rest = parts(2);
                    else
                        rest = "";
                    end

                    if contains(authority, '@')
                        userinfo = extractBefore(authority, '@');
                        obj.Userinfo = userinfo;
                        authority = extractAfter(authority, '@');
                    else
                        obj.Userinfo = [];
                    end

                    if startsWith(authority, "[")
                        % Bracketed IP literal (e.g. IPv6).
                        idx = strfind(authority, "]");
                        assert(isscalar(idx), "Invalid IP literal.")

                        obj.Host = extractBefore(authority, idx+1);
                        restPort = extractAfter(authority, idx);

                        if ana.string.hastext(restPort)
                            assert(startsWith(restPort, ":"), "Invalid authority.")
                            obj.Port = str2double(extractAfter(restPort, 1));
                        else
                            obj.Port = [];
                        end
                    elseif contains(authority, ':')
                        hostPort = regexp(authority, ':', 'split', 'once');
                        obj.Host = hostPort(1);
                        obj.Port = str2double(hostPort(2));
                    else
                        obj.Host = authority;
                        obj.Port = [];
                    end
                end

                if contains(rest, {'?','#'})
                    qfidx = regexp(rest, '[?#]');
                    n = numel(qfidx);
                    if n == 1
                        parts = [extractAfter(rest, qfidx-1)];
                    elseif n == 2
                        parts = [extractBetween(rest,qfidx(1),qfidx(2)-1), extractAfter(rest, qfidx(2)-1)];
                    else
                        error("invalid url");
                    end

                    rest = extractBefore(rest,qfidx(1));

                    for k = 1:n
                        first = extractBetween(parts(k),1,1);
                        switch first
                            case "?"
                                obj.Query = extractAfter(parts(k), 1);
                            case "#"
                                obj.Fragment = extractAfter(parts(k), 1);
                            otherwise
                                error("invalid url");
                        end
                    end                    
                end

                obj.Path = ana.fs.canonicalize(rest);
            else
                obj.Userinfo = [];
                obj.Host = [];
                obj.Port = [];

                if startsWith(parts, "\\") || startsWith(parts, "//")   % Windows share
                    rest = extractAfter(parts, 2);
                    rest = ana.fs.canonicalize(rest);

                    parts = regexp(rest, '/', 'split', 'once');

                    obj.Scheme = "share";
                    obj.Host = parts(1);
                    obj.Path = parts(2);
                else
                    obj.Path = parts;                       
                end
            end
        end

        function [drv,scheme] = driver(obj)
            %DRIVER     Retrieve the driver name (currently the stored scheme).
            %   Compound schemes are not yet interpreted; the second output
            %   is currently empty.
            arguments
                obj ana.type.url
            end

            drv = [];
            scheme = [];
            if isempty(obj.Scheme)
            else
                drv = obj.Scheme;
                if contains(drv,"+")
                end
            end
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
