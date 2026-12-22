classdef input < handle
    %ana.ui.input       Figure-level mouse and keyboard input dispatcher.
    %
    % Syntax:
    %   dispatcher = ana.ui.input(handle,event,callback)
    %   dispatcher = ana.ui.input(handle,event,callback,Name=Value,...)
    %
    % Registers a callback for a graphics object within a figure. The
    % dispatcher is shared by registrations within that figure and stored
    % in its UserData. Installing it replaces the figure's window mouse
    % and keyboard callbacks and any previous non-dispatcher UserData.
    %
    % Callbacks receive three arguments: source, event and dispatcher.
    % Mouse events are routed using the hit object and its ancestors;
    % keyboard events are selected by event name.
    %
    % Event names (without the Window prefix):
    %   MouseMotion    Mouse movement.
    %   MousePress     Mouse button press.
    %   MouseRelease   Mouse button release.
    %   ScrollWheel    Mouse wheel movement.
    %   KeyPress       Key press.
    %   KeyRelease     Key release.
    %
    % Event matching uses the actual MATLAB event.EventName with the
    % Window prefix added to the registered name.
    %
    % Options:
    %   Auto       Remove a failing mouse callback (default: true).
    %   Hover      Enable motion dispatch without a pressed button
    %              for the figure (default: false).
    %   Replace    Replace an existing registration for the same object
    %              and event (default: false).
    %
    % Button and Hit expose mouse state; Shift, Control and Alt expose
    % modifier state. Modifier key events update state rather than
    % invoking registered keyboard callbacks.
    %
    % clear() removes registrations but leaves the dispatcher installed.
    % unregister() and deletion cleanup currently contain obsolete class
    % references and require revision.
    %
    properties (SetAccess = protected)
        Button = []             % Mouse button currently pressed.
        Hit = []                % Object under the mouse pointer.
                                % Note: this is only updated when a mouse event occurs.

        % Modifier keys:
        Shift    (1,1) logical = false
        Control  (1,1) logical = false
        Alt      (1,1) logical = false
    end

    properties (Hidden, SetAccess = private)
        Figure (1,1) matlab.ui.Figure           % The figure we're dispatching input events for.
        Callbacks (1,:) struct = struct(...     % List of callbacks.
            handle={}, ...
            event={}, ...
            callback={},...
            auto={},...
            hover={})
        Hover = false                           % Handle mouse motion without button pressed.
    end

    methods (Hidden)
        function dispatchMouseMotion(obj, src, event)
            if isempty(obj.Button) && ~obj.Hover
                return
            end

            obj.Hit = hittest(obj.Figure);
            if isempty(obj.Hit)
                return
            end
            
            obj.dispatchMouse(src,event);
        end

        function dispatchMousePress(obj, src, event)
            obj.Button = event.Source.SelectionType;

            obj.Hit = hittest(obj.Figure);
            if isempty(obj.Hit)
                return
            end

            obj.dispatchMouse(src,event);
        end

        function dispatchMouseRelease(obj, src, event)
            obj.Button = [];

            obj.dispatchMouse(src,event);
        end

        function dispatchMouseScroll(obj, src, event)
            obj.Hit = hittest(obj.Figure);
            if isempty(obj.Hit)
                return
            end

            obj.dispatchMouse(src,event);
        end

        function dispatchKeyPress(obj, src, event)
            switch event.Key
                case 'shift'
                    obj.Shift = true;
                case 'control'
                    obj.Control = true;
                case 'alt'
                    obj.Alt = true;
                % case 'escape'
                otherwise
                    idx = find([obj.Callbacks(:).event] == event.EventName);
                    for i = idx
                        obj.Callbacks(i).callback(src,event,obj);
                    end
            end
        end

        function dispatchKeyRelease(obj, src, event)
            switch event.Key
                case 'shift'
                    obj.Shift = false;
                case 'control'
                    obj.Control = false;
                case 'alt'
                    obj.Alt = false;
                % case 'escape'
                otherwise
                    idx = find([obj.Callbacks(:).event] == event.EventName);
                    for i = idx
                        obj.Callbacks(i).callback(src,event,obj);
                    end
            end
        end

        function dispatchMouse(obj, src, event)
            handle = obj.Hit;
            if isempty(handle)
                return
            end

            % find object, that wants to receive callbacks
            idx = [];
            try
                while isempty(idx)
                    idx = find([obj.Callbacks(:).handle] == handle);
                    if isempty(idx)
                        if isprop(handle,"Parent")
                            handle = handle.Parent;
                        else
                            return
                        end
                    end
                end
            catch
            end
            if isempty(idx)
                return
            end

            % select callback by event name
            cur = find([obj.Callbacks(idx).event] == event.EventName);
            if isempty(cur) 
                return
            elseif numel(cur) > 1
                warning("multiple callbacks for the same event registered")
                cur = cur(1);
            end
            idx = idx(cur);

            % run callback
            try 
                obj.Callbacks(idx).callback(src, event, obj);
            catch ME
                if obj.Callbacks(idx).auto
                    obj.Callbacks(idx) = []; % remove offending callback
                else
                    warning('Callback execution failed: %s', ME.message);
                end
            end
        end
    end

    methods
        function obj = input(handle, event, callback, options)
            %INPUT          Install or reuse a figure dispatcher and register a callback.
            %
            arguments
                handle (1,1) matlab.graphics.Graphics
                event (1,1) string
                callback (1,1) function_handle
                options.Auto (1,1) {mustBeNumericOrLogical} = true
                options.Hover (1,1) {mustBeNumericOrLogical} = false
                options.Replace (1,1) {mustBeNumericOrLogical} = false
            end

            % find associated figure window, install input handler
            fig = ancestor(handle,'figure');
            if isempty(fig)
                % During loading of apps in the App Designer the setup() function of 
                % the components are called. To avoid the warning, use
                %
                %     if isempty(ancestor(comp,'figure')
                %         return
                %     end
                %
                % before.
                warning("ANA:UiInput:NoFigure", "No associated figure window found.")
                return
            end
            
            if isa(fig.UserData, 'ana.ui.input')
                obj = fig.UserData;
            else
                obj.Figure = fig;
                fig.UserData = obj;

                fig.WindowButtonDownFcn = @obj.dispatchMousePress;
                fig.WindowButtonUpFcn = @obj.dispatchMouseRelease;
                fig.WindowButtonMotionFcn = @obj.dispatchMouseMotion;
                fig.WindowScrollWheelFcn = @obj.dispatchMouseScroll;

                fig.WindowKeyPressFcn = @obj.dispatchKeyPress;
                fig.WindowKeyReleaseFcn = @obj.dispatchKeyRelease;
            end

            % sanity check
            idx = find([obj.Callbacks(:).handle] == handle);
            if ~isempty(idx)
                cur = find([obj.Callbacks(idx).event] == "Window"+event);
                if ~isempty(cur) 
                    if options.Replace
                        idx = idx(cur);
                        obj.Callbacks(idx) = [];
                    else
                        error("Callback for '%s' for given handle already installed.", event);
                    end
                end
            end

            % book keeping
            obj.Hover = obj.Hover | options.Hover;
            obj.Callbacks(end+1) = struct(...
                handle=handle,...
                event="Window"+event,...
                callback=callback,...
                auto=options.Auto,...
                hover=options.Hover);
        end

        function clear(obj)
            %CLEAR    Remove registrations and disable hover dispatch.
            obj.Callbacks = struct(handle={},event={},callback={},auto={},hover={});
            obj.Hover = false;
        end        

        function delete(obj)
            %DELETE Intended to detach the dispatcher from its figure.
            if ~ishandle(obj.Figure)
                return
            end

            % clear UserData if this dispatcher owns it
            if isa(obj.Figure.UserData, 'ana.ui.input') && ...
                    obj.Figure.UserData == obj
                obj.Figure.UserData = [];
            else
                return
            end

            % remove figure callbacks
            events = ["ButtonDown", "ButtonUp", "ButtonMotion", "ScrollWheel","KeyPress","KeyRelease"];
            for ev = events
                field = "Window" + ev + "Fcn";
                obj.Figure.(field) = [];
            end
        end
    end

    methods (Static)
        function unregister(handle)
            %UNREGISTER     Intended to remove registrations for a graphics handle.

            fig = ancestor(handle,'figure');
            if isempty(fig)
                return
            end

            obj = fig.UserData;
            if ~isa(obj, 'ana.ui.input')
                return
            end
            
            obj.Callbacks = obj.Callbacks([obj.Callbacks(:).handle] ~= handle);
            obj.Hover = any([obj.Callbacks(:).hover]);
        end
    end
end
