% File format support.
%
% Format-specific reading, writing and conversion of file contents.
% Common interfaces for particular kinds of data are provided by the
% respective domain packages rather than by the file format packages.
%
% Reading and writing
%   ini      - Read and write INI settings and sections.
%   yaml     - Read and write YAML documents.
%
% Reading
%   svg      - Extract layers from SVG files.
%   xml      - Read XML documents into MATLAB structures.
%
% Rendering
%   markdown - Convert Markdown to HTML fragments or plain text.
%
% Naming conventions
%   load     - Read and decode file contents.
%   save     - Encode and write file contents.
%   parse    - Decode an in-memory representation.
%   dump     - Encode into an in-memory representation.
%   info     - Retrieve metadata without loading the complete contents.
%   reader   - Stateful, incremental or random-access reading.
%   writer   - Stateful or incremental writing.
%
% Individual format packages provide only the operations appropriate
% to their format. These conventions do not imply a common base class.
%
% For example, ana.file.yaml.load(filename) reads a file, while
% ana.file.yaml.parse(text) parses a string.
%
% See also ana.file.ini.load, ana.file.yaml.load, ana.file.svg.load,
%          ana.file.xml.load, ana.file.markdown.html, ana.file.markdown.text
