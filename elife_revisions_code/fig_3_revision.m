%% make_new_fig3_4panel.m
% Generates the revised 4-panel Figure 3:
%   Panel a (top left):     Correlation in darkness vs. distance (from cor_plotting_multi_groups_2.m)
%   Panel b top (top right):Noise correlation vs. distance (locomotion trials only)
%   Panel b bot (bot right):Noise correlation vs. distance (stationary trials only)
%   Panel c (bot left):     6-bar graph of noise correlation (> 275 um) for
%                           locomotion-responsive (left 3) & unresponsive (right 3) pairs

clear; 
% close all;

%% Parameters
paths = setpaths_locmod();

bar_umdist_minmax = [0 inf]; 
% bar_umdist_minmax = [275 425];   % distance interval for Panel C bar graph (matches old c/d)

% Visual styling
curves_colorlist = {[0 0.6 0], [0 0 0], [0.8 0 1]}; % IP-IP (green), IP-P (black), P-P (magenta)
bar_colors = { [0.55 0.72 0.55], [0.2 0.2 0.2], [0.78 0.48 0.95], ...
               [0.55 0.72 0.55], [0.2 0.2 0.2], [0.78 0.48 0.95] };

font_name = 'Arial';
axis_font_size = 11;
axis_line_width = 2;
curve_thickness = 2.8;
ebar_thickness = 1.4;
star_font_size = 13;
star_vspace_prop = 0.04;
um_xlabel = ['Cell-to-cell distance in pairs (', char(181), 'm)']; % literal µm

% Analysis options passed to pairwise_cor_plotting
analysis_pars.plot_bins = 0;
analysis_pars.nbins = 15; % 17 bins in 2025 submission
analysis_pars.grouping_mode = 'quantile_groups';
analysis_pars.sort_by_quant_group = 1;
analysis_pars.quantile_groups_to_plot = {[1 2 3], [4 5 6]};
analysis_pars.use_umdist_threshold = 1;
analysis_pars.umdist_max = 425; % 425 in 2025 submission
analysis_pars.hold_plots = 1;
analysis_pars.newfig = 0;

%% Load correlation tables
d_rest_file = load(fullfile(paths.analyses, 'cor2022-03-14_for_plotting.mat'));
if isfield(d_rest_file, 'cortable_out')
    cor_rest_tbl = d_rest_file.cortable_out;
else
    cor_rest_tbl = d_rest_file.cortable;
end

cor_all  = load(fullfile(paths.data, 'analyses', 'cor_all'), 'cortable').cortable;
cor_loc  = load(fullfile(paths.data, 'analyses', 'cor_locomoting'), 'cortable').cortable;
cor_stat = load(fullfile(paths.data, 'analyses', 'cor_stationary'), 'cortable').cortable;

%% Compute binned curve data
% Panel A inclusion (NO stim_on_rf filter, matching cor_plotting_multi_groups_2.m)
inc_rest = all(cor_rest_tbl.sf_sgnf | cor_rest_tbl.tf_sgnf | ...
               cor_rest_tbl.orient_sgnf | cor_rest_tbl.rspv_pval < 0.05, 2);

% Panels B/C inclusion (stim_on_rf + tuned/responsive)
get_inc_noise = @(ct) all(ct.stim_on_rf, 2) & ...
    all(ct.sf_sgnf | ct.tf_sgnf | ct.orient_sgnf | ct.rspv_pval < 0.05, 2);

tmpfig = figure('Visible', 'off');
pd_rest = compute_plotdat(cor_rest_tbl, 'corcoef_rest',  inc_rest,                analysis_pars);
pd_loc  = compute_plotdat(cor_loc,      'corcoef_noise', get_inc_noise(cor_loc),  analysis_pars);
pd_stat = compute_plotdat(cor_stat,     'corcoef_noise', get_inc_noise(cor_stat), analysis_pars);
close(tmpfig);

%% Compute 6-bar data for Panel C (using cor_all)
ct = cor_all;
ct.quantgroup1 = nan(height(ct), 1);
ct.quantgroup2 = nan(height(ct), 1);
ct.quantgroup1(any(ct.quantile1 == [1 2 3], 2)) = 1;
ct.quantgroup2(any(ct.quantile2 == [1 2 3], 2)) = 1;
ct.quantgroup1(any(ct.quantile1 == [4 5 6], 2)) = 2;
ct.quantgroup2(any(ct.quantile2 == [4 5 6], 2)) = 2;
ct.quantgroup_pair = (ct.quantgroup1 + ct.quantgroup2) - 1;
ct.locm_pair_sgnf = sum(ct.locm_sgnf, 2);

base_match = ct.umdist > bar_umdist_minmax(1) & ct.umdist < bar_umdist_minmax(2) & ...
             get_inc_noise(ct);

