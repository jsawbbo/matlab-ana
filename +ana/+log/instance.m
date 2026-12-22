classdef instance
    %ana.log.instance Logging destination and registration management.
    %
    %   Each instance associates an ana.io.writer with a severity threshold.
    %   Registered instances receive messages independently of the command
    %   window threshold.
    %
    %   ana.log.instance.set(level) sets the command window threshold.
    %   ana.log.instance.set(level,item) sets matching instance thresholds.
    %   w = ana.log.instance.add(...) registers and returns a writer.
    %   ana.log.instance.remove(item) unregisters matching instances.
    %
    %   Item identifies a writer by handle or by its Tag. All matching
    %   registrations are affected. Management is disabled in fallback mode.
    %
    %   See also: ana.log.message, ana.log.level, ana.io.writer

    properties (SetAccess = protected)
        Writer (1,1) ana.io.writer  % Output destination.
        Level (1,1) ana.log.level   % Minimum severity.
    end

    methods(Static)
        function set(level,item)
            %SET        Set command window or registered instance threshold.
            %
            %   set(level) sets the command window threshold.
            %   set(level,item) sets all thresholds matching a writer or tag.
            %   An empty item selects the command window.
            %
            arguments
                level (1,1) ana.log.level
                item = []
            end

            sess = session();
            if isstruct(sess)
                return
            end

            if isempty(item)
                sess.LogLevel = level;
            else
                idx = ana.log.instance.find(item,sess.LogInstances);
                for k = find(idx(:)).'
                    sess.LogInstances{k}.Level = level;
                end
            end
        end

        function writer = add(location,permission,options)
            %ADD        Register and return a logging writer.
            %
            %   w = add() registers an in-memory writer.
            %   w = add(location,permission) constructs an ana.io.writer.
            %   w = add(writer) registers an existing writer unchanged.
            %
            % Options:
            %   Tag     Identification tag for a newly constructed writer.
            %   Level   Minimum severity (default INFO).
            %
            % Permission and Tag apply only to newly constructed writers.
            % Returns [] in fallback mode without opening a destination.
            %
            arguments
                location = []
                permission = "w";

                options.Tag string {mustBeScalarOrEmpty} = []
                options.Level (1,1) ana.log.level = ana.log.level.INFO
            end

            writer = [];
            sess = session();
            if isstruct(sess)
                return
            end

            if isa(location,'ana.io.writer')
                writer = location;
            else
                writer = ana.io.writer(location,permission,Tag=options.Tag,Indentation=8);
            end

            sess.LogInstances{end+1} = ana.log.instance(writer,options.Level);
        end

        function remove(item)
            %REMOVE     Unregister all instances matching a writer or tag.
            %
            %   Does not explicitly delete the associated writers.
            %
            sess = session();
            if isstruct(sess)
                return
            end

            idx = ana.log.instance.find(item,sess.LogInstances);
            sess.LogInstances(idx) = [];
        end
    end

    methods (Static, Access = private)
        function idx = find(item,instances)
            %FIND       Return logical indices of matching registrations.
            if isa(item,'ana.io.writer')
                idx = cellfun(@(x) x.Writer == item, instances);
            else
                idx = cellfun(@(x) strcmp(x.Writer.Tag,item), instances);
            end
        end
    end

    methods
        function obj = instance(writer,level)
            %INSTANCE   Associate a writer with a severity threshold.
            %
            %   Construction alone does not register the instance.
            %
            arguments
                writer (1,1) ana.io.writer
                level (1,1) ana.log.level = ana.log.level.INFO
            end
            obj.Writer = writer;
            obj.Level = level;
        end

        function write(obj, level, text)
            %WRITE      Deliver formatted text if severity meets threshold.
            %
            %   Text is passed literally to the writer.
            %
            arguments
                obj ana.log.instance
                level (1,1) ana.log.level
                text (1,1) string
            end

            if obj.Level <= level
                obj.Writer.put('%s', text);
            end
        end
    end
end
