classdef instance
    %INSTANCE       undefined
    %
    %   undefined
    %

    properties (SetAccess = protected)
        Writer (1,1) ana.io.writer
        Level (1,1) ana.log.level
    end

    methods(Static)
        function set(level,item)
            %SET        FIXME
            %
            arguments
                level (1,1) ana.log.level
                item
            end

            sess = session();
            if isempty(tag)
                sess.LogLevel = level;
            else
                if isa(item,'ana.io.writer')
                    idx = cellfun(@(x) strcmp(x.Writer, item), sess.LogInstances);
                else
                    idx = cellfun(@(x) strcmp(x.Writer.Tag, item), sess.LogInstances);
                end

                if ~isempty(idx)
                    sess.LogInstances{idx}.Level = level;
                end
            end
        end

        function writer = add(location,permission,options)
            %ADD    
            arguments
                location = []
                permission = "w";

                options.Tag string {mustBeScalarOrEmpty} = []
                options.Level (1,1) ana.log.level = ana.log.level.INFO
            end

            writer = ana.io.writer(location,permission,Tag=options.Tag);
            
            sess = session();
            sess.LogInstances{end+1} = ana.log.instance(writer,options.Level);
        end

        function remove(item)
            %REMOVE 
            %
            sess = session();

            if isa(item,'ana.io.writer')
                idx = cellfun(@(x) strcmp(x.Writer, item), sess.LogInstances);
            else
                idx = cellfun(@(x) strcmp(x.Writer.Tag, item), sess.LogInstances);
            end

            sess.LogInstances(idx) = [];
        end
    end

    methods
        function obj = instance(writer,level)
            %INSTANCE       Create an instance of this class.
            %
            arguments
                writer (1,1) ana.io.writer
                level (1,1) ana.log.level = ana.log.level.INFO
            end
            obj.Writer = writer;
            obj.Level = level;
        end

        function write(obj, level, text)
            %WRITE      Write text to log instance.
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