bar_locm  = [2 2 2 0 0 0];
bar_qgrp  = [1 2 3 1 2 3];
bar_means = nan(1, 6);
bar_sems  = nan(1, 6);
bar_ns    = nan(1, 6);
bar_vals  = cell(1, 6);

for ib = 1:6
    rows = base_match & ct.locm_pair_sgnf == bar_locm(ib) & ct.quantgroup_pair == bar_qgrp(ib);
    vals = ct.corcoef_noise(rows);
    bar_vals{ib}  = vals;
    bar_ns(ib)    = sum(~isnan(vals));
    bar_means(ib) = nanmean(vals);
    bar_sems(ib)  = nanstd(vals) ./ sqrt(bar_ns(ib));
end

%% Build the 4-panel figure with extra horizontal AND vertical separation
fig = figure('Units', 'normalized', 'OuterPosition', [0.04 0.04 0.84 0.90], 'Color', 'w');

% Explicit [left bottom width height]
% Vertical gap:   0.59 - (0.09 + 0.34) = 0.16 (plenty of room for xlabel + title)
% Horizontal gap: 0.56 - (0.07 + 0.37) = 0.12
posA  = [0.07, 0.59, 0.37, 0.34]; % upper left
posC  = [0.07, 0.09, 0.37, 0.33]; % lower left
posB1 = [0.56, 0.59, 0.39, 0.34]; % upper right
posB2 = [0.56, 0.09, 0.39, 0.34]; % lower right

% --- Panel A: Darkness correlation ---
axA = axes('Position', posA);
plot_module_curves(axA, pd_rest, curves_colorlist, [0 0.12], [0 analysis_pars.umdist_max+5], ...
    curve_thickness, ebar_thickness, star_font_size, star_vspace_prop, font_name, axis_font_size, axis_line_width);
ylabel(axA, 'Correlation in darkness');
xlabel(axA, um_xlabel);
add_panel_letter(axA, 'a', -0.15, 1.03);

% --- Panel B top: Noise correlation, locomotion trials ---
axB1 = axes('Position', posB1);
max_b1 = max(pd_loc.cormean(:) + pd_loc.cor_sem(:), [], 'omitnan');
ylim_b1 = [0, max(0.28, ceil(max_b1 * 1.25 * 20) / 20)];
plot_module_curves(axB1, pd_loc, curves_colorlist, ylim_b1, [0 analysis_pars.umdist_max+5], ...
    curve_thickness, ebar_thickness, star_font_size, star_vspace_prop, font_name, axis_font_size, axis_line_width);
ylabel(axB1, 'Stimulus-driven noise correlation');
xlabel(axB1, um_xlabel);
title(axB1, 'Locomotion trials', 'Units', 'normalized', 'Position', [0.5 1.03 0], ...
    'HorizontalAlignment', 'center', 'FontName', font_name, 'FontSize', 14, 'FontWeight', 'bold');
add_panel_letter(axB1, 'b', -0.15, 1.03);

% --- Panel B bottom: Noise correlation, stationary trials ---
axB2 = axes('Position', posB2);
max_b2 = max(pd_stat.cormean(:) + pd_stat.cor_sem(:), [], 'omitnan');
ylim_b2 = [0, max(0.20, ceil(max_b2 * 1.25 * 20) / 20)];
plot_module_curves(axB2, pd_stat, curves_colorlist, ylim_b2, [0 analysis_pars.umdist_max+5], ...
    curve_thickness, ebar_thickness, star_font_size, star_vspace_prop, font_name, axis_font_size, axis_line_width);
ylabel(axB2, 'Stimulus-driven noise correlation');
xlabel(axB2, um_xlabel);
title(axB2, 'Stationary trials', 'Units', 'normalized', 'Position', [0.5 1.03 0], ...
    'HorizontalAlignment', 'center', 'FontName', font_name, 'FontSize', 14, 'FontWeight', 'bold');

% --- Panel C: 6-bar graph ---
axC = axes('Position', posC);
xpos = [1 2 3 4.6 5.6 6.6];
b = bar(axC, xpos, bar_means, 0.74, 'FaceColor', 'flat', 'EdgeColor', 'k', 'LineWidth', 1.6);
for ib = 1:6
    b.CData(ib, :) = bar_colors{ib};
end
hold(axC, 'on');
errorbar(axC, xpos, bar_means, bar_sems, 'k.', 'LineWidth', ebar_thickness, 'CapSize', 5);

