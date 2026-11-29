function take_Phenocam_picture(siteID,netCam_Link,~)
% take_Phenocam_picture - calls WebCam_Picture.m with appropriate input
% parameters.
%
% (c) Zoran Nesic               File created:       May  6, 2024
%                               Last modification:  Nov 28, 2026

% Revisions
%
% Nov 28, 2026 (Zoran)
%   - adjusted to work with the new version of WebCam_Picture.
%     It doesn't use pictureTakingHours any more and it passes
%     the Sites folder

pthSites = biomet_sites_default;
WebCam_Picture(datetime,siteID,netCam_Link,pthSites);