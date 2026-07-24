%% 将统计结果汇总
% 功能：读取多个Excel文件（来自FP790_seclect.m的输出）并汇总为一个文件

clear; close all; clc;

%% 方法1：手动指定要汇总的Excel文件列表
% 请修改以下路径为实际的Excel文件路径
excel_files = {
    'Y:\HD7\cyw\experiment\2025-4-1\REG_M2\T\flu_rt统计结果a.xlsx';
%     'Y:\HD7\cyw\experiment\2025-4-1\REG_M2\T\flu_rt统计结果c.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-1\REG_M3\T\flu_rt统计结果a.xlsx';
%     'Y:\HD7\cyw\experiment\2025-4-1\REG_M3\T\flu_rt统计结果b.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-1\REG_M4\T\flu_rt统计结果a.xlsx';
%     'Y:\HD7\cyw\experiment\2025-4-1\REG_M4\T\flu_rt统计结果b.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-2\REG_M5\T\flu_rt统计结果a.xlsx';
%     'Y:\HD7\cyw\experiment\2025-4-2\REG_M5\T\flu_rt统计结果c.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-2\REG_M6\T\flu_rt统计结果a.xlsx';
%     'Y:\HD7\cyw\experiment\2025-4-2\REG_M6\T\flu_rt统计结果c.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-6\REG_M7\T\flu_rt统计结果a.xlsx';
%     'Y:\HD7\cyw\experiment\2025-4-6\REG_M7\T\flu_rt统计结果c.xlsx';
%     'Y:\HD7\cyw\experiment\2025-4-6\REG_M8\T\flu_rt统计结果b.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-7\REG_M9\T\flu_rt统计结果a.xlsx';
%     'Y:\HD7\cyw\experiment\2025-4-7\REG_M9\T\flu_rt统计结果b.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-7\REG_M10\T\flu_rt统计结果a.xlsx';
%     'Y:\HD7\cyw\experiment\2025-4-7\REG_M10\T\flu_rt统计结果b.xlsx';
    % 添加更多文件路径...
};

%% 方法2：自动搜索指定目录下的所有统计结果Excel文件
% 取消注释以下代码以使用自动搜索功能
% base_dir = 'Y:\HD7\cyw\experiment\';
% search_pattern = '*统计结果*.xlsx';
% 
% % 搜索所有匹配的Excel文件
% excel_files = {};
% dirs = dir(base_dir);
% for i = 1:length(dirs)
%     if dirs(i).isdir && ~strcmp(dirs(i).name, '.') && ~strcmp(dirs(i).name, '..')
%         subdir = fullfile(base_dir, dirs(i).name);
%         files = dir(fullfile(subdir, '**', search_pattern));
%         for j = 1:length(files)
%             excel_files{end+1} = fullfile(files(j).folder, files(j).name);
%         end
%     end
% end

%% 读取并汇总所有Excel文件
if isempty(excel_files)
    error('未找到要汇总的Excel文件，请检查文件路径');
end

fprintf('找到 %d 个Excel文件需要汇总\n', length(excel_files));

% 初始化汇总表格
all_data = [];
file_labels = {};

for i = 1:length(excel_files)
    file_path = excel_files{i};
    
    % 检查文件是否存在
    if ~isfile(file_path)
        warning('文件不存在，跳过: %s', file_path);
        continue;
    end
    
    fprintf('正在读取文件 %d/%d: %s\n', i, length(excel_files), file_path);
    
    try
        % 读取Excel文件
        data = readtable(file_path);
        
        % 从文件路径中提取标识信息（例如：REG_M2, REG_M5等）
        [file_dir, ~, ~] = fileparts(file_path);
        path_parts = strsplit(file_dir, filesep);
        
        % 尝试找到REG_M*或类似的标识
        label = 'Unknown';
        for j = 1:length(path_parts)
            if contains(path_parts{j}, 'REG_')
                label = path_parts{j};
                break;
            elseif contains(path_parts{j}, 'M') && ~isempty(regexp(path_parts{j}, 'M\d+', 'once'))
                label = path_parts{j};
                break;
            end
        end
        
        % 添加标识列
        data.Source = repmat({label}, height(data), 1);
        data.FileIndex = repmat(i, height(data), 1);
        
        % 添加到汇总数据
        if isempty(all_data)
            all_data = data;
        else
            % 确保列名一致
            common_vars = intersect(all_data.Properties.VariableNames, data.Properties.VariableNames);
            all_data = [all_data(:, common_vars); data(:, common_vars)];
        end
        
        file_labels{end+1} = label;
        fprintf('  成功读取，包含 %d 行数据\n', height(data));
        
    catch ME
        warning('读取文件失败: %s\n错误信息: %s', file_path, ME.message);
        continue;
    end
