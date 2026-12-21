% File format support.
%
% Reading and writing
%   ini      - Read and write INI settings and sections.
%   yaml     - Read and write YAML documents.
%
% Reading
%   dlc      - Read DeepLabCut tracking data from CSV files.
%   svg      - Extract layers from SVG files.
%   xml      - Read XML documents into MATLAB structures.
%
% The INI and YAML packages provide load and save for files, and parse
% and dump for text in memory. For example, ana.file.yaml.load(filename)
% reads a file, while ana.file.yaml.parse(text) parses a string.
%
% See also ana.file.dlc.readcsv, ana.file.svg.load, ana.file.xml.load
