function [layers,raw] = load(filename)
    %ANA.FILE.SVG.LOAD Load an SVG file.
    %
    %   Return top-level SVG groups as a cell array of XML nodes and
    %   the complete XML document as the optional second output.
    %   Non-element nodes are ignored during layer extraction.
    %
    arguments
        filename = []
    end

    % prepare and load XML data
    layers = [];
    raw = [];
    
    if isempty(filename)
        [file,location] = uigetfile('*.svg', 'Select SVG...');
        if isnumeric(file)
            return
        end
        filename = fullfile(location,file);
    end
    
    raw = ana.file.xml.load(filename);
    for k = 1:numelChildren(raw)
        child = raw(k);
        if child.Type == 1
            layers = extractLayers(child);
            return
        end
    end
    error("ANA:SVG:InvalidDocument","No SVG root element found.")
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski

function g = extractLayers(svg)
    assert(strcmp(svg.Name,'svg'), "not an SVG document");
    g = {};
    for i = 1:numelChildren(svg)
        if svg(i).Type == 1 && strcmp(svg(i).Name,'g')
            g{end+1} = convertLayer(svg(i));
        end
    end
end

function g = convertLayer(svg)
    g = svg;
end

function n = numelChildren(node)
    n = prod(size(node));
end