end

if isempty(all_data)
    error('未能读取任何有效数据');
end

%% 保存汇总结果
% output_dir = fileparts(excel_files{1});
% output_file = fullfile(output_dir, '统计结果汇总c.xlsx');
% 
% fprintf('\n正在保存汇总结果到: %s\n', output_file);
% writetable(all_data, output_file);

%% 按照Index和FileIndex组织数据矩阵
% 功能：将同一metric的数据按照时间（Index）和鼠编号（FileIndex）组织成矩阵
% 按照195-223行的绘图逻辑进行汇总

fprintf('\n=== 组织数据矩阵 ===\n');

% 获取所有唯一的时间点和鼠编号
unique_indices = unique(all_data.Index);
unique_file_indices = unique(all_data.FileIndex);

fprintf('时间点数: %d\n', length(unique_indices));
fprintf('鼠数量: %d\n', length(unique_file_indices));

% 定义要处理的metrics
metrics = {'Volume', 'Total_Sum', 'nFA', 'DCI'};

% 创建Excel写入器（使用多个工作表）
matrix_output_file = fullfile(output_dir, 'dci统计结果矩阵汇总a.xlsx');
if exist(matrix_output_file, 'file')
    delete(matrix_output_file);  % 删除已存在的文件
end

% 为每个metric创建矩阵并写入Excel
for m = 1:length(metrics)
    metric_name = metrics{m};
    
    if ~ismember(metric_name, all_data.Properties.VariableNames)
        warning('Metric %s 不存在于数据中，跳过', metric_name);
        continue;
    end
    
    % 创建矩阵：行=时间点，列=鼠编号
    matrix = NaN(length(unique_indices), length(unique_file_indices));
    
    % 填充矩阵
    for i = 1:length(unique_indices)
        idx = unique_indices(i);
        for j = 1:length(unique_file_indices)
            file_idx = unique_file_indices(j);
            
            % 找到对应的数据
            mask = (all_data.Index == idx) & (all_data.FileIndex == file_idx);
            if any(mask)
                value = all_data.(metric_name)(mask);
                if ~isempty(value) && ~isnan(value(1))
                    matrix(i, j) = value(1);
                end
            end
        end
    end
    
    % 创建表格（添加行和列标签）
    % 列名：鼠编号（FileIndex）
    col_names = cell(1, length(unique_file_indices));
    for j = 1:length(unique_file_indices)
        col_names{j} = sprintf('Mouse_%d', unique_file_indices(j));
    end
    
    % 行名：时间点（Index）
    row_names = cell(length(unique_indices), 1);
    for i = 1:length(unique_indices)
        row_names{i} = sprintf('Time_%d', unique_indices(i));
    end
    
    % 创建表格
    metric_table = array2table(matrix, 'VariableNames', col_names, 'RowNames', row_names);
    
    % 添加时间点列（作为第一列）
    metric_table = [table(unique_indices, 'VariableNames', {'Index'}), metric_table];
    
    % 写入Excel（每个metric一个工作表）
    writetable(metric_table, matrix_output_file, 'Sheet', metric_name, 'WriteRowNames', false);
    
    fprintf('  %s: 矩阵大小 [%d x %d], 有效数据点: %d\n', ...
        metric_name, size(matrix, 1), size(matrix, 2), sum(~isnan(matrix(:))));
end

fprintf('\n数据矩阵已保存到: %s\n', matrix_output_file);
fprintf('每个metric保存在独立的工作表中\n');

fprintf('汇总完成！\n');
fprintf('总计: %d 个文件，%d 行数据\n', length(file_labels), height(all_data));
fprintf('数据来源: %s\n', strjoin(unique(file_labels), ', '));

%% 显示汇总统计信息
fprintf('\n=== 汇总统计信息 ===\n');
fprintf('列名: %s\n', strjoin(all_data.Properties.VariableNames, ', '));
fprintf('数据行数: %d\n', height(all_data));
fprintf('数据列数: %d\n', width(all_data));

% 按来源分组统计
if ismember('Source', all_data.Properties.VariableNames)
    fprintf('\n按来源分组统计:\n');
    [groups, ~, group_idx] = unique(all_data.Source);
    for i = 1:length(groups)
        count = sum(group_idx == i);
        fprintf('  %s: %d 行\n', groups{i}, count);
    end
end

