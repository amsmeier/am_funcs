%%% check whether locomotion changes depends on stimulus identity
% for reviewer 3 public comment 1
%%% first load locomotion vs. stim parameters timepoints for each subject

% load("C:\temp\F\20015\2020-05-18\tuningdat.mat")

close all

paths = setpaths_locmod(); 

% --- USER OPTIONS / TOGGLES ---
rerun_tabulate_subjects  = 0;            % if true, regenerate and save the table; otherwise, try to load it from disk
op.show_subplot_titles   = false;        % toggle subfig-level labels ("Mouse: ####")
op.show_top_titles       = false;        % toggle top-level figure titles (sgtitle)
op.save_figs             = true;         % toggle saving the 3 results figures as 300 dpi .png in paths.figs
op.n_boot                = 1000;         % number of bootstrap iterations for orientation error bar arcs

% op.sf_tf_predictor_mode = 'ordinal'; % 'ordinal' (ranks) or 'continuous' (raw c/deg or Hz) — applies to both plots and LME tests
op.sf_tf_predictor_mode  = 'continuous'; % 'ordinal' (ranks) or 'continuous' (raw c/deg or Hz) — applies to both plots and LME tests

op.stimparams_long = {"stim_sf_cyclesperdeg","stim_tf_hz","stim_orient_deg"}; % original names in events table 
op.stimpars        = {"sf",                  "tf",        "orient"}; 
op.n_stimpars      = length(op.stimparams_long); 

%% LOAD OR COMPILE DATA
if ~rerun_tabulate_subjects
    load([paths.analyses, filesep, 'stimparam_vs_locomotion']); 
else
    % load list of runs to analyze
    runs = readtable(paths.subjects_master); % load master file list
    runs.sub = cellstr(num2str(runs.sub));
    runs = runs(runs.analyze_plane == 1,:); % keep only planes that have be marked for analysis
    runs.analyze_plane = [];  
    [~, first_run_idx] = unique(runs(:, {'sub', 'day'}), 'stable'); % Find the indices of the first unique combination of subject and day
    runs = runs(first_run_idx, :); clear first_run_idx; % Filter the runs table to keep only those rows
    runs = replace_table_strings(runs,'F:',paths.data); % replace "F:" in every path of analysis_master.xlxs with the actual data path of the computer
    nruns = height(runs);
    runs.ev = cell(nruns,1); 
    
    for irun = 1:nruns
        irun
        clear tuningdat ev
        load([runs.directory{irun}, filesep, runs.tuning_file{irun}],'tuningdat'); % contains stim and locm data for this run
        ev = tuningdat.scope_events; 
        runs.ev{irun} = table(ev.onset, ev.locomotion_forw_mpersec, ev.stim_present, ev.stim_orient_deg, ev.stim_sf_cyclesperdeg, ev.stim_tf_hz, ev.stim_diam_deg,'VariableNames',...
                               { 'onset', 'locomotion_forw_mpersec',  'stim_present',  'stim_orient_deg', 'stim_sf_cyclesperdeg',   'stim_tf_hz', 'stim_diam_deg'});

        %%% a triawise locm vs. stimparam for this run to the all-runs table
        runs.locm_trials{irun} = tuningdat.tuningpars.locm_trials; 
    end
    
    % organize and save
    runs = movevars(runs,'ev','After','day');
    save([paths.analyses, filesep, 'stimparam_vs_locomotion'],'runs','op')
end

%% trial to trial locm vs. stim param

subs = table(unique(runs.sub),'VariableNames',{'sub'},'RowNames',unique(runs.sub));
nsubs = height(subs);
subs.locm_trials_sf = cell(nsubs,1);
subs.locm_trials_tf = cell(nsubs,1);
subs.locm_trials_orient = cell(nsubs,1);

for ipar = 1:op.n_stimpars
    thispar_long = op.stimparams_long{ipar};
    thispar = op.stimpars{ipar};

    for isub = 1:nsubs
        thissub = subs.sub{isub};
        
        runs_this_sub_idx = find(ismember(runs.sub, thissub)); 
        nruns_this_sub = length(runs_this_sub_idx); 
        subs{thissub,['locm_trials_',char(thispar)]} = {cell(1,nruns_this_sub)}; 

        for irun_this_sub = 1:length(runs_this_sub_idx)
            run_idx = runs_this_sub_idx(irun_this_sub); 
            subs{thissub,['locm_trials_',char(thispar)]}{1}{1,irun_this_sub} = runs.locm_trials{run_idx}.(thispar); 
        end
    end
end

%% plotting slope of locomotion against parameter for each run for each mouse
num_params = length(op.stimpars);
nsubs = height(subs); % Total number of mice

% Pre-calculate subplot grid dimensions (e.g., 3x3 layout for 9 mice)
num_cols = min(3, nsubs);
num_rows = ceil(nsubs / num_cols);

