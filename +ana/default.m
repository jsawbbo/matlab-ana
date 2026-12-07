classdef default
    %ana.default ANA built-in defaults.

    properties (Constant)
        Indentation = 4             % Structured file indentation (such as for YAML).
        YAMLStyle = "block"         % YAML output style ("flow", "block" or "auto").
        Unicode = true              % Use UNICODE features (such as with units).
    end
end