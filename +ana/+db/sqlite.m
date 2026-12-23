classdef sqlite < ana.db.sql
    %ana.db.sqlite      Open or create a SQLite database and execute SQL.
    %
    % Handle wrapper around MATLAB's SQLite connection. Construct with
    % File=filename to connect immediately, or call connect() later.
    % Connections are configured for WAL journaling, foreign keys,
    % NORMAL synchronous mode and a 1000 ms busy timeout.
    %
    % Example:
    %   db = ana.db.sqlite(File="example.db");
    %   db.execute("CREATE TABLE IF NOT EXISTS items (id INTEGER)");
    %   db.execute("INSERT INTO items VALUES (?)", 42);
    %   rows = db.fetch("SELECT * FROM items WHERE id = ?", 42);
    %
    % fetch and execute use textual placeholder substitution (see
    % ana.db.sql), not prepared statements. Both retry busy/locked
    % errors with exponential backoff and jitter, up to ten attempts.
    % The connection is closed when the wrapper is deleted.
    %
    % See also: ana.db.sql

    %% PROPERTIES
    properties (Access = private)
        Sql = []
    end

    %% CONSTRUCTOR
    methods
        function obj = sqlite(options)
            %SQLITE     Create an instance of this class.
            %
            % Syntax:
            %   obj = ana.db.sqlite();
            %   obj = ana.db.sqlite(options...);
            %
            % Options:
            %   File <file-name>            Open or create data-base with given file name.
            %   AutoCommit <boolean>        Enable automatic commits (default: true).
            %   OnCreate <function>         Callback receiving the wrapper after creation.
            %   OnOpen <function>           Callback receiving the wrapper after opening.
            %
            arguments
                options.File (1,1) string = ''
                options.AutoCommit = true
                options.OnCreate = @(sql) []
                options.OnOpen = @(sql) []
            end

            if ana.string.hastext(options.File)
                obj.connect(options.File, ...
                    AutoCommit=options.AutoCommit, ...
                    OnCreate=options.OnCreate, OnOpen=options.OnOpen);
            end
        end

        function delete(obj)
            %DELETE     Close the underlying connection if open.
            %
            if ~isempty(obj.Sql) && isopen(obj.Sql)
                close(obj.Sql);
            end
        end
    end

    %% PUBLIC
    methods
        function exists = connect(obj, dbfile, options)
            %CONNECT    Open an existing SQLite database or create a new one.
            %
            % Syntax:
            %   exists = obj.connect(filename);
            %   exists = obj.connect(filename, options...);
            %
            % Options:
            %   AutoCommit <boolean>        Enable automatic commits (default: true).
            %
            %   OnCreate <function>         Callback after creation.
            %   OnOpen <function>           Callback after opening.
            % Both callbacks receive this wrapper after connection setup.
            % Reconnecting closes the previous connection; commit pending
            % changes explicitly before reconnecting. Setup failure closes
            % the new connection.
            %
            % Returns:
            %   true if database existed, false if it was created.
            %
            arguments
                obj ana.db.sqlite
                dbfile (1,1) 
                options.AutoCommit = true
                options.OnCreate = @(obj) []
                options.OnOpen = @(obj) []
            end
            
            dbfile = ana.fs.path(dbfile);
            exists = isfile(dbfile);

            % Close the previous connection before opening another.
            if ~isempty(obj.Sql) && isopen(obj.Sql)
                close(obj.Sql);
            end
            obj.Sql = [];

            % create or connect
            if exists
                obj.Sql = sqlite(+dbfile,"connect");
            else
                obj.Sql = sqlite(+dbfile,"create");
            end

            % Configure pragmas outside a transaction.
            try
                obj.Sql.AutoCommit = 'on';
                obj.Sql.execute("PRAGMA journal_mode = WAL;");
                assert(strcmpi(obj.Sql.fetch("PRAGMA journal_mode;").journal_mode, "WAL"));

                obj.Sql.execute("PRAGMA foreign_keys = ON;");
                assert(obj.Sql.fetch("PRAGMA foreign_keys;").foreign_keys == true);

                obj.Sql.execute('PRAGMA synchronous = NORMAL;');
                assert(obj.Sql.fetch("PRAGMA synchronous;").synchronous == 1);

                obj.Sql.execute('PRAGMA busy_timeout = 1000;');
                assert(obj.Sql.fetch("PRAGMA busy_timeout;").timeout == 1000);

                % settings
                if ~options.AutoCommit
                    obj.Sql.AutoCommit = 'off';
                end

                % "on"...
                if exists
                    options.OnOpen(obj);
                else
                    options.OnCreate(obj);
                end
            catch me
                if ~isempty(obj.Sql) && isopen(obj.Sql)
                    close(obj.Sql);
                end
                obj.Sql = [];
                rethrow(me);
            end
        end

        function result = fetch(obj, fmt, varargin)
            %FETCH      Execute a query and return MATLAB SQLite query results.
            %   result = obj.fetch(sql, values...)
            % Values replace bare question marks outside quotes and comments.
            % Busy/locked errors are retried; other errors propagate.

            query = obj.statement(fmt,varargin{:});

            maxRetries = 10;
            baseDelay = 0.01;
            maxDelay = 1.0;

            for attempt = 1:maxRetries
                try
                    result = obj.Sql.fetch(query);
                    return;
                catch me
                    if attempt == maxRetries
                        rethrow(me);
                    end

                    if contains(me.message, 'busy') || ...
                            contains(me.message, 'locked') || ...
                            contains(me.message, 'database is locked')

                        % Calculate delay with exponential backoff
                        delay = min(baseDelay * (2^(attempt-1)), maxDelay);

                        % Add small random jitter to avoid collisions
                        delay = delay * (0.8 + 0.4 * rand());

                        fprintf('Database busy, retrying in %.3f seconds (attempt %d/%d)\n', ...
                            delay, attempt, maxRetries);

                        pause(delay);

                    else
                        % Other error - rethrow
                        rethrow(me);
                    end
                end
            end
        end

        function execute(obj,fmt,varargin)
            %EXECUTE    Execute SQL without returning query results.
            %   obj.execute(sql, values...)
            % Values replace bare question marks outside quotes and comments.
            % Busy/locked errors are retried; other errors propagate.

            query = obj.statement(fmt,varargin{:});

            maxRetries = 10;
            baseDelay = 0.01;
            maxDelay = 5.0;

            for attempt = 1:maxRetries
                try
                    obj.Sql.execute(query);
                    return;
                catch me
                    if attempt == maxRetries
                        rethrow(me);
                    end

                    if contains(me.message, 'busy') || ...
                            contains(me.message, 'locked') || ...
                            contains(me.message, 'database is locked')

                        % Calculate delay with exponential backoff
                        delay = min(baseDelay * (2^(attempt-1)), maxDelay);

                        % Add small random jitter to avoid collisions
                        delay = delay * (0.8 + 0.4 * rand());

                        fprintf('Database busy, retrying in %.3f seconds (attempt %d/%d)\n', ...
                            delay, attempt, maxRetries);

                        pause(delay);

                    else
                        % Other error - rethrow
                        rethrow(me);
                    end
                end
            end

        end

        function commit(obj)
            %COMMIT Commit the current transaction (AutoCommit=false).
            commit(obj.Sql);
        end

        function rollback(obj)
            %ROLLBACK Roll back the current transaction (AutoCommit=false).
            rollback(obj.Sql);
        end
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