%% 可选：绘制汇总数据的可视化
% 取消注释以下代码以生成汇总可视化
% figure('Name', '汇总数据可视化', 'Position', [100, 100, 1400, 800]);
% 
% if ismember('Volume', all_data.Properties.VariableNames) && ismember('Source', all_data.Properties.VariableNames)
%     subplot(2, 2, 1);
%     gscatter(all_data.Index, all_data.Volume, all_data.Source);
%     xlabel('Time Index');
%     ylabel('Volume');
%     title('Volume by Source');
%     legend('Location', 'best');
%     grid on;
% end
% 
% if ismember('Total_Sum', all_data.Properties.VariableNames) && ismember('Source', all_data.Properties.VariableNames)
%     subplot(2, 2, 2);
%     gscatter(all_data.Index, all_data.Total_Sum, all_data.Source);
%     xlabel('Time Index');
%     ylabel('Total Sum');
%     title('Total Sum by Source');
%     legend('Location', 'best');
%     grid on;
% end
% 
% if ismember('nFA', all_data.Properties.VariableNames) && ismember('Source', all_data.Properties.VariableNames)
%     subplot(2, 2, 3);
%     valid_nFA = ~isnan(all_data.nFA);
%     if any(valid_nFA)
%         gscatter(all_data.Index(valid_nFA), all_data.nFA(valid_nFA), all_data.Source(valid_nFA));
%         xlabel('Time Index');
%         ylabel('nFA');
%         title('nFA by Source');
%         legend('Location', 'best');
%         grid on;
%     end
% end
% 
% if ismember('DCI', all_data.Properties.VariableNames) && ismember('Source', all_data.Properties.VariableNames)
%     subplot(2, 2, 4);
%     valid_DCI = ~isnan(all_data.DCI);
%     if any(valid_DCI)
%         gscatter(all_data.Index(valid_DCI), all_data.DCI(valid_DCI), all_data.Source(valid_DCI));
%         xlabel('Time Index');
%         ylabel('DCI');
%         title('DCI by Source');
%         legend('Location', 'best');
%         grid on;
%     end
% end
% 
% sgtitle('汇总数据可视化', 'FontSize', 14, 'FontWeight', 'bold');


%% 读取三个矩阵汇总文件并绘图
% 读取统计结果矩阵汇总a.xlsx, b.xlsx, c.xlsx

% 定义文件路径
base_dir = 'Y:\HD7\cyw\experiment\2025-4-1\4-1_4-7data';  % 使用之前定义的output_dir
matrix_files = {
    fullfile(base_dir, '统计结果矩阵汇总a.xlsx');
    fullfile(base_dir, '统计结果矩阵汇总b.xlsx');
    fullfile(base_dir, '统计结果矩阵汇总c.xlsx');
};

% 定义要绘制的metrics
metrics_to_plot = {'Volume', 'Total_Sum', 'nFA', 'DCI'};
region_labels = {'region_a', 'region_b', 'region_c'};

% 定义颜色：region_a=红色, region_b=黄色, region_c=蓝色
region_colors = {
    [0.85, 0.325, 0.098];  % 红色 (region_a)
    [0.929, 0.694, 0.125]; % 黄色 (region_b)
    [0, 0.447, 0.741]      % 蓝色 (region_c)
};

% 存储读取的数据
loaded_data = struct();

fprintf('\n=== 读取矩阵汇总文件 ===\n');
for i = 1:length(matrix_files)
    file_path = matrix_files{i};
    
    if ~isfile(file_path)
        warning('文件不存在，跳过: %s', file_path);
        continue;
    end
    
    fprintf('正在读取文件 %d/%d: %s\n', i, length(matrix_files), file_path);
    
    % 读取每个metric的数据
    for m = 1:length(metrics_to_plot)
        metric_name = metrics_to_plot{m};
        
        try
            data_table = readtable(file_path, 'Sheet', metric_name);
            
            % 提取数据矩阵（排除Index列）
            if ismember('Index', data_table.Properties.VariableNames)
                data_matrix = table2array(data_table(:, 2:end));  % 排除Index列
            else
                data_matrix = table2array(data_table);
            end
            
            % 存储数据
            field_name = sprintf('%s_%d', metric_name, i);
            loaded_data.(field_name) = data_matrix;
            
            fprintf('  成功读取 %s: 矩阵大小 [%d x %d]\n', metric_name, size(data_matrix, 1), size(data_matrix, 2));
            
        catch ME
            warning('读取 %s 的 %s 工作表失败: %s', file_path, metric_name, ME.message);
            continue;
        end
    end
end

%% 按照275-311行的逻辑进行绘图
% 创建 x 值数组（时间，单位：小时）
% 假设每个时间点间隔0.5小时，从0.5开始
max_time_points = 8;
% for m = 1:length(metrics_to_plot)
%     metric_name = metrics_to_plot{m};
%     for i = 1:length(matrix_files)
%         field_name = sprintf('%s_%d', metric_name, i);
%         if isfield(loaded_data, field_name)
%             max_time_points = max(max_time_points, size(loaded_data.(field_name), 1));
%         end
%     end
% end
x = 0.5:0.5:(0.5 * max_time_points);

