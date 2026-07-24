%% 扩散系数拟合脚本
% 通过拟合时空分辨的光声浓度数据与物理扩散模型来求解有效扩散系数 D
% 模型: C(r,t) = C0 * [1 + 2Dt/σ²]^(-3/2) * exp(-r²/(4Dt + 2σ²))

clear; close all; clc;

%% 1. 配置参数
fprintf('%s\n', repmat('=', 1, 60));
fprintf('扩散系数拟合\n');
fprintf('%s\n', repmat('=', 1, 60));

% 数据文件路径（需要用户提供）
% 数据格式：包含时空浓度数据的结构体或矩阵
% 选项1：从文件加载
data_file = 'Y:\HD7\cyw\experiment\2025-11-5\REG_ph2\T\diffusion_data1.mat';  % 用户需要提供此文件

% 选项2：手动输入数据
% 如果文件不存在，将使用示例数据

% 体素尺寸（单位：mm）
voxel_size = 0.075;  % 需要根据实际情况修改

% 时间点（单位：秒）
% 如果数据中包含时间信息，将从数据中读取
% 否则需要手动指定
time_points = [];  % 如果为空，将从数据中读取或使用示例

%% 2. 扩散模型函数定义（匿名函数）
% 模型: C(r,t) = C0 * [1 + 2Dt/σ²]^(-3/2) * exp(-r²/(4Dt + 2σ²))
% 需要在生成示例数据之前定义
diffusion_model = @(r, t, D, sigma, C0) ...
    C0 .* max((1 + 2 .* D .* max(t, 1e-6) ./ (sigma.^2)), 1e-10).^(-3/2) .* ...
    exp(-abs(r).^2 ./ (4 .* D .* max(t, 1e-6) + 2 .* sigma.^2));

%% 3. 加载或生成数据
fprintf('\n正在加载数据...\n');
% if false

if exist(data_file, 'file')
    load(data_file);
    fprintf('  从文件加载数据: %s\n', data_file);
    
    % 检查数据格式
    if ~exist('r_data', 'var') || ~exist('t_data', 'var') || ~exist('C_data', 'var')
        error('数据文件应包含变量: r_data (径向距离), t_data (时间), C_data (浓度)');
    end
else
    fprintf('  未找到数据文件，生成示例数据用于演示...\n');
    
    % 生成示例数据
    % 真实参数（用于生成示例数据）
    D_true = 5e-6 * 100;  % 5e-6 cm²/s = 5e-4 mm²/s
    sigma_true = 0.5;  % mm
    C0_true = 1.0;
    
    % 生成时空网格
    r_range = 0:0.1:5;  % mm
    t_range = 600:60:36000;  % 秒 (10分钟到60分钟)
    
    [R_grid, T_grid] = meshgrid(r_range, t_range);
    
    % 计算理论浓度
    C_theory = diffusion_model(R_grid(:), T_grid(:), D_true, sigma_true, C0_true);
    
    % 添加噪声
    noise_level = 0.001;
    C_data = C_theory + noise_level * randn(size(C_theory));
    C_data = max(C_data, 0);  % 确保非负
    
    r_data = R_grid(:);
    t_data = T_grid(:);
    
    fprintf('  示例数据生成完成\n');
    fprintf('  数据点数量: %d\n', length(r_data));
    fprintf('  径向距离范围: [%.2f, %.2f] mm\n', min(r_data), max(r_data));
    fprintf('  时间范围: [%.0f, %.0f] 秒\n', min(t_data), max(t_data));
end

% 确保数据是列向量
r_data = r_data(:);
t_data = t_data(:);
C_data = C_data(:);

% 手动排除错误数据
fprintf('\n=== 数据排除选项 ===\n');
fprintf('是否要手动排除一些数据点？\n');
fprintf('  1 - 是，使用图形界面选择\n');
fprintf('  2 - 是，手动输入索引\n');
fprintf('  3 - 否，使用所有数据\n');
exclude_choice = input('请选择 (1/2/3，默认3): ', 's');
if isempty(exclude_choice)
    exclude_choice = '3';
end

exclude_indices = [];
if strcmp(exclude_choice, '1')
    % 方法1：图形界面选择
    fprintf('\n正在打开图形界面进行数据选择...\n');
    exclude_indices = select_data_points_gui(r_data, t_data, C_data);
