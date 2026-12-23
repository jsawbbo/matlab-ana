function res = load(filename)
    %ANA.FILE.XML.LOAD Load an XML document into an XML node tree.
    %
    % The document node is named after the filename. Child order, text
    % whitespace, comments and processing instructions returned by
    % xmlread are retained. This is a DOM-derived representation, not
    % a byte-for-byte representation of the original XML source.
    % Without a filename, prompt for a file; cancellation returns [].
    %
    % See also ana.file.xml.node, xmlread.
    arguments
        filename = []
    end

    res = [];
    if isempty(filename)
        [file,location] = uigetfile('*.xml','Select XML...');
        if isnumeric(file)
            return
        end
        filename = fullfile(location,file);
    end

    doc = xmlread(char(string(filename)));
    res = makeNode(doc);
    res.Name = filename;
end

function node = makeNode(dom)
    name = char(dom.getNodeName);
    type = double(dom.getNodeType);
    attributes = dictionary();
    if dom.hasAttributes
        items = dom.getAttributes;
        for k = 1:items.getLength
            item = items.item(k-1);
            attributes(string(char(item.getName))) = string(char(item.getValue));
        end
    end

    if any(type == [1 5 6 9 10 11 12]) || dom.hasChildNodes
        items = dom.getChildNodes;
        children = cell(1,items.getLength);
        for k = 1:numel(children)
            children{k} = makeNode(items.item(k-1));
        end
        node = ana.file.xml.node(Name=name,Type=type, ...
            Attributes=attributes,Children=children);
    else
        value = dom.getNodeValue;
        node = ana.file.xml.node(Name=name,Type=type, ...
            Attributes=attributes,Data=char(value));
    end
end
% Copyright (C) 2026-2027 MPI f. Neurobiol. of Behavior — caesar
% SPDX-License-Identifier: GPL-3.0-or-later
% Author(s):
%   Jürgen "George" Sawinski