% 为每个metric绘制图形
for m = 1:length(metrics_to_plot)
    metric_name = metrics_to_plot{m};
    
    % 检查是否有数据
    has_data = false;
    for i = 1:length(matrix_files)
        field_name = sprintf('%s_%d', metric_name, i);
        if isfield(loaded_data, field_name)
            has_data = true;
            break;
        end
    end
    
    if ~has_data
        warning('Metric %s 没有可用数据，跳过绘图', metric_name);
        continue;
    end
    
    % 用于保存 CSV：每个 region 的 mean、sem（与时间对齐）
    mean_mat = NaN(length(x), length(matrix_files));
    sem_mat  = NaN(length(x), length(matrix_files));
    
    % 创建图形
    figure('Name', sprintf('%s Analysis', metric_name), 'Position', [100 + m*50, 100 + m*50, 300, 250]);
    clf;
    hold on;
    
    % 为每个region绘制数据
    for i = 1:length(matrix_files)
        field_name = sprintf('%s_%d', metric_name, i);
        
        if ~isfield(loaded_data, field_name)
            continue;
        end
        
        data_matrix = loaded_data.(field_name);
        
        % 处理数据矩阵
        if size(data_matrix, 1) > 0 && size(data_matrix, 2) > 0
            % 检查第一行是否有有效数据
            first_row = data_matrix(3, :);
            valid_cols = ~isnan(first_row) & (first_row ~= 0);
            
            if any(valid_cols)
                % 对于nFA，不需要归一化（因为它已经是归一化的值）
                % 对于其他metric，进行归一化
                if strcmp(metric_name, 'nFA') || strcmp(metric_name, 'DCI')
                    % nFA和DCI不需要归一化
                    data_normalized = data_matrix;
                else
                    % Volume和Total_Sum需要归一化到第一行
                    data_normalized = data_matrix;
                    data_normalized(:, valid_cols) = data_matrix(:, valid_cols) ./ repmat(data_matrix(1, valid_cols), size(data_matrix, 1), 1);
                end
                
                % 计算均值和标准差
                y_mean = nanmean(data_normalized, 2);
                y_std = nanstd(data_normalized, [], 2);
                n_valid = sum(~isnan(data_normalized), 2);  % 每个时间点的有效样本数
                y_sem = y_std ./ sqrt(n_valid);  % 标准误
                
                % 确定要绘制的数据点数量
                num_points = min(length(x), length(y_mean));
                
                % 保存用于 CSV
                mean_mat(1:num_points, i) = y_mean(1:num_points);
                sem_mat(1:num_points, i)  = y_sem(1:num_points);
                
                % 绘制误差棒图（所有metric都使用相同的误差棒格式）
                if num_points > 0
                    errorbar(x(1:num_points), y_mean(1:num_points), y_sem(1:num_points), ...
                        '-o', 'LineWidth', 1.5, 'MarkerSize', 6, ...
                        'Color', region_colors{i}, ...
                        'DisplayName', region_labels{i}, ...
                        'CapSize', 4);  % 添加误差棒端帽大小
                end
            end
        end
    end
    
    hold off;
    
    % 保存该 metric 曲线图为 CSV
    csv_fn = fullfile(base_dir, [metric_name, '_curve.csv']);
    tbl = array2table([x(:), mean_mat, sem_mat], ...
        'VariableNames', ['Time_h', ...
        arrayfun(@(i) [region_labels{i}, '_mean'], 1:length(matrix_files), 'UniformOutput', false), ...
        arrayfun(@(i) [region_labels{i}, '_sem'],  1:length(matrix_files), 'UniformOutput', false)]);
    writetable(tbl, csv_fn);
    fprintf('  已保存: %s\n', csv_fn);
    
    % 设置图形属性
    xlabel('Time (h)', 'FontSize', 12);
    
    % 根据metric设置y轴标签
    switch metric_name
        case 'Volume'
            ylabel('Normalized volume', 'FontSize', 11);
        case 'Total_Sum'
            ylabel('Normalized total sum', 'FontSize', 11);
        case 'nFA'
            ylabel('Fractional Anisotropy', 'FontSize', 11);
            % 添加参考线
            yline(1, '--', 'nFA = 1', 'Color', [0.5, 0.5, 0.5], 'LineWidth', 1);
        case 'DCI'
            ylabel('Direction Consistency Index (DCI)', 'FontSize', 11);
            % 添加参考线
            yline(1, '--', 'DCI = 1 (Laminar)', 'Color', [0, 0.447, 0.741], 'LineWidth', 1);
            yline(0, '--', 'DCI = 0 (Diffusion)', 'Color', [0.85, 0.325, 0.098], 'LineWidth', 1);
            ylim([-1.1, 1.1]);
    end
    
    title(sprintf('%s Curve (Normalized)', metric_name), 'FontSize', 13, 'FontWeight', 'bold');
    legend('Location', 'best', 'FontSize', 11);
    xlim([0.5 4])
    grid on;
    box on;