% Ensure output directory exists if saving figures
if op.save_figs && ~exist(paths.figs, 'dir')
    mkdir(paths.figs);
end

for p = 1:num_params
    param_name = char(op.stimpars{p}); 
    col_name = ['locm_trials_' param_name]; 
    
    % Create one figure per parameter, set background to white ('Color', 'w')
    hfig = figure('Name', sprintf('Param: %s - Speed Slopes Across Mice', param_name), ...
                  'WindowState', 'maximized', 'Color', 'w'); 
           
    for mouse_idx = 1:nsubs
        mouse_id = char(subs.sub{mouse_idx});
        
        % Extract the 1xN cell array of run tables for this specific mouse and parameter
        runs_cell = subs.(col_name){mouse_idx}; 
        
        % Handle edge cases where data might not be populated yet
        if isempty(runs_cell) || isempty(runs_cell{1})
            continue; 
        end
        
        num_runs = length(runs_cell);
        
        % Initialize arrays to hold bar heights (slopes/amplitudes), angles, and error bounds
        slopes = NaN(1, num_runs);
        phis = NaN(1, num_runs); % To store preferred angles for 'orient'
        err_neg = NaN(1, num_runs);
        err_pos = NaN(1, num_runs);
        
        for r = 1:num_runs
            run_table = runs_cell{r};
            if isempty(run_table)
                continue; % Skip if the run is empty
            end
            
            % 1. Extract the stimulus parameters
            param_vals = run_table.(param_name);
            [~, ~, param_ranks] = unique(param_vals); 
            
            % 2. Extract locomotion matrix (Rows = Stim levels, Cols = Trials)
            locm_data = run_table.locm_forw_mps;
            
            % 3. Flatten data into trial-by-trial (X, Y) vectors
            X = [];
            Y = [];
            for i = 1:length(param_ranks)
                trials_for_param = locm_data(i, :);
                trials_for_param = trials_for_param(~isnan(trials_for_param)); 
                
                if strcmp(param_name, 'orient')
                    % For circular data (0-360 drifting gratings), use radians
                    val = param_vals(i) * (pi / 180); 
                else
                    % For sf and tf, switch based on op.sf_tf_predictor_mode
                    if strcmpi(op.sf_tf_predictor_mode, 'ordinal')
                        val = param_ranks(i);
                    elseif strcmpi(op.sf_tf_predictor_mode, 'continuous')
                        val = double(param_vals(i));
                    else
                        error('Invalid op.sf_tf_predictor_mode: "%s". Must be ''ordinal'' or ''continuous''.', op.sf_tf_predictor_mode);
                    end
                end
                
                X = [X; repmat(val, length(trials_for_param), 1)];
                Y = [Y; trials_for_param'];
            end
            
            % 4. Fit the appropriate model
            if length(Y) > 2 
                if strcmp(param_name, 'orient')
                    % --- Circular-Linear Regression (Vector/Amplitude) ---
                    X_cos = cos(X);
                    X_sin = sin(X);
                    mdl = fitlm([X_cos, X_sin], Y);
                    
                    % Calculate tuning amplitude and preferred angle
                    beta_cos = mdl.Coefficients.Estimate(2);
                    beta_sin = mdl.Coefficients.Estimate(3);
                    amplitude = sqrt(beta_cos^2 + beta_sin^2);
                    phi = atan2(beta_sin, beta_cos);
                    
                    slopes(r) = amplitude;
                    phis(r) = phi;
                    
                    % Bootstrap 95% CI for the preferred angle
                    boot_diffs = NaN(op.n_boot, 1);
                    for b = 1:op.n_boot
                        idx = randi(length(Y), length(Y), 1); % Resample
                        b_mdl = fitlm([X_cos(idx), X_sin(idx)], Y(idx));
                        b_cos = b_mdl.Coefficients.Estimate(2);
                        b_sin = b_mdl.Coefficients.Estimate(3);
                        b_phi = atan2(b_sin, b_cos);
                        
                        % Angular difference wrapped to [-pi, pi] to avoid edge artifacts
                        boot_diffs(b) = mod((b_phi - phi) + pi, 2*pi) - pi;
                    end
                    ci_diffs = prctile(boot_diffs, [2.5, 97.5]);
                    
                    err_neg(r) = ci_diffs(1); % Negative angular offset
                    err_pos(r) = ci_diffs(2); % Positive angular offset
                    
                else
                    % --- Standard OLS (Slope) for sf and tf ---
                    mdl = fitlm(X, Y);
                    slope = mdl.Coefficients.Estimate(2); 
                    ci = mdl.coefCI; 
                    
                    slopes(r) = slope;
                    err_neg(r) = slope - ci(2,1); 
                    err_pos(r) = ci(2,2) - slope; 
                end
            end
        end
        
        % --- Plotting ---
        % Create temporary subplot to grab the correct grid position
        ax_temp = subplot(num_rows, num_cols, mouse_idx);
        
        if strcmp(param_name, 'orient')
            % Swap the cartesian axes for a polaraxes in the same position
            pos = ax_temp.Position;
            delete(ax_temp);
            ax = polaraxes('Position', pos);
            hold(ax, 'on');
            
            % Generate distinct colors for each run to tell the arrows apart
            colors = lines(num_runs);
            
            for r = 1:num_runs
                if isnan(slopes(r))
                    continue; 
                end
                
                % Draw the main vector arrow (line with marker at the tip)
                polarplot(ax, [0, phis(r)], [0, slopes(r)], '-o', ...
                    'Color', colors(r,:), 'LineWidth', 1.5, ...
                    'MarkerFaceColor', colors(r,:), 'MarkerSize', 5);
                
                % Draw the confidence interval arc at the tip of the vector
                theta_arc = linspace(phis(r) + err_neg(r), phis(r) + err_pos(r), 50);
                polarplot(ax, theta_arc, repmat(slopes(r), 1, 50), '-', ...
                    'Color', colors(r,:), 'LineWidth', 2.5);
            end
            
            % Formatting polar axes
            ax.ThetaAxisUnits = 'degrees'; % Show labels in degrees instead of radians
            if op.show_subplot_titles
                title(ax, sprintf('Mouse: %s', mouse_id), 'Interpreter', 'none');
            end
            
        else
            ax = ax_temp;
            hold(ax, 'on');
            
            % Draw the standard bars for sf and tf
            bar(ax, 1:num_runs, slopes, 'FaceColor', [0.7 0.7 0.7]);
            
            % Draw the error bars
            errorbar(ax, 1:num_runs, slopes, err_neg, err_pos, 'k.', ...
                'LineWidth', 1.5, 'CapSize', 10);
                
            % Add a zero-line
            yline(ax, 0, 'k--', 'LineWidth', 1);
            
            % Formatting cartesian axes
            xlabel(ax, 'Run');
            if strcmpi(op.sf_tf_predictor_mode, 'ordinal')
                ylabel(ax, 'Slope (\Delta speed per rank)', 'Interpreter', 'tex');
            else
                if strcmp(param_name, 'sf')
                    ylabel(ax, 'Slope (\Delta speed per c/deg)', 'Interpreter', 'tex');
                else
                    ylabel(ax, 'Slope (\Delta speed per Hz)', 'Interpreter', 'tex');
                end
            end
            xticks(ax, 1:num_runs);
            box(ax, 'off');
            set(ax, 'TickDir', 'out');
            if op.show_subplot_titles
                title(ax, sprintf('Mouse: %s', mouse_id), 'Interpreter', 'none');
            end
        end
        
        % Remove the 3-dot axes toolbar in the top right of each panel
        ax.Toolbar.Visible = 'off';
    end
    
    % Overall title for the entire figure (togglable)
    if op.show_top_titles
        if strcmp(param_name, 'orient')
            sgtitle('Directional Running Bias (Magnitude & Preferred Angle)', 'Interpreter', 'none');
        else
            if strcmpi(op.sf_tf_predictor_mode, 'ordinal')
                sgtitle(sprintf('Linear Trend of Trial Speed vs. %s Rank', param_name), 'Interpreter', 'none');
            else
                sgtitle(sprintf('Linear Trend of Trial Speed vs. %s (Continuous)', param_name), 'Interpreter', 'none');
            end
        end
    end
    
    % Save figure as 300 dpi PNG in paths.figs (togglable)
    if op.save_figs
        save_path = fullfile(paths.figs, sprintf('stimparam_vs_locomotion_%s.png', param_name));
        exportgraphics(hfig, save_path, 'Resolution', 300, 'BackgroundColor', 'white');
        fprintf('Saved figure: %s\n', save_path);
    end
end

%% Omnibus Test: Harmonic Linear Mixed-Effects Model for Orientation

% 1. Initialize arrays to build a long-format master table
all_locm = [];
all_orient = [];
all_mice = {};
all_runs = [];

col_name = 'locm_trials_orient';

% 2. Aggregate all trial data across mice and runs
for mouse_idx = 1:height(subs)
    mouse_id = char(subs.sub{mouse_idx});
    runs_cell = subs.(col_name){mouse_idx};

    if isempty(runs_cell), continue; end

    for r = 1:length(runs_cell)
        run_table = runs_cell{r};
        if isempty(run_table), continue; end

        param_vals = run_table.orient; % Orientations in degrees
        locm_data = run_table.locm_forw_mps;

        for i = 1:length(param_vals)
            trials = locm_data(i, :);
            trials = trials(~isnan(trials))'; % Extract valid trials as column vector

            % Append to master arrays
            all_locm = [all_locm; trials];
            all_orient = [all_orient; repmat(param_vals(i), length(trials), 1)];
            all_mice = [all_mice; repmat({mouse_id}, length(trials), 1)];
            all_runs = [all_runs; repmat(r, length(trials), 1)];
        end
    end
end

% 3. Apply circular transformation (convert to radians, then sine/cosine)
orient_rad = all_orient * (pi / 180);
cos_orient = cos(orient_rad);
sin_orient = sin(orient_rad);

% 4. Build the master table
T = table(all_locm, cos_orient, sin_orient, categorical(all_mice), categorical(all_runs), ...
    'VariableNames', {'Locomotion', 'CosOrient', 'SinOrient', 'Mouse', 'Run'});

% 5. Fit the Full Harmonic Model 
% Predict locomotion using orientation, with random intercepts for runs nested in mice
lme_full = fitlme(T, 'Locomotion ~ 1 + CosOrient + SinOrient + (1|Mouse) + (1|Mouse:Run)');

% 6. Fit the Null Model (No orientation effects)
lme_null = fitlme(T, 'Locomotion ~ 1 + (1|Mouse) + (1|Mouse:Run)');

% 7. Omnibus Test: Compare full vs. null model
stats = compare(lme_null, lme_full);

% Display results
fprintf('\n=== OMNIBUS TEST RESULTS: ORIENTATION ===\n');
fprintf('P-Value for overall Orientation effect on Locomotion: %e\n', stats.pValue(2));
disp(stats);

%% Omnibus Test: LME for Spatial and Temporal Frequencies

params_to_test = {'sf', 'tf'};

for p = 1:length(params_to_test)
    param_name = params_to_test{p};
    col_name = ['locm_trials_' param_name];

    all_locm = [];
    all_param_vals = [];
    all_mice = {};
    all_runs = [];

    % 1. Aggregate trial-level data across mice and runs
    for mouse_idx = 1:height(subs)
        mouse_id = char(subs.sub{mouse_idx});
        runs_cell = subs.(col_name){mouse_idx};

        if isempty(runs_cell), continue; end

        for r = 1:length(runs_cell)
            run_table = runs_cell{r};
            if isempty(run_table), continue; end

            param_vals = run_table.(param_name);
            [~, ~, param_ranks] = unique(param_vals);
            locm_data = run_table.locm_forw_mps;

            for i = 1:length(param_vals)
                trials = locm_data(i, :);
                trials = trials(~isnan(trials))'; % Valid trials vector

                if strcmpi(op.sf_tf_predictor_mode, 'ordinal')
                    val = param_ranks(i);
                elseif strcmpi(op.sf_tf_predictor_mode, 'continuous')
                    val = double(param_vals(i));
                else
                    error('Invalid op.sf_tf_predictor_mode: "%s". Must be ''ordinal'' or ''continuous''.', op.sf_tf_predictor_mode);
                end

                all_locm = [all_locm; trials];
                all_param_vals = [all_param_vals; repmat(val, length(trials), 1)];
                all_mice = [all_mice; repmat({mouse_id}, length(trials), 1)];
                all_runs = [all_runs; repmat(r, length(trials), 1)];
            end
        end
    end

    % 2. Build table with predictor values matching op.sf_tf_predictor_mode
    T = table(all_locm, all_param_vals, categorical(all_mice), categorical(all_runs), ...
        'VariableNames', {'Locomotion', 'ParamVal', 'Mouse', 'Run'});

    % 3. Fit Full Linear Model (Locomotion predicted by slope of frequency)
    lme_full = fitlme(T, 'Locomotion ~ 1 + ParamVal + (1|Mouse) + (1|Mouse:Run)');

    % 4. Fit Null Model (No parameter effect)
    lme_null = fitlme(T, 'Locomotion ~ 1 + (1|Mouse) + (1|Mouse:Run)');

    % 5. Likelihood Ratio Test
    stats = compare(lme_null, lme_full);

    % Display Results
    fprintf('\n=== %s LINEAR TEST RESULTS: %s ===\n', upper(op.sf_tf_predictor_mode), upper(param_name));
    fprintf('P-Value for overall %s effect on Locomotion: %e\n', upper(param_name), stats.pValue(2));
    disp(stats);

    % Display estimated slope coefficient
    slope_est = lme_full.Coefficients.Estimate(2);
    if strcmpi(op.sf_tf_predictor_mode, 'ordinal')
        fprintf('Estimated Slope: %.6f speed units per %s rank\n', slope_est, param_name);
    else
        fprintf('Estimated Slope: %.6f speed units per %s unit\n', slope_est, param_name);
    end
end