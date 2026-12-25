function gapFillUsingAltSensor_QAQC(siteID,yearIn,minR2)
% gapFillUsingAltSensor_QAQC(siteID,yearIn,minR2) - test gap filling in the 2nd stage 
%
% Examples:
%   - To check out all the gap filling with R^2 < 0.9:
%       gapFillUsingAltSensor_QAQC('DSM',2026,0.9)
%   - To check out all the gap filling using gapFillUsingAltSensor():
%       gapFillUsingAltSensor_QAQC('DSM',2026,1)
%
%
% Inputs:
%  siteID           - site ID
%  yearIn           - year
%  minR2            - minimum R2, below this value the qaqc plots are created. Default 1
%
% Outputs:          - none
%
% Zoran Nesic                       File created:       Dec  9, 2026
%                                   Last modification:  Dec 25, 2026

%
% Revisions:
%
% Dec 25, 2026 (Zoran)
%   - Added trace cleaning before doing QAQC. That way 1st stage clean data is 
%     being passed to the 2nd stage instead of raw.
%   - Bug fix: Fixed the line-fit calculation. The Alt and Main trace were reversed.
%   - Bug fix: default minR2 was = 0. It should be 1 to plot all traces.


arg_default('minR2',1)     % pause on each plot. Otherwise plots when R2< minR2

% close qaqc figure if opened
close(findobj('Type', 'figure', 'Name','gapFillUsingAltSensor_QAQC' ))    

% Load all data into the memory space
% Create ini file paths
pth_proc = fullfile(db_pth_root,'Calculation_Procedures\TraceAnalysis_ini',siteID,'');
ini_file_first  = fullfile(pth_proc,[siteID '_FirstStage.ini']);
%ini_file_second = fullfile(pth_proc,[siteID '_SecondStage.ini']);
trace_str = read_data(yearIn, siteID, ini_file_first);
% Create 1st stage clean data.
trace_str = fr_cleaning_siteyear(yearIn,siteID,1,db_pth_root);

% Get all non-empty traces put in the workspace trace_str().data 
for cntTr = 1:length(trace_str)
    if ~isempty(trace_str(cntTr).data)
        strTmp = [trace_str(cntTr).variableName sprintf(' = trace_str(%d).data;',cntTr) ];       
        eval(strTmp)
    end
end

% add clean_tv just in case
clean_tv = read_bor(fullfile(biomet_path(yearIn,siteID,'Flux'),'clean_tv'),8);

allTraces1 = readIniFileDirect(yearIn,siteID,1);
allTraces2 = readIniFileDirect(yearIn,siteID,2);

cmdPatt = 'gapFillUsingAltSensor';
fprintf('\n\n\n');
cntBadTraces = 0;
for cntTraces = 1:length(allTraces2)
    strEva = allTraces2(cntTraces).ini.Evaluate1;
    % Evaluate all eval lines
    %eval(strEva);
    allTraces2(cntTraces) = evaluate_trace(allTraces2(cntTraces));
    if contains(strEva,cmdPatt,'IgnoreCase',true)       
        %fprintf('%3d - %s\n',cntTraces,strEva);
        indSt = strfind(strEva,cmdPatt);
        if ~isempty(indSt)
            indEnd = strfind(strEva(indSt(1)+length(cmdPatt)+1:end),')');
            subStr = strEva(indSt(1)+length(cmdPatt)+(1:indEnd(1)-1));
            tmp = split(subStr,',');
            mainTraceName = char(tmp(1));
            if ~exist(mainTraceName,'var')
                [mainTraceData,~,~] = find_clean_trace_path(tmp(1),allTraces1);
            else
                mainTraceData = eval(mainTraceName);
            end
            altTraceName = char(tmp(2));
            if ~exist(altTraceName,'var')
                altTraceData  = find_clean_trace_path(altTraceName,allTraces1);
            else
                altTraceData = eval(altTraceName);
            end
            modelFit = qaqc_gapfilling(clean_tv,mainTraceData, altTraceData,minR2,...
                                       mainTraceName,altTraceName);
            if modelFit.Rsquared.Ordinary < minR2
                pause
                cntBadTraces = cntBadTraces + 1 ;
            end
            %fprintf('       %s\n',subStr);
        end
    end
end
if cntBadTraces == 0
    close(findobj('Type', 'figure', 'Name','gapFillUsingAltSensor_QAQC' ))    
    fprintf('All traces are within given parameters: R2 > %6.3f\n',minR2);
end

%------------------------------------------------------------------------------
function [cleanTraceData,yearIn,siteID ] = find_clean_trace_path(traceName,traces1stStage)
    allNames1stStage = {traces1stStage.variableName};
    indTraceName = find(contains(allNames1stStage,traceName));
    siteID = traces1stStage(indTraceName).SiteID;
    measurementType = traces1stStage(indTraceName(1)).ini.measurementType;
    yearIn = traces1stStage(indTraceName).Year;
    cleanTraceData = read_bor(char(fullfile(biomet_database_default, num2str(yearIn),siteID,measurementType,'Clean',traceName)));

%------------------------------------------------------------------------------
function modelFit = qaqc_gapfilling(tv, mainTrace, secondaryTrace,minR2,mainTraceName,altTraceName)  

    
    stdMult = 3;
    tv_dt = datetime(tv,'convertfrom','datenum');

    [secondaryTrace_filtered,mainTrace_filtered, ~,p2, ~]= ta_clean_1to1_trace(secondaryTrace,mainTrace,stdMult,[],[]);
    modelFit = fitlm(secondaryTrace_filtered,mainTrace_filtered);

    % plot only for low R^2
    if modelFit.Rsquared.Ordinary < minR2
        %
        figure
        set(gcf,'Name','gapFillUsingAltSensor_QAQC');
        clf
        sz = get(groot, 'ScreenSize');
    
        set(gcf,'Position',floor([10 sz(4)*0.3 sz(3)*0.9  sz(4) * 0.5 ]));
    
        lin_coord = [min(mainTrace) max(mainTrace)];
        subplot(1,2,1)
        plot(secondaryTrace,mainTrace,'.',...
            secondaryTrace_filtered,mainTrace_filtered,'.',...
            lin_coord,polyval(p2,lin_coord),'LineWidth',2)
        axis square
        xlim([ min([mainTrace ;secondaryTrace]) max([mainTrace ; secondaryTrace])]);
        ylim([ min([mainTrace ;secondaryTrace]) max([mainTrace ; secondaryTrace])]);
        grid on
        zoom on
        ylabel(mainTraceName,'Interpreter','none')
        xlabel(altTraceName,'Interpreter','none')
        legend('Original',sprintf('first pass filtered (std * %d)',stdMult));%,'second pass std * 6')
        title(sprintf([mainTraceName ' = %5.3f * ' altTraceName ' + %5.3f  (R2 = %6.3f)'],p2,modelFit.Rsquared.Ordinary),'Interpreter','none')
        
        %
        subplot(1,2,2)
        plot(tv_dt,mainTrace,'.','MarkerSize',12)
        hold on
        plot(tv_dt,secondaryTrace,'.','MarkerSize',6)
        hold off
        zoom on
        grid on
        legend(mainTraceName,altTraceName,'Interpreter','none')
    end