end

fprintf('\n绘图完成！\n');

%% 绘制nFA分组柱状图（带误差棒）
% 将nFA数据分为a、b、c三组，绘制为带误差的柱状图

fprintf('\n=== 绘制nFA分组柱状图 ===\n');

% 检查是否有nFA数据
has_nfa_data = false;
nfa_data_groups = cell(1, length(matrix_files));

for i = 1:length(matrix_files)
    field_name = sprintf('nFA_%d', i);
    if isfield(loaded_data, field_name)
        nfa_data_groups{i} = loaded_data.(field_name);
        has_nfa_data = true;
    end
end

if ~has_nfa_data
    warning('没有找到nFA数据，跳过柱状图绘制');
else
    % 计算每个组的统计量
    nfa_means = zeros(1, length(matrix_files));
    nfa_sems = zeros(1, length(matrix_files));
    nfa_stds = zeros(1, length(matrix_files));
    nfa_counts = zeros(1, length(matrix_files));
    
    for i = 1:length(matrix_files)
        if ~isempty(nfa_data_groups{i})
            clear all_values valid_values
            % 将所有时间点的数据合并（展平矩阵）
            all_values = nfa_data_groups{i}(:);
            % 移除NaN值
            valid_values = all_values(~isnan(all_values));
            
            if ~isempty(valid_values)
                nfa_means(i) = mean(valid_values);
                nfa_stds(i) = std(valid_values);
                nfa_counts(i) = length(valid_values);
                nfa_sems(i) = nfa_stds(i) / sqrt(nfa_counts(i));
            else
                nfa_means(i) = NaN;
                nfa_sems(i) = NaN;
            end
        else
            nfa_means(i) = NaN;
            nfa_sems(i) = NaN;
        end
    end
    
    % 创建风琴图（Violin Plot）
    figure('Name', 'nFA Violin Plot', 'Position', [100, 100, 200, 250]);
    
    % 准备数据（只包含有效数据）
    valid_indices = ~isnan(nfa_means);
    if any(valid_indices)
        x_positions = 1:sum(valid_indices);
        means_to_plot = nfa_means(valid_indices);
        sems_to_plot = nfa_sems(valid_indices);
        colors_to_plot = region_colors(valid_indices);
        labels_to_plot = region_labels(valid_indices);
        
        % 准备用于统计检验的数据
        data_for_test = cell(1, sum(valid_indices));
        test_idx = 1;
        for i = 1:length(matrix_files)
            if valid_indices(i)
                all_values = nfa_data_groups{i}(:);
                valid_values = all_values(~isnan(all_values));
                data_for_test{test_idx} = valid_values;
                test_idx = test_idx + 1;
            end
        end
        
        hold on;
        
        % 绘制风琴图
        violin_width = 0.3;  % 风琴图的宽度
        num_points = 100;  % 核密度估计的点数
        
        for i = 1:length(x_positions)
            data = data_for_test{i};
            
            if length(data) > 1
                % 计算核密度估计，限制y轴范围不超过1
                data_min = min(data);
                data_max = min(max(data), 1);  % 限制最大值为1
                xi_range = linspace(data_min, data_max, num_points);
                [f, xi] = ksdensity(data);
