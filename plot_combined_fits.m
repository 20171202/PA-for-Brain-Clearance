%% 在同一坐标系下绘制三个拟合结果 fig1.h
% 整合 createFit1, createFit2, createFit3 的拟合结果
% load('diffusion_data1.mat')
% t1 = t_data(1:66);
% c1 = C_data(1:66);
% c2 = C_data(67:132);
% c3 = C_data(133:end);
% plot_combined_fits(t1, c1, c2, c3)
function plot_combined_fits(t1, c1, c2, c3)
% 输入参数：
%   t1: 时间数据
%   c1, c2, c3: 三个不同的浓度数据

if nargin < 4
    error('需要4个输入参数: t1, c1, c2, c3');
end

%% 执行三个拟合（使用原始数据，时间单位：秒）
fprintf('正在进行拟合1...\n');
[fitresult1, gof1] = createFit1(t1, c1);

fprintf('正在进行拟合2...\n');
[fitresult2, gof2] = createFit2(t1, c2);

fprintf('正在进行拟合3...\n');
[fitresult3, gof3] = createFit3(t1, c3);

%% 拟合后归一化
% 计算原始数据的最大值（用于归一化）
c1_max = max(c1);
c2_max = max(c2);
c3_max = max(c3);

% 归一化原始数据
c1_norm = c1 / c1_max;
c2_norm = c2 / c2_max;
c3_norm = c3 / c3_max;

% 归一化拟合结果（通过调整C0参数）
% 对于拟合结果，我们需要获取拟合的最大值，然后归一化
% 生成密集时间点用于计算拟合曲线的最大值
t_fine_sec = linspace(min(t1), max(t1), 200)';
y_fit1_raw = feval(fitresult1, t_fine_sec);
y_fit2_raw = feval(fitresult2, t_fine_sec);
y_fit3_raw = feval(fitresult3, t_fine_sec);

fit1_max = max(y_fit1_raw);
fit2_max = max(y_fit2_raw);
fit3_max = max(y_fit3_raw);

fprintf('\n归一化参数:\n');
fprintf('  c1: 数据最大值 = %.6f, 拟合最大值 = %.6f\n', c1_max, fit1_max);
fprintf('  c2: 数据最大值 = %.6f, 拟合最大值 = %.6f\n', c2_max, fit2_max);
fprintf('  c3: 数据最大值 = %.6f, 拟合最大值 = %.6f\n', c3_max, fit3_max);

% 将时间从秒转换为小时（用于绘图）
t1_hours = t1 / 3600;
t_fine_hours = t_fine_sec / 3600;

%% 在同一坐标系下绘制
% figure('Name', 'Combined Fits', 'Position', [100, 100, 1000, 600]);
figure(5)
hold on;

% 准备数据（使用归一化后的数据和小时单位）
[xData1, yData1] = prepareCurveData(t1_hours, c1_norm);
[xData2, yData2] = prepareCurveData(t1_hours(2:end), c2_norm(2:end));
[xData3, yData3] = prepareCurveData(t1_hours, c3_norm);



% 颜色：橙色边框（统一），蓝色填充由深到浅，拟合曲线用对应蓝
orange_edge = [0.85, 0.4, 0];   % 橙色边框
blue1 = [0, 0.35, 0.65];        % 深蓝（圆）
blue2 = [0.3, 0.55, 0.85];      % 中蓝（方）
blue3 = [0.6, 0.75, 0.95];     % 浅蓝（三角）

% 绘制数据点：圆、方、三角，橙色边框 + 对应蓝色填充
h1_data = plot(xData1, yData1, 'o', ...
    'MarkerSize', 4, ...
    'MarkerEdgeColor', orange_edge, ...
    'MarkerFaceColor', blue1, ...
    'DisplayName', 'Center');
h2_data = plot(xData2, yData2, 's', ...
    'MarkerSize', 5, ...
    'MarkerEdgeColor', orange_edge, ...
    'MarkerFaceColor', blue2, ...
    'DisplayName', 'r = 0.75 mm');
h3_data = plot(xData3, yData3, '^', ...
    'MarkerSize', 4, ...
    'MarkerEdgeColor', orange_edge, ...
    'MarkerFaceColor', blue3, ...
    'DisplayName', 'r = 2.16 mm');

% 绘制拟合曲线（使用归一化后的拟合结果，线与对应数据点同色蓝）
y_fit1_norm = y_fit1_raw / c1_max;
y_fit2_norm = y_fit2_raw / c2_max;
y_fit3_norm = y_fit3_raw / c3_max;

h1_fit = plot(t_fine_hours, y_fit1_norm, '--', 'Color', blue1, 'LineWidth', 2, 'DisplayName', sprintf('Theory'));
h2_fit = plot(t_fine_hours, y_fit2_norm, '--', 'Color', blue2, 'LineWidth', 2, 'DisplayName', sprintf('Theory'));
h3_fit = plot(t_fine_hours, y_fit3_norm, '-.', 'Color', blue3, 'LineWidth', 2, 'DisplayName', sprintf('Theory'));

