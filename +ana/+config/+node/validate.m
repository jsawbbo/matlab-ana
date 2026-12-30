function [valid, reason] = validate(value, type, rules)
    %ana.config.node.validate       Config value validation in leaves.
    %
    % This function validates values in the configuration based on the 
    % meta information given in a scheme.
    %
    % Syntax:
    %   [valid, reason] = validate(value, type, rules)
    %
    % with the actual value to be assigned, its expected type and the
    % validation rules. Rules are defined in the configuration <a href="https://github.com/jsawbbo/matlab-ana/blob/main/scheme/README.md">scheme</a> as
    %
    %   meta:
    %       rules:
    %           <validation rules>
    % 
    % Unset numeric-like leaves ([]) are permitted; required contents are
    % checked separately by the node. The validation rules depend on type:
    % - logical
    %
    %           shape: <shape>
    %
    % - integral,numeric:
    %
    %           shape: <shape>
    %           limits:
    %               min: <minimum-value>
    %               max: <maximum-value>
    %
    % - quantity
    %
    %           shape: <shape>
    %           unit: <unit-of-the-quantity> 
    %
    % - category:
    %
    %           - value: <matlab-value>
    %             label: <display-label>
    %
    % Shape is "scalar", a vector length [n], or matrix extents [m,n].
    % A null extent is unrestricted. A vector may have either orientation;
    % matrix extents follow YAML nesting order (rows, columns).
    % For quantities, shape constrains the numerical Value, and unit
    % constrains the physical dimension (not the unit representation).
    %
    % See also: ana.config.node.leaf, ana.units.quantity
    valid = true;
    reason = [];

    if isempty(type) || strcmp(type,"*")
        type = ana.config.typeid(value);
    end

    % Unset values are handled by completeness checking, not shape rules.
    if isequal(value,[]) && any(strcmp(type,["logical","integral","numeric","quantity"]))
        return
    end

    switch (type)
        case "logical"
            if isfield(rules,"shape")
                [valid,reason] = checkshape(value,rules.shape);
                if ~valid
                    return
                end
            end

        case {"integral","numeric"}
            if isfield(rules,"shape")
                [valid,reason] = checkshape(value,rules.shape);
                if ~valid
                    return
                end
            end

            if isfield(rules, "limits")
                if isfield(rules.limits, "min") && any(value < rules.limits.min, "all")
                    valid = false;
                    reason = "Value is below the minimum.";
                    return
                end
                if isfield(rules.limits, "max") && any(value > rules.limits.max, "all")
                    valid = false;
                    reason = "Value exceeds the maximum.";
                    return
                end
            end

        case "string"

        case "quantity"
            if isfield(rules,"unit")
                valid = (value.Unit.basis() == ana.units.unit(rules.unit).basis());
                if ~valid
                    reason = sprintf("Unit '%s' does not match '%s'.", string(value.Unit), rules.unit);
                    return
                end
            end
            if isfield(rules,"shape")
                [valid,reason] = checkshape(value.Value,rules.shape);
                if ~valid
                    return
                end
            end

        case {"category"}
            assert(isstruct(rules), "Expected rules to be a (1,:) struct.")

            for k = 1:numel(rules)
               if strcmp(rules(k).value, value)
                   return
               end
            end

            valid = false;
            reason = sprintf("Invalid category '%s'.", string(value));

        otherwise
            % ignored
    end
end

function [valid,reason] = checkshape(value,shape)
    %CHECKSHAPE   Check a scalar, vector or matrix shape constraint.
    %
    % A YAML sequence of one extent may arrive as a numeric scalar.
    % Sequences containing null are represented as cells.
    valid = false;
    reason = "Invalid shape rule: expected scalar or one or two nonnegative integer or null extents.";

    if (isstring(shape) && isscalar(shape)) || (ischar(shape) && isrow(shape))
        if ~strcmp(shape,"scalar")
            return
        end
        valid = isscalar(value);
    else
        if ~(isnumeric(shape) || iscell(shape)) || ...
                ~isvector(shape) || isempty(shape) || numel(shape) > 2
            return
        end
        if isnumeric(shape)
            shape = num2cell(shape);
        end

        extents = nan(1,numel(shape));
        for k = 1:numel(shape)
            extent = shape{k};
            if isequal(extent,[])
                continue
            end
            if ~isnumeric(extent) || ~isscalar(extent) || ~isreal(extent) || ...
                    ~isfinite(extent) || extent < 0 || extent ~= fix(extent)
                return
            end
            extents(k) = double(extent);
        end

        if isscalar(extents)
            % Vectors have no prescribed row/column orientation.
            valid = (isvector(value) || isequal(size(value),[0 0])) && ...
                    (isnan(extents) || numel(value) == extents);
        else
            valid = ismatrix(value) && all(isnan(extents) | size(value) == extents);
        end
    end

    if valid
        reason = [];
    else
        reason = "Value does not match the required shape.";
    end
end

