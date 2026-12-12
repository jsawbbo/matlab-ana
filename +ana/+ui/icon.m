function res = icon(name, hfigure)
    %ana.ui.icon        Locate an icon in the ANA resources directory.
    %
    % Syntax:
    %   res = ana.ui.icon(name)
    %   res = ana.ui.icon(name,hfigure)
    %
    %   Returns the absolute filename of an icon as a scalar string.
    %   The name is relative to the toolbox's resources/icons directory
    %   and may include subdirectories and an explicit file extension.
    %
    %   If a figure with a Theme property is supplied, its base color
    %   style determines the theme-specific icon directory (light or
    %   dark). Otherwise, the light style is used.
    %
    %   Icons are searched first in the theme-specific directory, then
    %   in the generic icon directory. Within each directory, the name
    %   is tried as supplied, followed by the .png and .svg extensions.
    %   If no matching file is found, the generic ANA icon (ana.png)
    %   is returned instead.
    %
    % Examples:
    %   filename = ana.ui.icon("dialog/info");
    %   app.Image.ImageSource = ana.ui.icon("dialog/warning",app.UIFigure);
    %
    % See also: ana.ui.dialog, ana.os.paths, uiimage
    arguments
        name (1,1) string
        hfigure = []
    end

    style = "light";
    if ~isempty(hfigure) && isprop(hfigure,'Theme')
        style = string(hfigure.Theme.BaseColorStyle);
    end
    
    toolboxdir = ana.os.paths('toolboxdir');
    iconsdir = toolboxdir / "resources" / "icons";

    res = string(iconsdir / "ana.png");

    styles = [style + "/",""];
    for sty = styles
        extensions = ["",".png",".svg"];
        for ext = extensions
            tmp = iconsdir / (sty + name + ext);
            if isfile(tmp)
                res = string(tmp);
                return
            end
        end
    end
end