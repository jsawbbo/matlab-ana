classdef (Sealed) db < ana.concept.singleton
    %ana.object.db      Object database.
    %   
    % FIXME
    %

    %% PROPERTIES
    properties (Access = private)
        Sql = []
    end

    properties(Constant)
        Version = 1
    end

    %% SINGLETON
    methods (Access = protected)
        function [obj,created] = instance(obj)
            persistent singleton

            if ~isobject(singleton) || ~isvalid(singleton)
                created = true;
                obj.self();
                singleton = obj;
            else
                created = false;
                obj = singleton;
            end
        end
    end

    %% DATABASE 
    methods(Access = protected)
        function dbCreate(obj,sql)
            %DBCREATE   Create database (current version).
            %

            % create version table
            sql.execute(sprintf(...
                "CREATE TABLE db_version (" + ...
                "    version INTEGER PRIMARY KEY" + ...
                ");",obj.Version));

            sql.execute(...
                "INSERT INTO db_version (version) VALUES (?);", ...
                obj.Version);

            % Create object-location mapping
            sql.execute(...
                "CREATE TABLE objects (" + ...
                "    uuid     TEXT NOT NULL," + ...
                "    location TEXT NOT NULL," + ...
                "    PRIMARY KEY (uuid, location)" + ...
                ");");
        end

        function dbOpen(obj,sql)
            %DBOPEN     Open and migrate database to a newer version if necessary.
            %

            result = sql.fetch('SELECT version FROM db_version');
            ver = result.version;
            
            if ver == obj.Version
                return
            end
        end
    end

    %% PUBLIC
    methods
        function obj = db()
            %DB     Create a singleton instance of this class.
            %
            [obj,instance] = obj.instance();
            if instance
                try
                    % create or connect sql database
                    cfgdir = ana.os.paths("configdir");
    
                    obj.Sql = ana.db.sqlite(File=cfgdir/"objects.db", ...
                        AutoCommit=true, ...
                        OnCreate=@(sql) obj.dbCreate(sql), OnOpen=@(sql) obj.dbOpen(sql));
                catch me
                    delete(obj)
                    rethrow(me)
                end
            end
        end
    end

    methods
        function result = find(obj,uuid)
            %FIND   Find location by UUID.
            %
            arguments
                obj ana.object.db
                uuid ana.type.uuid {mustBeScalarOrEmpty} = []
            end

            if isempty(uuid)
                result = obj.Sql.fetch(...
                    "SELECT * FROM objects");
            else
                result = obj.Sql.fetch(...
                    "SELECT * FROM objects WHERE uuid = ?", string(uuid));
            end
        end

        function set(obj,uuid,location,options)
            %SET    Set uuid to location mapping.
            %
            arguments
                obj ana.object.db
                uuid (1,1) ana.type.uuid
                location 
                options.AllowResolved (1,1) logical = false
            end

            % check location
            location = string(location);

            if ~isscalar(location) || ismissing(location) || strlength(location) == 0
                error("ANA:Object:InvalidLocation", ...
                    "Location must specify a single, nonempty path, URL or URN.")
            end
            
            if ~isscalar(location) || ismissing(location) || strlength(location) == 0
                error("ANA:Object:InvalidLocation", ...
                    "Location must be a nonempty scalar string.")
            end

            if startsWith(location, "urn:", IgnoreCase=true)
                location = ana.type.urn(location);
            elseif ~isempty(regexp(location, '^[a-zA-Z][a-zA-Z0-9+.-]*://', 'once'))
                location = ana.type.url(location);
            else
                location = ana.fs.path(location);

                if ~location.isalias()
                    if ~location.isabsolute()
                        error("ANA:Object:InvalidLocation", ...
                            "Location cannot be a relative path.")
                    elseif ~options.AllowResolved
                        error("ANA:Object:InvalidLocation", ...
                            "Location must start with an alias.")
                    end
                end
            end            

            % insert into or update database
            obj.Sql.execute(...
                "INSERT OR REPLACE INTO objects (uuid,location) VALUES (?, ?)", ...
                string(uuid), string(location));
        end
    end
end
% Copyright (C) 2026 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