%                 [f, xi] = ksdensity(data, xi_range);
                
                % 进一步限制xi和f，确保不超过1
                valid_idx = xi <= 1;
                xi = xi(valid_idx);
                f = f(valid_idx);
                
                % 归一化密度（使其适合风琴图的宽度）
                if ~isempty(f) && max(f) > 0
                    f_normalized = f / max(f) * violin_width;
                else
                    f_normalized = zeros(size(xi));
                end
                
                % 绘制风琴图的左侧
                % 左侧：从下边界开始，沿左边界曲线向上，然后沿中心线向下返回
                % x坐标：左边界曲线（从下到上），然后中心线（从上到下）
                x_left = [x_positions(i) - f_normalized, flip(x_positions(i) * ones(size(xi)))];
                % y坐标：从下到上，然后从上到下返回（限制不超过1）
                y_left = [xi, flip(xi)];
                fill(x_left, y_left, colors_to_plot{i}, ...
                     'EdgeColor', colors_to_plot{i}, 'LineWidth', 1, 'FaceAlpha', 0.8);
                
                % 绘制风琴图的右侧
                % 右侧：从下边界开始，沿中心线向上，然后沿右边界曲线向下返回
                % x坐标：中心线（从下到上），然后右边界曲线（从上到下）
                x_right = [x_positions(i) * ones(size(xi)), flip(x_positions(i) + f_normalized)];
                % y坐标：从下到上，然后从上到下返回（限制不超过1）
                y_right = [xi, flip(xi)];
                fill(x_right, y_right, colors_to_plot{i}, ...
                     'EdgeColor', colors_to_plot{i}, 'LineWidth', 1, 'FaceAlpha', 0.8);
                
                % 绘制中位数线
                median_val = median(data);
                plot([x_positions(i) - violin_width, x_positions(i) + violin_width], ...
                     [median_val, median_val], 'k-', 'LineWidth', 2);
                
                % 绘制四分位数箱线
                q25 = prctile(data, 25);
                q75 = prctile(data, 75);
                plot([x_positions(i) - violin_width*0.5, x_positions(i) + violin_width*0.5], ...
                     [q25, q25], 'k-', 'LineWidth', 1);
                plot([x_positions(i) - violin_width*0.5, x_positions(i) + violin_width*0.5], ...
                     [q75, q75], 'k-', 'LineWidth', 1);
                plot([x_positions(i), x_positions(i)], [q25, q75], 'k-', 'LineWidth', 1);
            end
        end
        
        % 进行成对t检验（比较每两组之间）
        num_groups = length(x_positions);
        p_values = zeros(num_groups, num_groups);
        
        for i = 1:num_groups
            for j = (i+1):num_groups
                if length(data_for_test{i}) > 1 && length(data_for_test{j}) > 1
                    [~, p] = ttest2(data_for_test{i}, data_for_test{j});
                    p_values(i, j) = p;
                    p_values(j, i) = p;
                else
                    p_values(i, j) = NaN;
                    p_values(j, i) = NaN;
                end
            end
        end
        
        % 在图上标注p值（避免连接线重叠）
        % 计算数据的实际范围（用于风琴图）
        all_data_values = [];
        for i = 1:length(data_for_test)
            all_data_values = [all_data_values; data_for_test{i}(:)];
        end
        y_max = max(all_data_values);
        y_min = min(all_data_values);
        y_range = y_max - y_min;
        base_offset = y_range * 0.18;  % 基础偏移量（数据上方8%的位置）
        line_spacing = y_range * 0.15;  % 连接线之间的间距
        
        % 计算每对比较的连接线y位置（错开避免重叠）
        comparison_pairs = [];
        line_y_positions = [];
        pair_idx = 0;
        
        for i = 1:num_groups
            for j = (i+1):num_groups
                if ~isnan(p_values(i, j)) && p_values(i, j) < 1
                    pair_idx = pair_idx + 1;
                    comparison_pairs(pair_idx, :) = [i, j];
                    % 为每对比较设置不同的y位置，错开避免重叠
                    % 使用每组数据的最大值来确定连接线位置
                    max_i = max(data_for_test{i});
                    max_j = max(data_for_test{j});
                    y_line = max(max_i, max_j) + base_offset + max((mod(pair_idx,3) - 1), 0) * line_spacing;
                    line_y_positions(pair_idx) = y_line;
                end
            end
        end
        
        % 绘制连接线和标注p值
        for idx = 1:length(line_y_positions)
            i = comparison_pairs(idx, 1);
            j = comparison_pairs(idx, 2);
            y_line = line_y_positions(idx);
            
            % 绘制连接线
            plot([x_positions(i), x_positions(j)], [y_line, y_line], ...
                'k-', 'LineWidth', 1);
            
            % 标注p值
            x_text = (x_positions(i) + x_positions(j)) / 2;
            if p_values(i, j) < 0.001
                p_text = '***';
            elseif p_values(i, j) < 0.01
                p_text = '**';
            elseif p_values(i, j) < 0.05
                p_text = '*';
            else
                p_text = sprintf('p=%.3f', p_values(i, j));
            end
            
            text(x_text, y_line + line_spacing * 0.4, p_text, ...
                'HorizontalAlignment', 'center', ...
                'FontSize', 10, 'FontWeight', 'bold');
        end
        
        hold off;
        
        % 设置x轴标签
        set(gca, 'XTick', x_positions, 'XTickLabel', labels_to_plot);
        
        % 设置y轴标签和标题
        ylabel('Fractional anisotropy', 'FontSize', 11);
%         title('nFA Comparison by Region', 'FontSize', 13, 'FontWeight', 'bold');
        
