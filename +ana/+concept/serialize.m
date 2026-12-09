classdef (Abstract,HandleCompatible) serialize
    %ana.concept.serialize      Base class for serializable objects.
    %

    % ChatGPT:
    % (y) A natural addition to `ana.concept`.
    % 
    % I would distinguish between the serialization contract and the convenience methods:
    % 
    %     | Method         | Responsibility                                                    |
    %     | -------------- | ----------------------------------------------------------------- |
    %     | `serialize_()` | Abstract method implementing serialization to an `ana.io.writer`. |
    %     | `dump()`       | Serialize to a string.                                            |
    %     | `disp()`       | Serialize to the command window.                                  |
    %     | `display()`    | Provide MATLAB's named variable display.                          |
    % 
    %     The derived class would only need to implement `serialize_()`.
    % 
    %     Two considerations for the TODO:
    % 
    %         - Declare the class `(Abstract, HandleCompatible)` so that both value and handle classes can inherit from it.
    %         - Keep YAML-specific semantics out of the abstraction. Serialization could equally produce JSON, XML or another textual representation.
    % 
    %         The only conceptual question is whether `disp()` should necessarily use serialization. For configuration nodes this makes perfect sense, but other serializable objects might benefit from a more compact human-readable representation. An overridable default implementation would accommodate both.
    % 
    %         Definitely worth extracting once you encounter another implementation of this pattern. No need to derail the branch refactoring just yet. xD
           

    %TODO: see ana.config (serialize_(), dump(), disp(), display())
end