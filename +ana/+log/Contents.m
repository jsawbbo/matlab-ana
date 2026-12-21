% Session logging.
%
% Configuration
%   set       - Configure logging threshold and optional log file.
%   level     - Ordered logging severity levels.
%
% Logging functions (highest to lowest severity)
%   error     - Log an error without throwing an exception.
%   warn      - Log a warning.
%   notice    - Log noteworthy information.
%   status    - Log a status message.
%   info      - Log informational messages.
%   debug     - Log debugging information.
%   trace     - Log trace messages with caller stack information.
%
% General interface
%   message   - Log a formatted message at a specified level.
%
% Logging functions accept sprintf-style formatting arguments.
% Messages below the session's configured threshold are suppressed.
% Output is directed to the command window and optionally to a file.