bar_height_thresh = 0.075;
for ib = 1:6
    if bar_means(ib) < bar_height_thresh
        text(axC, xpos(ib), bar_means(ib) * 0.48, sprintf('n =\n%d', bar_ns(ib)), ...
            'Rotation', 0, 'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
            'Color', 'w', 'FontWeight', 'bold', 'FontName', font_name, 'FontSize', 8.5);
    else
        text(axC, xpos(ib), 0.012, sprintf('n = %d', bar_ns(ib)), ...
            'Rotation', 90, 'HorizontalAlignment', 'left', 'VerticalAlignment', 'middle', ...
            'Color', 'w', 'FontWeight', 'bold', 'FontName', font_name, 'FontSize', 9.5);
    end
end

y_resp_1 = max(bar_means(1:3) + bar_sems(1:3)) + 0.012;
add_sig_bracket(axC, xpos(1), xpos(2), y_resp_1,          bar_vals{1}, bar_vals{2}, font_name);
add_sig_bracket(axC, xpos(2), xpos(3), y_resp_1 - 0.025,  bar_vals{2}, bar_vals{3}, font_name);
add_sig_bracket(axC, xpos(1), xpos(3), y_resp_1 + 0.024,  bar_vals{1}, bar_vals{3}, font_name);

y_unresp_1 = max(bar_means(4:6) + bar_sems(4:6)) + 0.016;
add_sig_bracket(axC, xpos(4), xpos(5), y_unresp_1,          bar_vals{4}, bar_vals{5}, font_name);
add_sig_bracket(axC, xpos(5), xpos(6), y_unresp_1 - 0.016,  bar_vals{5}, bar_vals{6}, font_name);
add_sig_bracket(axC, xpos(4), xpos(6), y_unresp_1 + 0.024,  bar_vals{4}, bar_vals{6}, font_name);

header_y_resp   = y_resp_1 + 0.056;
header_y_unresp = y_unresp_1 + 0.056;
text(axC, mean(xpos(1:3)), header_y_resp, sprintf('Locomotion-responsive\npairs'), ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
    'FontWeight', 'bold', 'FontName', font_name, 'FontSize', 10.5);
text(axC, mean(xpos(4:6)), header_y_unresp, sprintf('Locomotion-unresponsive\npairs'), ...
    'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
    'FontWeight', 'bold', 'FontName', font_name, 'FontSize', 10.5);

axC.XTick = xpos;
axC.XTickLabel = {'M2-/M2-', 'M2+/M2-', 'M2+/M2+', 'M2-/M2-', 'M2+/M2-', 'M2+/M2+'};
axC.XTickLabelRotation = 25;
axC.XLim = [0.3 7.3];
axC.YLim = [0, max(0.28, header_y_resp + 0.045)];
axC.Box = 'off';
axC.LineWidth = axis_line_width;
axC.FontName = font_name;
axC.FontSize = axis_font_size - 1;
axC.FontWeight = 'bold';
ylabel(axC, 'Correlation stimulus-driven noise');
add_panel_letter(axC, 'c', -0.15, 1.03);
hold(axC, 'off');

% hide axis tool handles
allAxes = findall(gcf, 'Type', 'axes');
set(allAxes, 'Toolbar', [])

%% Bonferroni-corrected pairwise t-tests for Panel C (within each locomotion group)
n_comp = 3; % 3 pairwise comparisons per locomotion group: (1v2), (2v3), (1v3)
pair_labels = {'M2-/M2- vs M2+/M2-', 'M2+/M2- vs M2+/M2+', 'M2-/M2- vs M2+/M2+'};
grp_names   = {'Locomotion-responsive pairs (locm=2)', 'Locomotion-unresponsive pairs (locm=0)'};
grp_indices = { [1 2; 2 3; 1 3], ...   % bar_vals indices for locm=2
    [4 5; 5 6; 4 6] };     % bar_vals indices for locm=0

fprintf('\n=== Panel C: Bonferroni-corrected pairwise t-tests (umdist = [%.0f, %.0f] um) ===\n', ...
    bar_umdist_minmax(1), bar_umdist_minmax(2));
for ig = 1:2
    fprintf('\n%s:\n', grp_names{ig});
    idx_pairs = grp_indices{ig};
    for ip = 1:size(idx_pairs, 1)
        i1 = idx_pairs(ip, 1);
        i2 = idx_pairs(ip, 2);
        [~, p_raw, ~, st] = ttest2(bar_vals{i1}, bar_vals{i2});
        p_bonf = min(1, p_raw * n_comp);
        fprintf('  %-20s | t(%d) = %7.3f | p_raw = %.4g | p_bonf = %.4g\n', ...
            pair_labels{ip}, st.df, st.tstat, p_raw, p_bonf);
    end
end
fprintf('==================================================================================\n\n');

%% Optional: Save figure
% saveas(fig, fullfile(paths.figs, 'fig3_new_4panel.svg'), 'svg');


%% ==================== Local Helper Functions ====================

