%% 睡眠占比与脑废物清除速率相关性分析
% 此脚本用于分析睡眠占比与废物剩余百分比之间的关系
% 输入数据格式：第一列为睡眠占比（分钟），第二列为废物剩余百分比（%）

%% 加载数据
% 数据格式：睡眠占比(分钟), 废物剩余百分比(%), [可选] light/dark phase
[filename, pathname] = uigetfile('*.csv', '选择数据文件（睡眠占比,废物剩余百分比,light/dark phase）');
if isequal(filename, 0)
    disp('用户取消选择');
    return;
end
filepath = fullfile(pathname, filename);

% 读取数据（支持带 phase 列；前两列数值，第三列可为 light/dark 文本）
T = readtable(filepath, 'ReadVariableNames', false);
% 前两列转为数值
col1 = T{:, 1};  if iscell(col1), col1 = cellfun(@double, col1); end
col2 = T{:, 2};  if iscell(col2), col2 = cellfun(@double, col2); end
data = [col1(:), col2(:)];
sleep_duration = data(:, 1)/270;   % 睡眠时间占比（相对 4.5 h）
waste_remaining = data(:, 2)/100;  % 废物剩余百分比（%）

% 若存在第三列 phase（light/dark），用于后续小提琴图
has_phase = width(T) >= 3;
if has_phase
    phase_raw = T{:, 3};
    if iscell(phase_raw)
        phase_str = lower(string(phase_raw));
    else
        phase_str = lower(string(phase_raw));
    end
    is_light = contains(phase_str, 'light');
    is_dark  = contains(phase_str, 'dark');
    phase_ok = is_light | is_dark;
else
    phase_ok = false(size(sleep_duration));
end
% waste_remaining = log(waste_remaining/100);
%% 计算清除速率指标
% 废物清除率 = 100% - 废物剩余百分比
clearance_rate = 1 - waste_remaining;

% 清除速率（百分比/分钟）
clearance_rate_per_hour = clearance_rate ./ sleep_duration;

%% 计算相关性
% 1. 睡眠占比 vs 废物剩余百分比
[r_remaining, p_remaining] = corr(sleep_duration, waste_remaining, 'Type', 'Pearson');

% 2. 睡眠占比 vs 清除率
[r_clearance, p_clearance] = corr(sleep_duration, clearance_rate, 'Type', 'Pearson');

% 3. 睡眠占比 vs 清除速率（百分比/分钟）
[r_rate, p_rate] = corr(sleep_duration, clearance_rate_per_hour, 'Type', 'Pearson');

%% 线性回归分析
% 1. 睡眠占比 vs 废物剩余百分比
mdl_remaining = fitlm(sleep_duration, waste_remaining);
slope_remaining = mdl_remaining.Coefficients.Estimate(2);
intercept_remaining = mdl_remaining.Coefficients.Estimate(1);

% 2. 睡眠占比 vs 清除率
mdl_clearance = fitlm(sleep_duration, clearance_rate);
slope_clearance = mdl_clearance.Coefficients.Estimate(2);
intercept_clearance = mdl_clearance.Coefficients.Estimate(1);

% 3. 睡眠占比 vs 清除速率
mdl_rate = fitlm(sleep_duration, clearance_rate_per_hour);
slope_rate = mdl_rate.Coefficients.Estimate(2);
intercept_rate = mdl_rate.Coefficients.Estimate(1);

%% 显示统计结果
fprintf('===== 统计分析结果 =====\n');
fprintf('1. 睡眠占比 vs 废物剩余百分比:\n');
fprintf('   Pearson r = %.3f, p = %.4f\n', r_remaining, p_remaining);
fprintf('   回归方程: 废物剩余百分比 = %.2f + %.2f × 睡眠占比\n\n', intercept_remaining, slope_remaining);

fprintf('2. 睡眠占比 vs 废物清除率:\n');
fprintf('   Pearson r = %.3f, p = %.4f\n', r_clearance, p_clearance);
fprintf('   回归方程: 清除率 = %.2f + %.2f × 睡眠占比\n\n', intercept_clearance, slope_clearance);

fprintf('3. 睡眠占比 vs 清除速率(%%/分钟):\n');
fprintf('   Pearson r = %.3f, p = %.4f\n', r_rate, p_rate);
fprintf('   回归方程: 清除速率 = %.2f + %.2f × 睡眠占比\n', intercept_rate, slope_rate);

%% Visualization
figure('Position', [100, 100, 350, 285], 'Color', 'white');

% Sleep duration vs Waste clearance rate
scatter(sleep_duration, clearance_rate, 80, 'filled', 'MarkerFaceColor', [68/255, 114/255, 196/255]);
% scatter(sleep_duration, clearance_rate, 80, 'filled', 'MarkerFaceColor', [1, 192/255, 0.]);
hold on;

% Draw regression line
x_range = [min(sleep_duration)-0.05, max(sleep_duration)+0.05];
y_fit = intercept_clearance + slope_clearance * x_range;
plot(x_range, y_fit, 'r-', 'LineWidth', 2);

% Add data count (n=xx) in top-left corner
n_data = length(sleep_duration);
text(0.05, 0.95, sprintf('n = %d', n_data), ...
    'Units', 'normalized', 'FontSize', 12, 'BackgroundColor', [1,1,1,0.7], ...
    'FontWeight', 'bold', 'VerticalAlignment', 'top');

% Add statistical information
text(0.05, 0.85, sprintf('r = %.3f\np = %.5f', r_clearance, p_clearance), ...
    'Units', 'normalized', 'FontSize', 12, 'BackgroundColor', [1,1,1,0.7], ...
    'FontWeight', 'bold', 'VerticalAlignment', 'top');

