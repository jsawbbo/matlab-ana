classdef sql < handle
    %ana.db.sql     Base class for SQL statement formatting.
    %
    % Textual substitution for trusted SQLite SQL templates. This is not
    % prepared-statement parameter binding. Use ? only for value expressions.

    methods (Access = protected)
        function query = statement(obj,query,varargin)
            %STATEMENT Replace bare ? placeholders outside quotes and comments.
            % With no values, return SQL unchanged. Numbered parameters
            % are unsupported; named parameters are not substituted.
            query = string(query);
            if isempty(varargin)
                return
            end
            s = char(query);
            pos = [];
            i = 1;
            n = numel(s);
            while i <= n
                c = s(i);
                if any(c == char([39 34 96 91]))
                    closing = c;
                    if c == '['
                        closing = ']';
                    end
                    i = i+1;
                    while i <= n
                        if s(i) == closing
                            if c ~= '[' && i < n && s(i+1) == closing
                                i = i+2;
                                continue
                            end
                            break
                        end
                        i = i+1;
                    end
                elseif i < n && strcmp(s(i:i+1),'--')
                    i = i+2;
                    while i <= n && s(i) ~= newline
                        i = i+1;
                    end
                elseif i < n && strcmp(s(i:i+1),'/*')
                    i = i+2;
                    while i < n && ~strcmp(s(i:i+1),'*/')
                        i = i+1;
                    end
                    i = i+1;
                elseif c == '?'
                    if i < n && isstrprop(s(i+1),'digit')
                        error("ANA:DB:InvalidParameter","Numbered SQL parameters are unsupported.")
                    end
                    pos(end+1) = i;
                end
                i = i+1;
            end
            if numel(pos) ~= numel(varargin)
                error("ANA:DB:ParameterCount","Expected %d values, received %d.",numel(pos),numel(varargin))
            end
            query = "";
            first = 1;
            for k = 1:numel(pos)
                query = query + string(s(first:pos(k)-1)) + obj.escape(varargin{k});
                first = pos(k)+1;
            end
            query = query + string(s(first:end));
        end

        function escaped = escape(obj,value)
            %ESCAPE Convert a MATLAB value to a SQLite expression.
            % Empty values (except empty char text), missing values and
            % nonfinite numbers become NULL. Vectors become SQL lists.
            % Matrices and higher-dimensional arrays are rejected.
            % Datetimes are UTC text with milliseconds and a Z suffix.
            % Unzoned datetimes are interpreted in the system time zone.
            if isempty(value) && ~ischar(value)
                escaped = "NULL";
                return
            end
            if ~ischar(value) && ~isscalar(value)
                if ~isvector(value)
                    error("ANA:DB:InvalidValue","SQL lists require vectors.")
                end
                parts = strings(1,numel(value));
                for k = 1:numel(value)
                    if iscell(value)
                        parts(k) = obj.escape(value{k});
                    else
                        parts(k) = obj.escape(value(k));
                    end
                end
                escaped = "(" + join(parts,", ") + ")";
                return
            end
            if iscell(value)
                escaped = obj.escape(value{1});
                return
            elseif isnumeric(value)
                mustBeReal(value);
                if ~isfinite(value)
                    escaped = "NULL";
                elseif isinteger(value)
                    escaped = string(value);
                else
                    escaped = string(sprintf('%.17g',double(value)));
                end
                return
            elseif islogical(value)
                escaped = string(double(value));
                return
            elseif isduration(value)
                escaped = obj.escape(seconds(value));
                return
            elseif isdatetime(value)
                if isnat(value)
                    escaped = "NULL";
                    return
                end
                if isempty(value.TimeZone)
                    value.TimeZone = ana.type.datetime.timezone();
                end
                value.TimeZone = 'UTC';
                value.Format = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'";
            elseif iscategorical(value) && isundefined(value)
                escaped = "NULL";
                return
            end
            str = string(value);
            if ~isscalar(str)
                error("ANA:DB:InvalidValue","Expected scalar SQL text.")
            end
            if ismissing(str)
                escaped = "NULL";
            elseif contains(str,char(0))
                error("ANA:DB:InvalidValue","SQL text cannot contain NUL characters.")
            else
                escaped = "'" + replace(str,"'","''") + "'";
            end
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
