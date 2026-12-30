function [valid, reason] = validate(value, type, rules)
    %ana.config.node.validate       Config value validation in leafs.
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
    % The validation rules depend on type:
    % - logical
    %
    %           shape: <matrix-shape>
    %
    % - integral,numeric:
    %
    %           shape: <matrix-shape>
    %           limits:
    %               min: <minimum-value>
    %               max: <maximum-value>
    %
    %
    % - string
    %
    %   TBD
    %
    % - quantity
    %
    %           shape: <matrix-shape>
    %           unit: <unit-of-the-quantity> 
    %
    % - category:
    %
    %           - value: <matlab-value>
    %             label: <dispay-label>
    %

    %See: ana.config.node.leaf
    valid = true;
    reason = [];

    if isempty(type) || strcmp(type,"*")
        type = ana.config.typeid(value);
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
                [valid,reason] = checkshape(value,rules.shape);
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
    valid = true; %FIXME
    reason = [];
end