function pd = compute_plotdat(cortab, varname, include_vec, analysis_pars)
    pars = analysis_pars;
    pars.var_to_plot = varname;
    pars.include = include_vec;

    pars.seedquant = [1 2 3];
    [~, d1] = pairwise_cor_plotting(cortab, pars);
    pars.seedquant = [4 5 6];
    [~, d2] = pairwise_cor_plotting(cortab, pars);

    pd = d1.cor_by_umdist;
    pd.bin_centers = d1.bin_centers';
    pd = movevars(pd, 'bin_centers', 'Before', 'umdist');
    pd.cor(:, 3)     = d2.cor_by_umdist.cor(:, 2);
    pd.cormean(:, 3) = d2.cor_by_umdist.cormean(:, 2);
    pd.cor_sem(:, 3) = d2.cor_by_umdist.cor_sem(:, 2);

    pd.pval_patch_interpatch = nan(height(pd), 1);
    for ibin = 1:height(pd)
        [~, pd.pval_patch_interpatch(ibin)] = ttest2(pd.cor{ibin, 1}, pd.cor{ibin, 3});
    end
    pd.sgnf_patch_interpatch = zeros(height(pd), 1);
    pd.sgnf_patch_interpatch(pd.pval_patch_interpatch < 0.05)   = 1;
    pd.sgnf_patch_interpatch(pd.pval_patch_interpatch < 0.01)   = 2;
    pd.sgnf_patch_interpatch(pd.pval_patch_interpatch < 0.001)  = 3;
    pd.sgnf_patch_interpatch(pd.pval_patch_interpatch < 0.0001) = 4;
end

function plot_module_curves(ax, pd, colors, ylims, xlims, lw, eblw, star_fs, star_vspace, fname, fs, alw)
    axes(ax); hold(ax, 'on');
    npairs = sum(cellfun(@(x) sum(~isnan(x)), pd.cor));
    labels = {sprintf('M2-/M2- pairs (n=%s)', add_commas(npairs(1))), ...
              sprintf('M2+/M2- pairs (n=%s)', add_commas(npairs(2))), ...
              sprintf('M2+/M2+ pairs (n=%s)', add_commas(npairs(3)))};

    h = gobjects(1, 3);
    for k = 1:3
        h(k) = plot(ax, pd.bin_centers, pd.cormean(:, k), 'Color', colors{k}, 'LineWidth', lw);
        eb = errorbar(ax, pd.bin_centers, pd.cormean(:, k), pd.cor_sem(:, k), ...
            'LineStyle', 'none', 'Color', colors{k}, 'LineWidth', eblw, 'CapSize', 0);
        eb.Annotation.LegendInformation.IconDisplayStyle = 'off';
    end

    maxbars = max(pd.cormean + pd.cor_sem, [], 2);
    stars_y = maxbars + star_vspace * diff(ylims);
    for ibin = 1:height(pd)
        ns = pd.sgnf_patch_interpatch(ibin);
        if ns > 0
            text(ax, pd.bin_centers(ibin), stars_y(ibin), repmat('*', 1, ns), ...
                'HorizontalAlignment', 'center', 'VerticalAlignment', 'bottom', ...
                'FontName', fname, 'FontSize', star_fs, 'FontWeight', 'bold', 'Color', 'k');
        end
    end

    xlim(ax, xlims);
    ylim(ax, ylims);
    ax.Box = 'off';
    ax.LineWidth = alw;
    ax.FontName = fname;
    ax.FontSize = fs;
    ax.FontWeight = 'bold';
    legend(ax, h, labels, 'Box', 'off', 'Location', 'northeast', 'FontSize', fs - 2);
    hold(ax, 'off');
end

function add_panel_letter(ax, letter, x_norm, y_norm)
    text(ax, x_norm, y_norm, letter, 'Units', 'normalized', ...
        'FontSize', 18, 'FontWeight', 'bold', 'FontName', 'Arial', ...
        'HorizontalAlignment', 'left', 'VerticalAlignment', 'bottom');
end

function add_sig_bracket(ax, x1, x2, y, vals1, vals2, fname)
[~, p] = ttest2(vals1, vals2);
p = min(1, p * 3); % Bonferroni correction for 3 pairwise tests
if p < 0.0001,     lbl = '****';
elseif p < 0.001,  lbl = '***';
elseif p < 0.01,   lbl = '**';
elseif p < 0.05,   lbl = '*';
else,              lbl = 'ns';
end
tick = 0.004;
plot(ax, [x1 x1 x2 x2], [y-tick y y y-tick], 'k-', 'LineWidth', 1.2);
text(ax, mean([x1 x2]), y + 0.002, lbl, 'HorizontalAlignment', 'center', ...
    'VerticalAlignment', 'bottom', 'FontName', fname, 'FontSize', 9.5, 'FontWeight', 'bold');
end

function s = add_commas(n)
    s = char(java.text.DecimalFormat('#,###').format(round(n)));
end