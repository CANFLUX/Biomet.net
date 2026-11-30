function WebCam_Picture(dateIn,siteID,netCam_Link,filePath)
% WebCam_Picture - take picture using a NetCam camera
%
% Inputs:
%   dateIn          -        date of when the picture is being taken
%   siteID          -
%   netCam_Link     -        link to the web cam image
%   filePath        -        output file path (usually Sites folder)
%
%  Function takes a picture, puts it into the filePath/siteID/Phenocam/yyyy folder
%  and makes an additional copy named filePath/siteID/Phenocam/siteID_current.jph.
%
% Example:
%
%
% (c) Zoran Nesic               File created:       Mar 19, 2012
%                               Last modification:  Nov 28, 2026
%

% Revisions:
%
% Nov 28, 2026 (Zoran)
%   - Full revision. It's now standalone, it doesn't check the hours 
%     (that's done in run_TAB_db_update if needed) and requires the path
%     to the main Phenocam folder (usually ../Sites/siteID/Phenocam).
%     The dateIn can be either datetime or datenum. 
%     The outputs go into separate year folders (siteID/Phenocam/yyyy)
%     while a copy of the "current" picture is stored directly in siteID/Phenocam
%

if ~isdatetime(dateIn)
    % assume it's datenum and convert
    dateIn = datetime(dateIn,'ConvertFrom','datenum');
end
% round up to the current hour
dateIn = dateshift(dateIn, 'start', 'hour');
fileName = [siteID '_' char(dateIn,'yyyyMMddHH') '.jpg'];
fullFileName = fullfile(filePath,siteID,'Phenocam',string(dateIn,'yyyy'),fileName);
try
    % make sure the folder exists. If not make it
    if ~exist(fileparts(fullFileName),'dir')
        mkdir(fileparts(fullFileName));
    end
    % first create the current image
    websave(fullFileName,netCam_Link);
    % make another copy of the same image for web page uploads
    currentFullFileName = fullfile(filePath,siteID,'Phenocam',[siteID '_current.jpg']);
    copyfile(fullFileName,currentFullFileName,'f');
catch ME
    %
    fprintf(2,'Unable to take or save picture: %s\n',fullFileName);
end
