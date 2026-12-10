function gapFillUsingAltSensor_QAQC(siteID,yearIn,minR2)
% gapFillUsingAltSensor_QAQC(siteID,yearIn,minR2) - test gap filling in the 2nd stage 
%
% Inputs:
%  siteID           - site ID
%  yearIn           - year
%  minR2            - minimum R2, below this value the qaqc plots are created. Default 0
%
% Outputs:          - none
%
% Zoran Nesic                       File created:       Dec  9, 2026
%                                   Last modification:  Dec  9, 2026

%
% Revisions:
%


arg_default('minR2',0)     % pause on each plot. Otherwise plots when R2< minR2
if ~isempty(findobj('Type', 'figure', 'Name','gapFillUsingAltSensor_QAQC' ))
    % close Fig 1 if opened
    close(1)
end

allTraces1 = readIniFileDirect(yearIn,siteID,1);
allTraces2 = readIniFileDirect(yearIn,siteID,2);

cmdPatt = 'gapFillUsingAltSensor';
fprintf('\n\n\n');
cntBadTraces = 0;
for cntTraces = 1:length(allTraces2)
    strEva = allTraces2(cntTraces).ini.Evaluate1;
    if contains(strEva,cmdPatt,'IgnoreCase',true)       
        %fprintf('%3d - %s\n',cntTraces,strEva);
        indSt = strfind(strEva,cmdPatt);
        if ~isempty(indSt)
            indEnd = strfind(strEva(indSt+length(cmdPatt)+1:end),')');
            subStr = strEva(indSt+length(cmdPatt)+(1:indEnd-1));
            tmp = split(subStr,',');
            [mainTraceFileName,~,~] = find_clean_trace_path(tmp(1),allTraces1);
            altTraceFileName  = find_clean_trace_path(tmp(2),allTraces1);
            modelFit = qaqc_gapfilling(mainTraceFileName, altTraceFileName,minR2);
            if modelFit.Rsquared.Ordinary < minR2
                pause
                cntBadTraces = cntBadTraces + 1 ;
            end
            %fprintf('       %s\n',subStr);
        end
    end
end
if cntBadTraces == 0
    if ~isempty(findobj('Type', 'figure', 'Name','gapFillUsingAltSensor_QAQC' ))
        close(1)
    end
    fprintf('All traces are within given parameters: R2 > %6.3f\n',minR2);
end

%------------------------------------------------------------------------------
function [cleanTracePath,yearIn,siteID ] = find_clean_trace_path(traceName,traces1stStage)
    allNames1stStage = {traces1stStage.variableName};
    indTraceName = find(contains(allNames1stStage,traceName));
    siteID = traces1stStage(indTraceName).SiteID;
    measurementType = traces1stStage(indTraceName(1)).ini.measurementType;
    yearIn = traces1stStage(indTraceName).Year;
    cleanTracePath = char(fullfile(biomet_database_default, num2str(yearIn),siteID,measurementType,'Clean',traceName));


%------------------------------------------------------------------------------
function modelFit = qaqc_gapfilling(mainTraceFileName, altTraceFileName,minR2)  

    [mainTracePath,mainTraceName] = fileparts(mainTraceFileName);
    [~, altTraceName]             = fileparts(altTraceFileName);

    stdMult = 3;
    
    
    tv=read_bor(fullfile(mainTracePath,'clean_tv'),8);
    tv_dt = datetime(tv,'convertfrom','datenum');
    
    mainTrace          = read_bor(mainTraceFileName);
    secondaryTrace     = read_bor(altTraceFileName);
    [mainTrace_filtered,secondaryTrace_filtered, ~,p2, ~]= ta_clean_1to1_trace(mainTrace,secondaryTrace,stdMult,[],[]);
    modelFit = fitlm(mainTrace_filtered,secondaryTrace_filtered);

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
        plot(mainTrace,secondaryTrace,'.',...
            mainTrace_filtered,secondaryTrace_filtered,'.',...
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
        plot(tv_dt,mainTrace,'.',tv_dt,secondaryTrace,'.')
        zoom on
        grid on
        legend(mainTraceName,altTraceName,'Interpreter','none')
    end
