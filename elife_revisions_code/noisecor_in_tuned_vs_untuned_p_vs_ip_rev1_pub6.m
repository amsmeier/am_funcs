% generate versions of noise correlation table when considering locomotion trials, stationary trials, or all trials combined
% for reviewer 2 rec. 2
% for addressing the following: 
	% "The authors state that locomotion selectively affects M2-/M2- pairs based on Figure 3c. However, to make this claim, ...
    ...there should be a significant difference between the correlation of stimulus-driven noise of M2-/M2- locomotion-responsive pairs and M2-/M2- locomotion-unresponsive pairs, ...
        ...AND no significant difference in the same analysis for M2+/M2+ pairs(i.e., testing the differences between the bars in Figure 3c and Figure 3d)."

    clear

%% params


%% paths
paths = setpaths_locmod(); 
close all force
filetable = [paths.data, filesep,'analyses',filesep, 'analysis_master.xlsx']; 

%% load the 3 types of cor tables
load(fullfile(paths.data, 'analyses', 'cor_all'), 'cortable')

% anova
[p, tbl, stats] = anovan(outcome, {predictorA, predictorB}, 'model', 2, 'varnames', {'PredictorA', 'PredictorB'});
