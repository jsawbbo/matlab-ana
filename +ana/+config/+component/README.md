# Configuration editor components (`ana.config.component`)

Configuration editor components provide the graphical representation of a
configuration file in `ana.config.ui`. They may be generated generically from a
scheme or implemented specifically for a particular configuration.

The main UI manages navigation, component lifetime and the application-wide
Apply, OK and Cancel actions. The components themselves are responsible for
presenting, editing, checking and applying their respective configuration data.

The interface described below is a convention, not an inheritance requirement.
This allows components to be implemented using MATLAB App Designer.

## Mandatory interface (from the main UI perspective)

### `initialize(obj, options)`

Initialize the component and associate it with the supplied `ana.config.file`
instance (`Config=config`), and, as well, set the change callback (`ChangedFcn=@()`). 
This method is called once by the main UI after creating the component. It is distinct 
from MATLAB's `setup()` method, which constructs the graphical contents of the component.

The component should retain the configuration instance and initialize its
editable contents from the configuration's current values.

### `refresh(obj)`

Refresh the presentation of the component. The main UI calls this method when
showing the component (`Visible = 'on'`). It may be used, for example, to update
indicators of the availability of filesystem locations.

Refreshing must not discard unapplied edits or modify the associated
configuration. Components that do not require refreshing may provide an empty
implementation.

### `apply(obj)`

Apply the edited contents to the associated configuration and save the
configuration file. This method is called by the main UI in response to Apply
or OK.

Errors should propagate to the main UI, which is responsible for reporting
failures. Applying a configuration does not imply a transaction spanning
multiple configuration files.

### `modified = check(obj)`

Check the current state of the component and return a scalar logical indicating
whether its edited contents differ from the associated configuration.

The method may additionally perform component-specific checks and update the
presentation (e.g. highlighting invalid entries or updating status indicators).
It must not commit edits to the configuration or save the file.

The main UI may call this method repeatedly. The first output argument must
always indicate modification, not validity. Further output arguments (e.g. a
validity indicator) may be introduced in the future; they are not currently
part of the mandatory interface.

## Recommended interface

The following methods are recommended for separating the graphical presentation
from the configuration data. They are primarily used internally by the
component, but may be public. The main UI does not require or call them directly.

### `data = export(comp)`

Return the values currently represented by the component in the same data
format as `ana.config.node.get()`, i.e. materialized values rather than
configuration nodes.

### `import(comp, data)`

Populate the component with the supplied materialized configuration values.
The method should accept the data returned by `config.get()` and replace the
editable contents of the component, without modifying the associated
configuration.

Using this pair of methods simplifies initialization, modification detection and
applying changes. It also permits testing the component independently of the
configuration hierarchy.

## Editing semantics

Until `apply()` is called, edits belong to the component and must not change the
live configuration. Cancel can therefore discard the components without having
to restore the configuration. Changes that have already been applied are not
undone by Cancel.

Modification detection should compare values using `ana.type.isequal()` rather
than comparing YAML representations. This avoids treating mapping key order or
representation differences (e.g. `struct` vs. `ana.type.dict`) as modifications.
This comparison assumes that the associated configuration is not independently
edited while the component is open; handling concurrent edits is not part of
this interface.

A general-purpose `reset()` method is deliberately not part of the GUI interface.

## Template

The following is a starting point for the editable properties and methods of an
App Designer component. The generated `setup()` and `update()` methods remain
under MATLAB's component lifecycle. Implement `export()` and `import()` for the
specific widgets before using the component; the placeholders deliberately
raise errors.

```matlab
    properties (Access = private)
        Config ana.config.file
        ChangedFcn (1,1) function_handle = @() [];
    end
    
    methods (Access = public)
        function initialize(comp, options)
            %INITIALIZE     Associate and initialize the configuration.
            arguments
                comp
                options.Config ana.config.file
                options.ChangedFcn = []
            end
    
            comp.Config = options.Config;
            comp.ChangedFcn = options.ChangedFcn;
    
            comp.import(comp.Config.get());
        end
    
        function refresh(comp)
            %REFRESH        Refresh the presentation, preserving edits.
            % Optional: update component-specific status indicators.
        end
    
        function apply(comp)
            %APPLY          Commit and save the edited configuration.
            comp.Config.set(comp.export());
            comp.Config.save();
        end
    
        function modified = check(comp)
            %CHECK          Check for modifications and update visual feedback.
            modified = ~ana.type.isequal(comp.export(), comp.Config.get());
            % Optional: check values and highlight invalid entries.
        end
    
        function data = export(comp)
            %EXPORT          Retrieve the values represented by the component.
            % TODO: Read the editable widget values.
            error('ANA:Config:NotImplemented', 'Component get() is not implemented.');
        end
    
        function import(comp, data)
            %IMPORT         Populate the component with configuration values.
            % TODO: Populate the editable widgets.
            error('ANA:Config:NotImplemented', 'Component set() is not implemented.');
        end
    end
```