xlabel('Sleep time fraction (of 4.5 h)', 'FontSize', 12);
ylabel('Waste clearance rate', 'FontSize', 12);
% title('Sleep Duration vs Waste Clearance Rate', 'FontSize', 14, 'FontWeight', 'bold');
grid on;
box on;
xlim(x_range);
ylim([0.2 0.8])
set(gca, 'FontSize', 12);

%% 带抖动的散点图：Light vs Dark phase 睡眠时间对比
if has_phase && sum(phase_ok) > 0
    sleep_light = sleep_duration(is_light & phase_ok);
    sleep_dark  = sleep_duration(is_dark & phase_ok);
    if ~isempty(sleep_light) && ~isempty(sleep_dark)
        figure('Position', [150, 150, 320, 280], 'Color', 'white');
        groups = {sleep_light(:), sleep_dark(:)};
        labels = {'Light', 'Dark'};
        x_positions = [1, 2];
        jitter_width = 0.25;   % 水平抖动范围
        rng(42);               % 固定随机种子，便于复现
        ylim([0, 1]);
        xlim([0.5, 2.5]);
        hold on;
        for i = 1:2
            d = groups{i};
            n_i = length(d);
            x_jitter = x_positions(i) + (rand(n_i, 1) - 0.5) * 2 * jitter_width;
            scatter(x_jitter, d, 60, [0.9, 0.2, 0.2], 'filled');  % 红色实心圆
            % 集中趋势：竖线表示 mean ± S.E.M.
            m_i = mean(d);
            sem_i = std(d) / sqrt(n_i);  % 标准误
            if n_i > 1 && sem_i > 0
                plot([x_positions(i), x_positions(i)], [m_i - sem_i, m_i + sem_i], ...
                    'k-', 'LineWidth', 2);
            end
            plot(x_positions(i), m_i, 'ko', 'MarkerSize', 8, 'MarkerFaceColor', 'k');  % 均值点
            % 标注 n（靠近图上方）
            text(x_positions(i), 0.95, sprintf('n = %d', n_i), ...
                'HorizontalAlignment', 'center', 'FontSize', 11, 'FontWeight', 'bold');
        end
        [~, p_phase] = ttest2(sleep_light, sleep_dark);
        set(gca, 'XTick', x_positions, 'XTickLabel', labels, 'FontSize', 12);
        ylabel('Sleep time fraction (of 4.5 h)', 'FontSize', 12);
        title(sprintf('Light vs Dark phase (p = %.4f)', p_phase), 'FontSize', 12);
        box on; grid on;
    end
end

%% 保存结果
[~, name, ~] = fileparts(filename);
save_path = fullfile(pathname, [name '_correlation_results.mat']);

% 保存统计结果
results = struct();
results.correlation.remaining_r = r_remaining;
results.correlation.remaining_p = p_remaining;
results.correlation.clearance_r = r_clearance;
results.correlation.clearance_p = p_clearance;
results.correlation.rate_r = r_rate;
results.correlation.rate_p = p_rate;
results.regression.remaining = mdl_remaining;
results.regression.clearance = mdl_clearance;
results.regression.rate = mdl_rate;
results.data = data;

save(save_path, 'results');
fprintf('\n分析结果已保存到: %s\n', save_path);

%% 导出统计表格
summary_table = table();
summary_table.SleepDuration = sleep_duration;
summary_table.WasteRemaining = waste_remaining;
summary_table.ClearanceRate = clearance_rate;
summary_table.ClearanceRatePerHour = clearance_rate_per_hour;

csv_path = fullfile(pathname, [name '_analysis_results.csv']);
writetable(summary_table, csv_path);
fprintf('分析数据已导出到: %s\n', csv_path);

%% 高级分析：非线性关系探索
figure('Name', '非线性关系探索', 'Position', [200, 200, 1000, 400]);

% 1. 二次多项式拟合
subplot(1,2,1);
scatter(sleep_duration, clearance_rate, 80, 'filled', 'MarkerFaceColor', [0.2, 0.7, 0.4]);
hold on;

% 线性拟合
plot(x_range, intercept_clearance + slope_clearance * x_range, 'r-', 'LineWidth', 1.5);

% 二次多项式拟合
p_quadratic = polyfit(sleep_duration, clearance_rate, 2);
y_quadratic = polyval(p_quadratic, x_range);
plot(x_range, y_quadratic, 'b--', 'LineWidth', 2);

xlabel('睡眠占比 (分钟)');
ylabel('废物清除率 (%)');
title('线性与二次拟合比较');
legend('数据点', '线性拟合', '二次拟合', 'Location', 'best');
grid on;
box on;
xlim(x_range);

% 2. 指数衰减拟合（废物剩余百分比）
subplot(1,2,2);
scatter(sleep_duration, waste_remaining, 80, 'filled', 'MarkerFaceColor', [0.2, 0.4, 0.8]);
hold on;

% 指数衰减模型：waste = a * exp(-b * sleep)
exp_model = fit(sleep_duration, waste_remaining, 'exp1');
plot(exp_model, 'g-');

xlabel('睡眠占比 (分钟)');
ylabel('废物剩余百分比 (%)');
title('指数衰减模型拟合');
legend('数据点', '指数拟合: a*exp(b*x)', 'Location', 'best');
grid on;
box on;
xlim(x_range);

% 计算指数模型的R²
y_pred = exp_model(sleep_duration);
sst = sum((waste_remaining - mean(waste_remaining)).^2);
sse = sum((waste_remaining - y_pred).^2);
exp_r2 = 1 - sse/sst;
fprintf('\n指数衰减模型拟合结果:\n');
fprintf('  公式: waste = %.2f * exp(%.2f * sleep)\n', exp_model.a, exp_model.b);
fprintf('  R² = %.3f\n', exp_r2);