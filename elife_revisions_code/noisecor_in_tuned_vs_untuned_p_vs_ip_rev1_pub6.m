% generate versions of noise correlation table when considering locomotion trials, stationary trials, or all trials combined
% for reviewer 1 public comment 6
% for addressing the following: 
	% "The authors state that locomotion selectively affects M2-/M2- pairs based on Figure 3c. However, to make this claim, ...
    ...there should be a significant difference between the correlation of stimulus-driven noise of M2-/M2- locomotion-responsive pairs and M2-/M2- locomotion-unresponsive pairs, ...
        ...AND no significant difference in the same analysis for M2+/M2+ pairs(i.e., testing the differences between the bars in Figure 3c and Figure 3d)."

    clear

%% params
pars.umdist_minmax = [0 inf]; % distance range for inclusion of roi pairs
pars.umdist_minmax = [275 425]; % distance range for inclusion of roi pairs

%% paths
paths = setpaths_locmod(); 
close all force
filetable = [paths.data, filesep,'analyses',filesep, 'analysis_master.xlsx']; 

%% load the 3 types of cor tables
load(fullfile(paths.data, 'analyses', 'cor_all'), 'cortable')

% add 'quantgroup_pair' label to each pair.... adapted from am_funcs\cor\cor_plotting_multi_groups
%%% maintain consistency with prior scripts: group 1 = interpatch-interpatch, group 2 = patch-interpatch, group 3 = patch-patch
cortable.quantgroup1 = nan(height(cortable),1); cortable.quantgroup2 = nan(height(cortable),1);
cortable.quantgroup1(any(cortable.quantile1==[1 2 3],2)) = 1;     cortable.quantgroup2(any(cortable.quantile2==[1 2 3],2)) = 1; % find interpatch rois
cortable.quantgroup1(any(cortable.quantile1==[4 5 6],2)) = 2;     cortable.quantgroup2(any(cortable.quantile2==[4 5 6],2)) = 2; % find patch rois
cortable.quantgroup_pair = [cortable.quantgroup1 + cortable.quantgroup2] - 1; % shortcut to get pair identity: IP-IP = 1, IP-P = 2, P-P = 3

% specify the locomotion-sensitivity profiles of each pair - add var to cortable based on both columns of locm_sgnf
cortable.locm_pair_sgnf = sum(cortable.locm_sgnf,2); 

% find pairs that fall in the specified distance interval, and other requirements
%%%%% require stim was in RF
%%%%% require sf/tf/orient/rspv sgnf and stim_on_rf and locm_sgnf like we did for fig 3c
matchrows = cortable.umdist>pars.umdist_minmax(1) & cortable.umdist<pars.umdist_minmax(2); %%% apply distance interval
matchrows = matchrows & cortable.locm_pair_sgnf == 0 | cortable.locm_pair_sgnf == 2; % keep only pairs which are all locm-sgn or no-locm-sgn
matchrows = matchrows & all(cortable.stim_on_rf,2); % both electrodes must have stim overlaping with their receptive fields
matchrows = matchrows & all(cortable.sf_sgnf | cortable.tf_sgnf | cortable.orient_sgnf | cortable.rspv_pval<0.05, 2); % all pairs must have both ROIs tuned for at least one of sf/tf/orient or general responsiveness
cortable = cortable(matchrows,:); clear matchrows




% 2 level anova
%%%%%%%%%% [p, tbl, stats] = anovan(outcome, {predictorA, predictorB}, 'model', 2, 'varnames', {'PredictorA', 'PredictorB'});
[p, tbl, stats] = anovan(cortable.corcoef_noise, {cortable.quantgroup_pair, cortable.locm_pair_sgnf}, 'model', 2, 'varnames', {'quantgroup_pair', 'locm_pair_sgnf'});