%         % 添加参考线
%         yline(1, '--', 'FA = 1', 'Color', [0.5, 0.5, 0.5], 'LineWidth', 1, ...
%             'LabelHorizontalAlignment', 'left');
        ylim([0 1.3])
        % 设置图形属性
        grid on;
        box on;
        set(gca, 'FontSize', 11);
        
        % 保存 nFA 小提琴图数据为 CSV
        nfa_counts_valid = nfa_counts(valid_indices);
        tbl_nfa = table(labels_to_plot(:), means_to_plot(:), sems_to_plot(:), nfa_counts_valid(:), ...
            'VariableNames', {'Region', 'Mean', 'SEM', 'n'});
        writetable(tbl_nfa, fullfile(base_dir, 'nFA_violin.csv'));
        fprintf('已保存: %s\n', fullfile(base_dir, 'nFA_violin.csv'));
        
        % 显示统计信息
        fprintf('nFA统计结果:\n');
        for i = 1:length(means_to_plot)
            fprintf('  %s: 均值 = %.4f ± %.4f (SEM), n = %d\n', ...
                labels_to_plot{i}, means_to_plot(i), sems_to_plot(i), nfa_counts(i));
        end
        
        % 显示p值
        fprintf('\np值统计:\n');
        for i = 1:num_groups
            for j = (i+1):num_groups
                if ~isnan(p_values(i, j))
                    fprintf('  %s vs %s: p = %.4f', ...
                        labels_to_plot{i}, labels_to_plot{j}, p_values(i, j));
                    if p_values(i, j) < 0.001
                        fprintf(' ***\n');
                    elseif p_values(i, j) < 0.01
                        fprintf(' **\n');
                    elseif p_values(i, j) < 0.05
                        fprintf(' *\n');
                    else
                        fprintf(' (ns)\n');
                    end
                end
            end
        end
    else
        warning('没有有效的nFA数据用于绘制柱状图');
    end
end

fprintf('\n所有绘图完成！\n');

%% 绘制DCI index8的散点分布图
% 将每只鼠DCI数据index8的值按abc三组绘制为散点分布图

fprintf('\n=== 绘制DCI index8散点分布图 ===\n');

% 检查是否有DCI数据
has_dci_data = false;
dci_index8_data = cell(1, length(matrix_files));

for i = 1:length(matrix_files)
    field_name = sprintf('DCI_%d', i);
    if isfield(loaded_data, field_name)
        data_matrix = loaded_data.(field_name);
        % 提取第8行（index8）的数据
        if size(data_matrix, 1) >= 8
            dci_index8_data{i} = data_matrix(8, :);
            has_dci_data = true;
        else
            warning('DCI数据矩阵行数不足8行，跳过第%d组', i);
            dci_index8_data{i} = [];
        end
    else
        dci_index8_data{i} = [];
    end
end

if ~has_dci_data
    warning('没有找到DCI数据，跳过散点分布图绘制');
else
    % 创建图形
    figure('Name', 'DCI Index8 Scatter Plot', 'Position', [100, 100, 250, 300]);
    clf;
    hold on;
    
    % 准备数据（移除NaN值）
    data_for_plot = cell(1, length(matrix_files));
    x_positions = 1:length(matrix_files);
    
    for i = 1:length(matrix_files)
        if ~isempty(dci_index8_data{i})
            % 移除NaN值
            valid_data = dci_index8_data{i}(~isnan(dci_index8_data{i}));
            data_for_plot{i} = valid_data;
        else
            data_for_plot{i} = [];
        end
    end
    
    % 绘制散点图
    for i = 1:length(matrix_files)
        if ~isempty(data_for_plot{i})
            data = data_for_plot{i};
            n = length(data);
            
            % 添加少量水平抖动，避免点重叠
            jitter = (rand(1, n) - 0.5) * 0.15;  % 抖动范围：±0.075
            x_scatter = x_positions(i) + jitter;
            
            % 绘制散点
            scatter(x_scatter, data, 50, region_colors{i}, 'filled', ...
                'MarkerFaceAlpha', 0.7, 'MarkerEdgeColor', region_colors{i}, 'LineWidth', 0.5);
            
            % 计算统计量
            mean_val = mean(data);
            std_val = std(data);
            sem_val = std_val / sqrt(n);
            
            % 绘制均值（黑色方块）
            plot(x_positions(i), mean_val, 'ks', 'MarkerSize', 10, ...
                'MarkerFaceColor', 'k', 'MarkerEdgeColor', 'k', 'LineWidth', 1.5);
            
            % 绘制误差线（标准误SEM）
            plot([x_positions(i), x_positions(i)], ...
                [mean_val - sem_val, mean_val + sem_val], ...
                'k--', 'LineWidth', 1.5);
            