elseif strcmp(exclude_choice, '2')
    % 方法2：手动输入索引
    fprintf('\n请输入要排除的数据点索引（用空格或逗号分隔，例如: 1 5 10 或 1,5,10）\n');
    fprintf('当前数据点数量: %d\n', length(r_data));
    exclude_input = input('索引: ', 's');
    if ~isempty(exclude_input)
        % 解析输入
        exclude_input = strrep(exclude_input, ',', ' ');
        exclude_indices = str2num(exclude_input);
        exclude_indices = exclude_indices(:);
        % 验证索引有效性
        valid_idx = exclude_indices >= 1 & exclude_indices <= length(r_data);
        exclude_indices = exclude_indices(valid_idx);
    end
end

% 排除选定的数据点
if ~isempty(exclude_indices)
    fprintf('\n排除 %d 个数据点\n', length(exclude_indices));
    fprintf('排除的索引: %s\n', num2str(exclude_indices'));
    
    % 创建保留掩码
    keep_mask = true(size(r_data));
    keep_mask(exclude_indices) = false;
    
    % 应用掩码
    r_data = r_data(keep_mask);
    t_data = t_data(keep_mask);
    C_data = C_data(keep_mask);
    
    fprintf('排除后剩余数据点: %d\n', length(r_data));
else
    fprintf('  不排除任何数据点\n');
end

% 数据归一化：确保首帧注射中心处浓度为1
if exist('injection_center_idx', 'var')
    % 如果提供了注射中心索引
    C0_meas = C_data(injection_center_idx);
else
    % 自动查找：r=0且t最小的点
    [min_t, min_t_idx] = min(t_data);
    zero_r_idx = find(abs(r_data) < 0.1 * voxel_size, 1);
    if ~isempty(zero_r_idx)
        C0_meas = C_data(zero_r_idx);
    else
        % 如果没有r=0的点，使用最小r且最小t的点
        [min_t, ~] = min(t_data);
        t_min_idx = abs(t_data - min_t) < 1;
        r_min_in_tmin = r_data(t_min_idx);
        C_min_in_tmin = C_data(t_min_idx);
        [~, min_r_idx] = min(r_min_in_tmin);
        C0_meas = C_min_in_tmin(min_r_idx);
    end
end

% 归一化
C_data_normalized = C_data;
% C_data_normalized = C_data / C0_meas;


fprintf('  数据归一化完成，C0_meas = %.4f\n', C0_meas);
fprintf('  归一化后浓度范围: [%.4f, %.4f]\n', min(C_data_normalized), max(C_data_normalized));

%% 4. 参数初始化
fprintf('\n正在初始化参数...\n');

% 初始参数估计
% D: 扩散系数 (mm²/s)
D_init = 3.2e-5;  % 初始猜测：5e-6 cm²/s = 5e-4 mm²/s

% sigma: 初始时刻高斯分布的标准差 (mm)
% 通过拟合首帧数据为高斯函数来估计
if ~isempty(time_points)
    t_first = min(time_points);
else
    t_first = min(t_data);
end
first_frame_idx = abs(t_data - t_first) < 1;  % 首帧数据点

if sum(first_frame_idx) > 10
    r_first = r_data(first_frame_idx);
    C_first = C_data_normalized(first_frame_idx);
    
    % 拟合高斯函数: C(r) = A * exp(-r²/(2σ²))
    % 使用对数线性拟合
    valid_idx = C_first > 0.01 & C_first < 5.0;  % 只使用有效数据点，排除异常值
    if sum(valid_idx) > 5
        log_C = log(C_first(valid_idx));
        r2 = r_first(valid_idx).^2;
        
        % 线性拟合: log(C) = log(A) - r²/(2σ²)
        p = polyfit(r2, log_C, 1);
        if p(1) < 0  % 确保斜率为负
            sigma_init = sqrt(-1 / (2 * p(1)));
            sigma_init = max(sigma_init, 0.1);  % 设置最小值
            sigma_init = min(sigma_init, 2.0);  % 设置最大值
        else
            sigma_init = 0.5;  % 默认值
        end
    else
        sigma_init = 0.5;  % 默认值
    end
else
    sigma_init = 0.5;  % 默认值
end

% C0: 初始浓度估计
% 使用首帧r=0附近的平均浓度
if sum(first_frame_idx) > 0
    r_first = r_data(first_frame_idx);
    C_first = C_data_normalized(first_frame_idx);
    center_idx = abs(r_first) < 0.2;  % r < 0.2 mm的点
    if sum(center_idx) > 0
        C0_init = mean(C_first(center_idx));
        C0_init = max(C0_init, 0.5);  % 至少0.5
        C0_init = min(C0_init, 4.0);  % 最多2.0
    else
        C0_init = 1.0;
    end
else
    C0_init = 1.0;
end

% 参数向量: [D, sigma, C0]
p_init = [D_init, sigma_init, C0_init];

fprintf('  初始参数估计:\n');
fprintf('    D = %.4e mm²/s\n', D_init);
fprintf('    σ = %.4f mm\n', sigma_init);
fprintf('    C0 = %.4f\n', C0_init);

%% 5. 非线性最小二乘拟合
fprintf('\n正在进行非线性最小二乘拟合...\n');

% 定义加权残差函数（对r=0附近的数据给予更高权重）
% 权重函数：w = exp(-r²/(2*weight_sigma²))，weight_sigma控制权重衰减
weight_sigma = 1.0;  % mm
weights = exp(-r_data.^2 / (2 * weight_sigma^2));
weights = weights / max(weights);  % 归一化权重

% 定义残差函数（加权）
residual_fun = @(p) sqrt(weights) .* (C_data_normalized - diffusion_model(r_data, t_data, p(1), p(2), p(3)));

% 使用 lsqnonlin 进行拟合（Levenberg-Marquardt算法）
options = optimoptions('lsqnonlin', ...
    'Algorithm', 'levenberg-marquardt', ...
    'Display', 'iter', ...
    'TolFun', 1e-9, ...
    'TolX', 1e-6, ...
    'MaxIterations', 1000, ...
    'MaxFunctionEvaluations', 10000);

% 参数边界（根据初始估计调整）
lb = [1e-6, 0.01, 0.5];  % 下界: [D_min, sigma_min, C0_min]
ub = [1e-1, 3.0, 4.0];   % 上界: [D_max, sigma_max, C0_max]

fprintf('  开始迭代优化（使用加权最小二乘）...\n');
fprintf('  权重函数参数: weight_sigma = %.2f mm\n', weight_sigma);

% 多起点优化以提高找到全局最优的概率
n_starts = 5;
best_resnorm = inf;
best_p_opt = p_init;
best_output = [];
best_exitflag = 0;

% 临时关闭迭代显示（除了第一次）
options_quiet = optimoptions(options, 'Display', 'off');

for start_idx = 1:n_starts
    if start_idx == 1
        % 第一次使用初始估计，显示迭代过程
        p_start = p_init;
        opts_use = options;
        fprintf('  起点 %d/%d (初始估计)...\n', start_idx, n_starts);
    else
        % 其他起点在初始值附近随机扰动，不显示迭代
        p_start = p_init .* (1 + 0.2 * (rand(size(p_init)) - 0.5));
        p_start(1) = max(lb(1), min(ub(1), p_start(1)));  % D
        p_start(2) = max(lb(2), min(ub(2), p_start(2)));  % sigma
        p_start(3) = max(lb(3), min(ub(3), p_start(3)));  % C0
        opts_use = options_quiet;
        fprintf('  起点 %d/%d (随机扰动)...\n', start_idx, n_starts);
    end
    
    try
        [p_temp, resnorm_temp, ~, exitflag_temp, output_temp] = lsqnonlin(residual_fun, p_start, lb, ub, opts_use);
        if resnorm_temp < best_resnorm && exitflag_temp > 0
            best_resnorm = resnorm_temp;
            best_p_opt = p_temp;
            best_output = output_temp;
            best_exitflag = exitflag_temp;
            fprintf('    -> 找到更好的解，残差 = %.6f\n', resnorm_temp);
        end
    catch
        % 如果某个起点失败，继续下一个
        fprintf('    -> 优化失败，跳过\n');
        continue;
    end
end

fprintf('  多起点优化完成，最佳残差 = %.6f\n', best_resnorm);

p_opt = best_p_opt;
resnorm = best_resnorm;
output = best_output;
exitflag = best_exitflag;

D_opt = p_opt(1);
sigma_opt = p_opt(2);
C0_opt = p_opt(3);

fprintf('\n  拟合完成！\n');
if exist('output', 'var')
    fprintf('  迭代次数: %d\n', output.iterations);
    fprintf('  函数评估次数: %d\n', output.funcCount);
end
if exist('exitflag', 'var')
    fprintf('  退出标志: %d\n', exitflag);
end
fprintf('  残差平方和: %.6f\n', resnorm);

fprintf('\n  最优参数:\n');
fprintf('    D = %.4e mm²/s = %.4e cm²/s\n', D_opt, D_opt/100);
fprintf('    σ = %.4f mm\n', sigma_opt);
fprintf('    C0 = %.4f\n', C0_opt);

%% 6. 拟合优度评估
fprintf('\n正在评估拟合优度...\n');

% 计算模型预测值
C_pred = diffusion_model(r_data, t_data, D_opt, sigma_opt, C0_opt);

% 计算残差
residuals = C_data_normalized - C_pred;

% R² (决定系数)
SS_res = sum(residuals.^2);
SS_tot = sum((C_data_normalized - mean(C_data_normalized)).^2);
R_squared = 1 - SS_res / SS_tot;

% RMSE (均方根误差)
N = length(C_data_normalized);
RMSE = sqrt(SS_res / N);

fprintf('  拟合优度指标:\n');
fprintf('    R² = %.4f\n', R_squared);
fprintf('    RMSE = %.6f\n', RMSE);

%% 7. 参数不确定性估计
fprintf('\n正在估计参数不确定性...\n');

% 计算雅可比矩阵
n_params = 3;
J = zeros(N, n_params);

% 数值计算雅可比矩阵
epsilon = 1e-8;
for i = 1:n_params
    p_perturbed = p_opt;
    p_perturbed(i) = p_opt(i) + epsilon;
    C_perturbed = diffusion_model(r_data, t_data, p_perturbed(1), p_perturbed(2), p_perturbed(3));
    J(:, i) = (C_perturbed - C_pred) / epsilon;
end

% 计算协方差矩阵
residual_variance = SS_res / (N - n_params);
cov_matrix = residual_variance * inv(J' * J);

% 标准误差
SE_D = sqrt(cov_matrix(1, 1));
SE_sigma = sqrt(cov_matrix(2, 2));
SE_C0 = sqrt(cov_matrix(3, 3));

% 95% 置信区间
t_critical = 1.96;  % 95%置信区间对应的t值（大样本近似）
CI_D = [D_opt - t_critical * SE_D, D_opt + t_critical * SE_D];
CI_sigma = [sigma_opt - t_critical * SE_sigma, sigma_opt + t_critical * SE_sigma];
CI_C0 = [C0_opt - t_critical * SE_C0, C0_opt + t_critical * SE_C0];

fprintf('  参数不确定性:\n');
fprintf('    D: %.4e ± %.4e mm²/s (95%% CI: [%.4e, %.4e])\n', ...
    D_opt, SE_D, CI_D(1), CI_D(2));
fprintf('    σ: %.4f ± %.4f mm (95%% CI: [%.4f, %.4f])\n', ...
    sigma_opt, SE_sigma, CI_sigma(1), CI_sigma(2));
fprintf('    C0: %.4f ± %.4f (95%% CI: [%.4f, %.4f])\n', ...
    C0_opt, SE_C0, CI_C0(1), CI_C0(2));

%% 8. 可视化结果
fprintf('\n正在生成可视化图表...\n');

% 8.1 拟合结果对比图
figure('Position', [100, 100, 1400, 800]);

% 子图1：实测值 vs 预测值散点图
subplot(2, 3, 1);
scatter(C_data_normalized, C_pred, 20, 'filled', 'MarkerFaceAlpha', 0.5);
hold on;
plot([0, 1], [0, 1], 'r--', 'LineWidth', 2);
xlabel('实测浓度 C^{meas}', 'FontSize', 12);
ylabel('预测浓度 C^{pred}', 'FontSize', 12);
title(sprintf('拟合质量 (R² = %.4f)', R_squared), 'FontSize', 12, 'FontWeight', 'bold');
grid on;
legend('数据点', 'y=x', 'Location', 'best');

% 子图2：残差分布
subplot(2, 3, 2);
histogram(residuals, 30, 'FaceColor', 'blue', 'FaceAlpha', 0.6);
xlabel('残差', 'FontSize', 12);
ylabel('频数', 'FontSize', 12);
title('残差分布', 'FontSize', 12, 'FontWeight', 'bold');
grid on;

% 子图3：残差 vs 预测值
subplot(2, 3, 3);
scatter(C_pred, residuals, 20, 'filled', 'MarkerFaceAlpha', 0.5);
hold on;
plot([0, 1], [0, 0], 'r--', 'LineWidth', 2);
xlabel('预测浓度', 'FontSize', 12);
ylabel('残差', 'FontSize', 12);
title('残差 vs 预测值', 'FontSize', 12, 'FontWeight', 'bold');
grid on;

% 子图4-6：不同时间点的空间分布对比
unique_times = unique(t_data);
if length(unique_times) >= 3
    selected_times = unique_times(round(linspace(1, length(unique_times)/2, 3)));
    for i = 1:3
        subplot(2, 3, 3 + i);
        t_sel = selected_times(i);
        idx = abs(t_data - t_sel) < 1;
        
        r_sel = r_data(idx);
        C_meas_sel = C_data_normalized(idx);
        C_pred_sel = C_pred(idx);
        
        % 按r排序
        [r_sorted, sort_idx] = sort(r_sel);
        C_meas_sorted = C_meas_sel(sort_idx);
        C_pred_sorted = C_pred_sel(sort_idx);
        
        plot(r_sorted, C_meas_sorted, 'bo', 'MarkerSize', 6, 'MarkerFaceColor', 'b'); hold on;
        plot(r_sorted, C_pred_sorted, 'r-', 'LineWidth', 2);
        xlabel('径向距离 r (mm)', 'FontSize', 11);
        ylabel('归一化浓度', 'FontSize', 11);
        title(sprintf('t = %.0f 秒', t_sel), 'FontSize', 11, 'FontWeight', 'bold');
        legend('实测', '拟合', 'Location', 'best');
        grid on;
    end
end

sgtitle(sprintf('扩散系数拟合结果 (D = %.4e mm²/s, R² = %.4f)', D_opt, R_squared), ...
    'FontSize', 14, 'FontWeight', 'bold');

% 8.2 C(r,t) 随 t 的变化曲线
figure('Position', [100, 100, 1400, 600]);

% 选择几个不同的径向距离r（选择有代表性的r值）
unique_r = unique(r_data);
r_min = min(unique_r);
r_max = max(unique_r);

% 选择4个代表性的r值：最小、1/3、2/3、最大
n_r_plots = 4;
selected_r = zeros(n_r_plots, 1);
selected_r(1) = r_min;
selected_r(2) = r_min + (r_max - r_min) / 3;
selected_r(3) = r_min + 2 * (r_max - r_min) / 3;
selected_r(4) = r_max;

% 为每个选定的r绘制C随t的变化
for i = 1:n_r_plots
    subplot(2, 2, i);
    r_target = selected_r(i);
    
    % 找到最接近目标r的数据点
    [~, closest_idx] = min(abs(r_data - r_target));
    r_actual = r_data(closest_idx);
    
    % 选择该r的所有数据点（允许小的容差）
    idx = abs(r_data - r_actual) < 0.05;  % 容差0.05 mm
    
    if sum(idx) > 0
        t_sel = t_data(idx);
        C_meas_sel = C_data_normalized(idx);
        C_pred_sel = C_pred(idx);
        
        % 按t排序
        [t_sorted, sort_idx] = sort(t_sel);
        C_meas_sorted = C_meas_sel(sort_idx);
        C_pred_sorted = C_pred_sel(sort_idx);
        
        plot(t_sorted, C_meas_sorted, 'bo', 'MarkerSize', 6, 'MarkerFaceColor', 'b'); hold on;
        plot(t_sorted, C_pred_sorted, 'r-', 'LineWidth', 2);
        xlabel('时间 t (s)', 'FontSize', 11);
        ylabel('归一化浓度', 'FontSize', 11);
        title(sprintf('r = %.2f mm', r_actual), 'FontSize', 11, 'FontWeight', 'bold');
        legend('实测', '拟合', 'Location', 'best');
        grid on;
    else
        % 如果没有数据点，显示空白图
        text(0.5, 0.5, sprintf('r = %.2f mm\n无数据', r_target), ...
            'HorizontalAlignment', 'center', 'FontSize', 11);
        xlabel('时间 t (s)', 'FontSize', 11);
        ylabel('归一化浓度', 'FontSize', 11);
        title(sprintf('r = %.2f mm', r_target), 'FontSize', 11, 'FontWeight', 'bold');
    end
end

sgtitle(sprintf('浓度随时间变化 (D = %.4e mm²/s)', D_opt), ...
    'FontSize', 14, 'FontWeight', 'bold');

%% 9. 保存结果
fprintf('\n正在保存结果...\n');

output_file = './diffusion_fitting_results.mat';
save(output_file, ...
    'r_data', 't_data', 'C_data_normalized', ...
    'D_opt', 'sigma_opt', 'C0_opt', ...
    'SE_D', 'SE_sigma', 'SE_C0', ...
    'CI_D', 'CI_sigma', 'CI_C0', ...
    'R_squared', 'RMSE', ...
    'C_pred', 'residuals', ...
    'cov_matrix', 'J');

fprintf('  结果已保存到: %s\n', output_file);

% 保存文本摘要
summary_file = './diffusion_fitting_summary.txt';
fid = fopen(summary_file, 'w');
fprintf(fid, '扩散系数拟合结果摘要\n');
fprintf(fid, '%s\n', repmat('=', 1, 60));
fprintf(fid, '\n最优参数:\n');
fprintf(fid, '  D = %.4e mm²/s = %.4e cm²/s\n', D_opt, D_opt/100);
fprintf(fid, '  σ = %.4f mm\n', sigma_opt);
fprintf(fid, '  C0 = %.4f\n', C0_opt);
fprintf(fid, '\n参数不确定性 (95%% 置信区间):\n');
fprintf(fid, '  D: %.4e ± %.4e mm²/s [%.4e, %.4e]\n', D_opt, SE_D, CI_D(1), CI_D(2));
fprintf(fid, '  σ: %.4f ± %.4f mm [%.4f, %.4f]\n', sigma_opt, SE_sigma, CI_sigma(1), CI_sigma(2));
fprintf(fid, '  C0: %.4f ± %.4f [%.4f, %.4f]\n', C0_opt, SE_C0, CI_C0(1), CI_C0(2));
fprintf(fid, '\n拟合优度:\n');
fprintf(fid, '  R² = %.4f\n', R_squared);
fprintf(fid, '  RMSE = %.6f\n', RMSE);
fprintf(fid, '\n数据统计:\n');
fprintf(fid, '  数据点数量: %d\n', N);
fprintf(fid, '  径向距离范围: [%.2f, %.2f] mm\n', min(r_data), max(r_data));
fprintf(fid, '  时间范围: [%.0f, %.0f] 秒\n', min(t_data), max(t_data));
fclose(fid);

fprintf('  文本摘要已保存到: %s\n', summary_file);

%% 10. 输出总结
fprintf('\n%s\n', repmat('=', 1, 60));
fprintf('拟合完成！\n');
fprintf('%s\n', repmat('=', 1, 60));
fprintf('\n总结:\n');
fprintf('  - 扩散系数 D = %.4e mm²/s = %.4e cm²/s\n', D_opt, D_opt/100);
fprintf('  - 初始标准差 σ = %.4f mm\n', sigma_opt);
fprintf('  - 初始浓度 C0 = %.4f\n', C0_opt);
fprintf('  - 拟合优度 R² = %.4f\n', R_squared);
fprintf('  - 均方根误差 RMSE = %.6f\n', RMSE);
fprintf('\n');

%% ========== 辅助函数 ==========

function exclude_indices = select_data_points_gui(r_data, t_data, C_data)
    % 图形界面选择要排除的数据点
    % 返回：要排除的数据点索引
    % 按每110个点一组，以t_data为x轴绘制
    
    exclude_indices = [];
    
    % 按原始索引顺序分组（不排序）
    % 计算分组数量
    points_per_group = 110;
    num_groups = ceil(length(t_data) / points_per_group);
    
    % 创建图形窗口
    fig = figure('Name', '数据点选择 - 点击或画框选择要排除的点（按索引分组）', ...
                 'Position', [100, 100, 1400, 900], ...
                 'WindowButtonDownFcn', @mouseDownCallback, ...
                 'WindowButtonMotionFcn', @mouseMoveCallback, ...
                 'WindowButtonUpFcn', @mouseUpCallback);
    
    % 存储数据（原始索引）
    fig.UserData.r_data = r_data;
    fig.UserData.t_data = t_data;
    fig.UserData.C_data = C_data;
    fig.UserData.exclude_indices = [];
    fig.UserData.points_per_group = points_per_group;
    fig.UserData.is_dragging = false;
    fig.UserData.drag_start = [];
    fig.UserData.rect_handle = [];
    
    % 创建子图：每行显示一组
    % 计算子图布局（每行最多3个）
    cols_per_row = 3;
    rows = ceil(num_groups / cols_per_row);
    
    % 为每组创建子图
    ax_handles = [];
    for group = 1:num_groups
        start_idx = (group - 1) * points_per_group + 1;
        end_idx = min(group * points_per_group, length(t_data));
        group_idx = start_idx:end_idx;
        
        % 计算子图位置
        row = ceil(group / cols_per_row);
        col = mod(group - 1, cols_per_row) + 1;
        subplot_idx = (row - 1) * cols_per_row + col;
        
        subplot(rows, cols_per_row, subplot_idx);
        
        % 绘制C-t图（该组数据，按原始索引顺序）
        scatter(t_data(group_idx), C_data(group_idx), 30, r_data(group_idx), ...
                'filled', 'MarkerFaceAlpha', 0.6);
        colorbar;
        xlabel('时间 t (s)', 'FontSize', 10);
        ylabel('浓度 C', 'FontSize', 10);
        title(sprintf('组 %d (索引 %d-%d)', group, start_idx, end_idx), ...
              'FontSize', 11, 'FontWeight', 'bold');
        grid on;
        hold on;
        
        ax_handles(group) = gca;
    end
    
    fig.UserData.ax_handles = ax_handles;
    
    % 添加说明文本
    uicontrol('Style', 'text', ...
              'String', '操作说明：1) 点击数据点选择/取消  2) 拖拽画框批量选择  3) 点击"完成"确认', ...
              'Position', [10, 10, 700, 30], ...
              'FontSize', 10, ...
              'HorizontalAlignment', 'left');
    
    % 添加完成按钮
    btn_done = uicontrol('Style', 'pushbutton', ...
                        'String', '完成选择', ...
                        'Position', [650, 10, 100, 30], ...
                        'FontSize', 11, ...
                        'Callback', @doneCallback);
    
    % 添加清除按钮
    btn_clear = uicontrol('Style', 'pushbutton', ...
                          'String', '清除所有选择', ...
                          'Position', [760, 10, 120, 30], ...
                          'FontSize', 11, ...
                          'Callback', @clearCallback);
    
    % 添加统计信息显示
    info_text = uicontrol('Style', 'text', ...
                          'String', sprintf('已选择: 0 个点'), ...
                          'Position', [890, 10, 200, 30], ...
                          'FontSize', 11, ...
                          'HorizontalAlignment', 'left');
    fig.UserData.info_text = info_text;
    
    % 鼠标按下回调函数
    function mouseDownCallback(src, ~)
        current_ax = gca;
        if ~ismember(current_ax, ax_handles)
            return;
        end
        
        % 获取鼠标位置
        cp = get(current_ax, 'CurrentPoint');
        fig.UserData.drag_start = cp(1, 1:2);  % [t, C]
        fig.UserData.is_dragging = true;
        fig.UserData.current_ax = current_ax;
        
        % 删除之前的矩形框
        if ~isempty(fig.UserData.rect_handle) && isvalid(fig.UserData.rect_handle)
            delete(fig.UserData.rect_handle);
        end
        fig.UserData.rect_handle = [];
    end
    
    % 鼠标移动回调函数（拖拽时显示矩形框）
    function mouseMoveCallback(src, ~)
        if ~fig.UserData.is_dragging
            return;
        end
        
        current_ax = fig.UserData.current_ax;
        if ~ismember(current_ax, ax_handles)
            return;
        end
        
        % 获取当前鼠标位置
        cp = get(current_ax, 'CurrentPoint');
        current_pos = cp(1, 1:2);  % [t, C]
        
        % 计算矩形框的坐标
        t_min = min(fig.UserData.drag_start(1), current_pos(1));
        t_max = max(fig.UserData.drag_start(1), current_pos(1));
        C_min = min(fig.UserData.drag_start(2), current_pos(2));
        C_max = max(fig.UserData.drag_start(2), current_pos(2));
        
        % 删除旧的矩形框
        if ~isempty(fig.UserData.rect_handle) && isvalid(fig.UserData.rect_handle)
            delete(fig.UserData.rect_handle);
        end
        
        % 绘制新的矩形框
        axes(current_ax);
        hold on;
        fig.UserData.rect_handle = rectangle('Position', [t_min, C_min, t_max-t_min, C_max-C_min], ...
                                             'EdgeColor', 'r', 'LineWidth', 2, 'LineStyle', '--');
    end
    
    % 鼠标释放回调函数
    function mouseUpCallback(src, ~)
        if ~fig.UserData.is_dragging
            return;
        end
        
        current_ax = fig.UserData.current_ax;
        if ~ismember(current_ax, ax_handles)
            fig.UserData.is_dragging = false;
            return;
        end
        
        % 获取鼠标释放位置
        cp = get(current_ax, 'CurrentPoint');
        drag_end = cp(1, 1:2);  % [t, C]
        
        % 计算矩形框范围
        t_min = min(fig.UserData.drag_start(1), drag_end(1));
        t_max = max(fig.UserData.drag_start(1), drag_end(1));
        C_min = min(fig.UserData.drag_start(2), drag_end(2));
        C_max = max(fig.UserData.drag_start(2), drag_end(2));
        
        % 判断是点击还是拖拽（如果移动距离很小，认为是点击）
        drag_distance = sqrt((drag_end(1) - fig.UserData.drag_start(1))^2 + ...
                           (drag_end(2) - fig.UserData.drag_start(2))^2);
        
        % 确定当前是哪个组
        current_group = find(ax_handles == current_ax, 1);
        if isempty(current_group)
            fig.UserData.is_dragging = false;
            return;
        end
        
        % 获取该组的数据索引
        start_idx = (current_group - 1) * points_per_group + 1;
        end_idx = min(current_group * points_per_group, length(t_data));
        group_idx = start_idx:end_idx;
        
        % 获取该组的数据
        t_group = t_data(group_idx);
        C_group = C_data(group_idx);
        
        if drag_distance < 0.01  % 点击模式（阈值很小，基本是点击）
            % 点击模式：选择单个点
            distances = sqrt((t_group - fig.UserData.drag_start(1)).^2 + ...
                           (C_group - fig.UserData.drag_start(2)).^2);
            [~, local_idx] = min(distances);
            original_idx = group_idx(local_idx);
            
            % 切换选择状态
            if ismember(original_idx, fig.UserData.exclude_indices)
                fig.UserData.exclude_indices = setdiff(fig.UserData.exclude_indices, original_idx);
            else
                fig.UserData.exclude_indices = [fig.UserData.exclude_indices; original_idx];
            end
        else
            % 拖拽模式：选择框内的所有点
            % 找到框内的点
            in_box = (t_group >= t_min) & (t_group <= t_max) & ...
                     (C_group >= C_min) & (C_group <= C_max);
            selected_in_group = group_idx(in_box);
            
            % 切换框内点的选择状态
            for idx = selected_in_group
                if ismember(idx, fig.UserData.exclude_indices)
                    fig.UserData.exclude_indices = setdiff(fig.UserData.exclude_indices, idx);
                else
                    fig.UserData.exclude_indices = [fig.UserData.exclude_indices; idx];
                end
            end
        end
        
        % 删除矩形框
        if ~isempty(fig.UserData.rect_handle) && isvalid(fig.UserData.rect_handle)
            delete(fig.UserData.rect_handle);
        end
        fig.UserData.rect_handle = [];
        fig.UserData.is_dragging = false;
        
        % 更新显示
        updateDisplay();
    end
    
    % 更新显示
    function updateDisplay()
        exclude_idx = fig.UserData.exclude_indices;
        
        % 更新所有组的子图
        for group = 1:num_groups
            start_idx = (group - 1) * points_per_group + 1;
            end_idx = min(group * points_per_group, length(t_data));
            group_idx = start_idx:end_idx;
            
            % 该组内要排除的点（原始索引）
            exclude_in_group = intersect(exclude_idx, group_idx);
            keep_in_group = setdiff(group_idx, exclude_in_group);
            
            % 更新该组子图
            axes(ax_handles(group));
            cla;
            
            % 绘制保留的点
            if ~isempty(keep_in_group)
                scatter(t_data(keep_in_group), C_data(keep_in_group), 30, ...
                       r_data(keep_in_group), 'filled', 'MarkerFaceAlpha', 0.6);
            end
            
            % 绘制排除的点（红色X）
            if ~isempty(exclude_in_group)
                scatter(t_data(exclude_in_group), C_data(exclude_in_group), 50, ...
                       'r', 'x', 'LineWidth', 2);
            end
            
            colorbar;
            xlabel('时间 t (s)', 'FontSize', 10);
            ylabel('浓度 C', 'FontSize', 10);
            title(sprintf('组 %d (索引 %d-%d, 已排除: %d)', group, start_idx, end_idx, ...
                  length(exclude_in_group)), 'FontSize', 11, 'FontWeight', 'bold');
            grid on;
            hold on;
        end
        
        % 更新统计信息
        set(fig.UserData.info_text, 'String', ...
            sprintf('已选择排除: %d 个点', length(exclude_idx)));
    end
    
    % 完成回调
    function doneCallback(~, ~)
        exclude_indices = fig.UserData.exclude_indices;
        uiresume(fig);
    end
    
    % 清除回调
    function clearCallback(~, ~)
        fig.UserData.exclude_indices = [];
        updateDisplay();
    end
    
    % 初始化显示
    updateDisplay();
    
    % 等待用户完成选择
    uiwait(fig);
    
    % 获取结果
    if isvalid(fig)
        exclude_indices = fig.UserData.exclude_indices;
        close(fig);
    else
        exclude_indices = [];
    end
end

