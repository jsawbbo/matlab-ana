% Session logging.
%
% Configuration
%   instance  - Manage logging destinations and severity thresholds.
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
% The command window and registered instances have independent severity
% thresholds. Additional destinations use ana.io.writer.