%             % 标注样本数
%             text(x_positions(i) + 0.3, max(data) + (max(data) - min(data)) * 0.1, ...
%                 sprintf('n = %d', n), 'FontSize', 11, 'FontWeight', 'bold');
        end
    end
    
    hold off;
    
    % 设置图形属性                            AQS
    set(gca, 'XTick', x_positions, 'XTickLabel', region_labels);
    ylabel('Direction Consistency Index', 'FontSize', 11);
%     title('DCI at Index 8 by Region', 'FontSize', 13, 'FontWeight', 'bold');
    
    % 添加参考线
%     yline(1, '--', 'DCI = 1', 'Color', [0.5, 0.447, 0.741], 'LineWidth', 1);
    yline(0, '--', 'DCI = 0', 'Color', [0.5, 0.325, 0.098], 'LineWidth', 1);
    
    grid on;
    box on;
    set(gca, 'FontSize', 11);
    ylim([-0.4 1.2])
    
    % 进行单样本t检验（检验是否显著偏离0）
    fprintf('\n=== DCI Index8偏离0的显著性检验 ===\n');
    p_values = zeros(1, length(matrix_files));
    t_stats = zeros(1, length(matrix_files));
    
    for i = 1:length(matrix_files)
        if ~isempty(data_for_plot{i})
            data = data_for_plot{i};
            n = length(data);
            
            % 单样本t检验：检验均值是否显著偏离0
            [h, p, ci, stats] = ttest(data, 0);
            p_values(i) = p;
            t_stats(i) = stats.tstat;
            
            % 在图上标注显著性
            mean_val = mean(data);
            max_val = max(data);
            y_range = max(data) - min(data);
            y_text = max_val + y_range * 0.15;  % 在数据点上方标注
            
            % 根据p值确定显著性标记
            if p < 0.001
                sig_text = '***';
                sig_color = 'k';
            elseif p < 0.01
                sig_text = '**';
                sig_color = 'k';
            elseif p < 0.05
                sig_text = '*';
                sig_color = 'k';
            else
                sig_text = sprintf('p=%.3f', p);
                sig_color = [0.5, 0.5, 0.5];
            end
            
            % 绘制显著性标记
            text(x_positions(i), y_text, sig_text, ...
                'HorizontalAlignment', 'center', ...
                'FontSize', 12, 'FontWeight', 'bold', 'Color', sig_color);
            
            % 输出统计结果
            fprintf('  %s: 均值 = %.4f, t(%d) = %.4f, p = %.4f', ...
                region_labels{i}, mean_val, n-1, t_stats(i), p);
            if p < 0.001
                fprintf(' ***\n');
            elseif p < 0.01
                fprintf(' **\n');
            elseif p < 0.05
                fprintf(' *\n');
            else
                fprintf(' (ns)\n');
            end
            fprintf('    95%% CI: [%.4f, %.4f]\n', ci(1), ci(2));
        else
            p_values(i) = NaN;
            t_stats(i) = NaN;
        end
    end
    xlim([0.3 3.8])
    % 保存 DCI Index8 散点图数据为 CSV
    dci_region = {};
    dci_mean = [];
    dci_sem = [];
    dci_n = [];
    for i = 1:length(matrix_files)
        if ~isempty(data_for_plot{i})
            data = data_for_plot{i};
            dci_region{end+1} = region_labels{i}; %#ok<AGROW>
            dci_mean(end+1) = mean(data); %#ok<AGROW>
            dci_sem(end+1)  = std(data) / sqrt(length(data)); %#ok<AGROW>
            dci_n(end+1)    = length(data); %#ok<AGROW>
        end
    end
    if ~isempty(dci_region)
        tbl_dci = table(dci_region(:), dci_mean(:), dci_sem(:), dci_n(:), ...
            'VariableNames', {'Region', 'Mean', 'SEM', 'n'});
        writetable(tbl_dci, fullfile(base_dir, 'DCI_Index8_scatter.csv'));
        fprintf('已保存: %s\n', fullfile(base_dir, 'DCI_Index8_scatter.csv'));
    end
    % 显示统计信息
    fprintf('\nDCI Index8统计结果:\n');
    for i = 1:length(matrix_files)
        if ~isempty(data_for_plot{i})
            data = data_for_plot{i};
            mean_val = mean(data);
            std_val = std(data);
            sem_val = std_val / sqrt(length(data));
            fprintf('  %s: 均值 = %.4f ± %.4f (SD), SEM = %.4f, n = %d\n', ...
                region_labels{i}, mean_val, std_val, sem_val, length(data));
        end
    end
end

fprintf('\nDCI散点分布图绘制完成！\n');




