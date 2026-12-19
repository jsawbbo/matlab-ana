classdef (Abstract) singleton < handle
    %ana.concept.singleton          Concept class for singleton objects.
    %
    % Typical implementation:
    %
    %   classdef (Sealed) myclass < ana.concept.singleton
    %       methods (Access = protected)
    %           function [obj,created] = instance(obj)
    %               persistent singleton
    % 
    %               if ~isobject(singleton) || ~isvalid(singleton)
    %                   created = true;
    %                   obj.self();
    %                   singleton = obj;
    %               else
    %                   created = false;
    %                   obj = singleton;
    %               end
    %           end
    %       end
    % 
    %       methods (Access = protected)
    %           function destroy(obj)
    %               % finalization code...
    %               % (if empty, method does not have to be implemented)
    %           end
    %       end
    % 
    %       methods
    %           function obj = myclass()
    %              [obj,created] = obj.instance();
    %               if created
    %                   try
    %                       % initialization code...
    %                   catch me
    %                       delete(obj);
    %                       rethrow(me);
    %                   end
    %               end
    %           end
    %       end
    %   end    
    %
    % Note: 
    % Derived classes must not implement delete(). Instead, override
    % destroy() to perform singleton-specific cleanup. The delete()
    % method is responsible for distinguishing the actual singleton
    % instance from transient objects created during construction.
    %
    properties (Access = protected)
        SingletonInstance_ (1,1) logical = false
    end

    methods (Abstract, Access = protected)
        %INSTANCE   Retrieve singleton instance.
        % 
        [obj,created] = instance(obj)
    end

    methods (Hidden)
        function delete(obj)
            if obj.SingletonInstance_
                obj.destroy();
            end
        end
    end

    methods (Sealed, Access = protected)
        function self(obj)
            %SELF       Mark this object as the singleton instance.
            %
            arguments
                obj ana.concept.singleton
            end

            obj.SingletonInstance_ = true;
        end
    end

    methods (Access = protected)
        function destroy(obj)
            %DESTROY    Perform singleton-specific cleanup.
            %
            % This method must also support partially initialized objects,
            % as it may be invoked following a failed constructor.
            %
        end
    end
end