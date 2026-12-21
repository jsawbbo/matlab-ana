% Database access.
%
% Classes
%   sqlite   - Open or create a SQLite database and run SQL statements.
%
% Base class
%   sql      - Base class for SQL statement formatting and value escaping.
%
% Use ana.db.sqlite(File=filename) to connect during construction, or
% call connect on an existing instance. Use fetch to retrieve query
% results and execute for statements that do not return rows.