% 设置图形属性
xlabel('Time (h)', 'FontSize', 12);
ylabel('Normalized intensity', 'FontSize', 12);
% legend('Location', 'northoutside', 'FontSize', 10);
grid on;
box on;

% 设置坐标轴
xlim([min(t1_hours), max(t1_hours)]);
ylim([0, 1.1]);  % 归一化后的数据范围通常是[0, 1]，留一点边距

hold off;

%% 将图中数据与拟合曲线保存为单个 CSV（不统一时间，全部保留）
% 长格式：Type（Data/Fit）、Time_h、Center、r_075mm、r_216mm
n = length(t1_hours);
r075_data = [NaN; c2_norm(2:end)];  % c2 从第 2 点起
tbl_data = table(repmat({'Data'}, n, 1), t1_hours(:), c1_norm(:), r075_data(:), c3_norm(:), ...
    'VariableNames', {'Type', 'Time_h', 'Center', 'r_075mm', 'r_216mm'});
tbl_fit = table(repmat({'Fit'}, length(t_fine_hours), 1), t_fine_hours(:), ...
    y_fit1_norm(:), y_fit2_norm(:), y_fit3_norm(:), ...
    'VariableNames', {'Type', 'Time_h', 'Center', 'r_075mm', 'r_216mm'});
tbl = [tbl_data; tbl_fit];
csv_file = 'combined_fits.csv';
writetable(tbl, csv_file);
fprintf('数据与拟合已保存: %s（Data %d 行 + Fit %d 行）\n', csv_file, n, length(t_fine_hours));

%% 打印拟合参数
fprintf('\n=== 拟合参数汇总 ===\n');
fprintf('\n拟合1参数:\n');
coeffs1 = coeffvalues(fitresult2);
fprintf('  C0 = %.6f\n', coeffs1(1));
fprintf('  D = %.6e\n', coeffs1(2));
fprintf('  sigma = %.6f\n', coeffs1(3));
fprintf('  r = %.6f\n', coeffs1(4));
fprintf('  R² = %.6f\n', gof1.rsquare);
fprintf('  RMSE = %.6f\n', gof1.rmse);

fprintf('\n拟合2参数:\n');
coeffs2 = coeffvalues(fitresult1);
fprintf('  C0 = %.6f\n', coeffs2(1));
fprintf('  D = %.6e\n', coeffs2(2));
fprintf('  sigma = 0.5 (固定)\n');
fprintf('  R² = %.6f\n', gof2.rsquare);
fprintf('  RMSE = %.6f\n', gof2.rmse);

fprintf('\n拟合3参数:\n');
coeffs3 = coeffvalues(fitresult3);
fprintf('  C0 = %.6f\n', coeffs3(1));
fprintf('  D = %.6e\n', coeffs3(2));
fprintf('  sigma = %.6f\n', coeffs3(3));
fprintf('  r = %.6f\n', coeffs3(4));
fprintf('  R² = %.6f\n', gof3.rsquare);
fprintf('  RMSE = %.6f\n', gof3.rmse);

end

%% 辅助函数：createFit1
function [fitresult, gof] = createFit2(t1, c1)
    [xData, yData] = prepareCurveData(t1, c1);
    
    ft = fittype('C0.*(1+2.*D.*t./(sigma.^2)).^(-3/2).*exp(-r.^2./(4.*D.*t+2.*sigma.^2))', ...
        'independent', 't', 'dependent', 'y');
    opts = fitoptions('Method', 'NonlinearLeastSquares');
    opts.Display = 'Off';
    opts.Lower = [0 0 0 0];
    opts.StartPoint = [0.542807300448032 0.404214443284244 0.335644498092581 0.567542472923281];
    opts.Upper = [50 0.0001 1 0.5];
    
    [fitresult, gof] = fit(xData, yData, ft, opts);
end

%% 辅助函数：createFit2
function [fitresult, gof] = createFit1(t1, c2)
    [xData, yData] = prepareCurveData(t1, c2);
    
    ft = fittype('C0.*(1+2.*D.*t./(1.^2)).^(-3/2)', ...
        'independent', 't', 'dependent', 'y');
    opts = fitoptions('Method', 'NonlinearLeastSquares');
    opts.Display = 'Off';
    opts.Lower = [0 0];
    opts.StartPoint = [0.700502434059291 0.00641314382777214];
    
    [fitresult, gof] = fit(xData, yData, ft, opts);
end

%% 辅助函数：createFit3
function [fitresult, gof] = createFit3(t1, c3)
    [xData, yData] = prepareCurveData(t1, c3);
    
    ft = fittype('C0.*(1+2.*D.*t./(sigma.^2)).^(-3/2).*exp(-r.^2./(4.*D.*t+2.*sigma.^2))', ...
        'independent', 't', 'dependent', 'y');
    opts = fitoptions('Method', 'NonlinearLeastSquares');
    opts.Display = 'Off';
    opts.Lower = [0 0 0 0];
    opts.StartPoint = [0.321531944525039 0.961516166957167 0.398505333818003 0.557106013856014];
    opts.Upper = [40 0.0001 2.2 0.5];
    
    [fitresult, gof] = fit(xData, yData, ft, opts);
end

