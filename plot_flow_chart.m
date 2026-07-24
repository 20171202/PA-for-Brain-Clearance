mat_files = {
    'Y:\HD7\cyw\experiment\2025-4-1\REG_M2\T\flu_rt_cos_values_a.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-1\REG_M2\T\flu_rt_cos_values_c.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-1\REG_M3\T\flu_rt_cos_values_a.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-1\REG_M3\T\flu_rt_cos_values_b.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-1\REG_M4\T\flu_rt_cos_values_a.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-1\REG_M4\T\flu_rt_cos_values_b.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-2\REG_M5\T\flu_rt_cos_values_a.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-2\REG_M5\T\flu_rt_cos_values_c.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-2\REG_M6\T\flu_rt_cos_values_a.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-2\REG_M6\T\flu_rt_cos_values_c.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-6\REG_M7\T\flu_rt_cos_values_a.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-6\REG_M7\T\flu_rt_cos_values_c.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-6\REG_M8\T\flu_rt_cos_values_b.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-7\REG_M9\T\flu_rt_cos_values_a.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-7\REG_M9\T\flu_rt_cos_values_b.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-7\REG_M10\T\flu_rt_cos_values_a.xlsx';
    'Y:\HD7\cyw\experiment\2025-4-7\REG_M10\T\flu_rt_cos_values_b.xlsx';
};

%% 质心流向与球面方向分布（3D 玫瑰图）
% 质心数据来自与上表同路径的 .mat 文件（将 .xlsx 改为 _cos_values_*.mat 中保存的 centroids）
% 为保证注射位点位于同一半脑：x > 144 时，位移向量的 x 分量取负
X_FLIP_THRESHOLD = 144;  % 质心 x 大于此值时对位移 x 取负

% 由 xlsx 路径得到 .mat 路径（同一目录、同名 .mat）
mat_paths = strrep(mat_files, '.xlsx', '.mat');
group_suffixes = {'a', 'b', 'c'};
group_names = {'Group A', 'Group B', 'Group C'};

% 按组收集位移向量的单位方向与权重（模长）
all_units = cell(1, 3);   % 每行为 [vx, vy, vz] 单位向量
all_weights = cell(1, 3); % 每行为对应位移模长（可选加权）

for g = 1:3
    suf = group_suffixes{g};
    idx = cellfun(@(p) endsWith(p, ['_', suf, '.mat']), mat_paths);
    paths_g = mat_paths(idx);
    units_g = [];
    weights_g = [];
    for k = 1:length(paths_g)
        p = paths_g{k};
        if ~isfile(p)
            warning('未找到文件: %s', p);
            continue;
        end
        S = load(p, 'centroids');
        if ~isfield(S, 'centroids')
            warning('文件中无 centroids: %s', p);
            continue;
        end
        C = S.centroids;
        T = size(C, 1);
        for t = 2:T
            if any(isnan(C(t-1,:))) || any(isnan(C(t,:))), continue; end
            d = C(t, :) - C(t-1, :);
            % 注射位点同半脑：起点 x > 144 时对位移 x 取负
            if C(t-1, 1) > X_FLIP_THRESHOLD
                d(1) = -d(1);
            end
            nrm = norm(d);
            if nrm < 1e-10, continue; end
            u = d / nrm;
            units_g = [units_g; u];   %#ok<AGROW>
            weights_g = [weights_g; nrm]; %#ok<AGROW>
        end
    end
    all_units{g} = units_g;
    all_weights{g} = weights_g;
end

%% 球面分箱（等面积）
% 纬度按 cos(θ) 等间隔：每带面积 = 4π/N_theta；经度等分。每 bin 面积 = 4π/(N_theta*N_phi)
N_phi = 36;
N_theta = 18;
% 为每组计算分箱统计（加权频数）
[bins_a, ~, ~] = spherical_hist_equal_area(all_units{1}, all_weights{1}, N_phi, N_theta);
[bins_b, ~, ~] = spherical_hist_equal_area(all_units{2}, all_weights{2}, N_phi, N_theta);
[bins_c, ~, ~] = spherical_hist_equal_area(all_units{3}, all_weights{3}, N_phi, N_theta);

% 按立体角归一化 → 方向密度（每立体角）：等面积时每 bin 立体角 dΩ = 4π/(N_θ*N_φ)
% 先按总频次得比例 p，再除以 dΩ 得概率密度 ρ = p/dΩ（单位 sr⁻¹），∫ρ dΩ = 1
dOmega = 4*pi / (N_theta * N_phi);
s_a = sum(bins_a(:)); if s_a > 1e-10, bins_a = (bins_a / s_a) / dOmega; end
s_b = sum(bins_b(:)); if s_b > 1e-10, bins_b = (bins_b / s_b) / dOmega; end
s_c = sum(bins_c(:)); if s_c > 1e-10, bins_c = (bins_c / s_c) / dOmega; end

%% 绘制 3D 玫瑰图（球面柱状图）
% 视角预设：1 = 沿 -z 方向（俯视，从+z往下看）；2 = 沿 -y 方向（从+y往-y看）
view_preset = 1;   % 1 或 2
switch view_preset
    case 1  % 沿 -z：俯视
        view_azimuth = 180;
        view_elevation = -90;
    case 2  % 沿 -y：侧视
        view_azimuth = 180;
        view_elevation = 0;
    otherwise
        view_azimuth = 0;
        view_elevation = 90;
end

% 线段与箭头颜色：RGB [R,G,B]（0~1）或字符 'b','r','k' 等
rose_alpha = 0.7;        % 线段与箭头的透明度（0=全透明，1=不透明）

% rose_color =    [192/255, 0., 0.];  % 红色 (region_a)
% rose_color =    [0.929, 0.694, 0.125]; % 黄色 (region_b)
rose_color =   [0, 0.447, 0.741];   % 蓝色 (region_c)
rose_headsize = 0.8;     % 3D 锥体箭头相对大小
% 统一坐标尺度：三组共用同一 scale（按立体角归一化后为密度 sr⁻¹，取三组最大密度）
global_max_count = max([max(bins_a(:)), max(bins_b(:)), max(bins_c(:))]);
if global_max_count < 1e-10, global_max_count = 1; end
axis_scale = 1;
% 保存为矢量图：设为非空则保存。例如 'Y:\figures\' 或 '.\output\'
save_vector_dir = 'C:\Users\cyw\Documents\references\clearing\fig';           % 保存目录，空则不保存
save_vector_format = {'pdf'};  % 保存为 SVG 矢量图；可选 'pdf', 'eps', 'svg'
for g = 1:3
    figure(g);
    clf
%     set(gcf, 'GraphicsSmoothing', 'off');  % 抗锯齿，减轻线段锯齿
%     set(gcf, 'Renderer', 'opengl');        % OpenGL 渲染更平滑
    switch g
        case 1, bins = bins_a; tit = group_names{1};
        case 2, bins = bins_b; tit = group_names{2};
        case 3, bins = bins_c; tit = group_names{3};
    end
    grid off
    draw_spherical_rose(bins, N_phi, N_theta, true, view_azimuth, view_elevation, rose_color, rose_headsize, global_max_count, rose_alpha, false);
    title(tit, 'FontSize', 12);
    xlim([-axis_scale, axis_scale]);
    ylim([-axis_scale, axis_scale]);
% sgtitle('Displacement direction (hemisphere-aligned: x>144 → flip x)', 'FontSize', 11);
    zlim([-axis_scale, axis_scale]);
    axis equal
end

% 保存为矢量图（PDF/EPS/SVG，可编辑、可无损缩放）
if ~isempty(save_vector_dir)
    group_suf = {'_group_a', '_group_b', '_group_c'};
    for g = 1:3
        figure(g);
        if ~iscell(save_vector_format), save_vector_format = {save_vector_format}; end
        for f = 1:length(save_vector_format)
            fmt = save_vector_format{f};
            fname = fullfile(save_vector_dir, ['centroid_flow_direction', group_suf{g}, '.', fmt]);
            if strcmpi(fmt, 'pdf')
                print(g, fname, '-dpdf', '-vector');  % 矢量 PDF
            elseif strcmpi(fmt, 'eps')
                print(g, fname, '-depsc2', '-vector'); % 矢量 EPS（-depsc2 彩色）
            elseif strcmpi(fmt, 'svg')
                print(g, fname, '-dsvg');              % SVG（部分版本支持）
            end
        end
    end
    fprintf('矢量图已保存到: %s\n', save_vector_dir);
end

%% 本地函数：等面积球面直方图
% 纬度边界 θ 满足 cos(θ_i)=1-2i/N_theta，使每带面积 = 4π/N_theta；经度 [0,2π) 等分 N_phi
function [bins, phi_edges, theta_edges] = spherical_hist_equal_area(units, weights, N_phi, N_theta)
    phi_edges = linspace(0, 2*pi, N_phi+1);
    % 等面积纬度边界：第 i 带 θ∈[θ_i, θ_{i+1}]，面积 2π(cos(θ_i)-cos(θ_{i+1})) = 4π/N_theta
    cos_edges = 1 - 2*(0:N_theta)/N_theta;  % 1, 1-2/N_theta, ..., -1
    theta_edges = acos(max(-1, min(1, cos_edges)));
    if isempty(units)
        bins = zeros(N_theta, N_phi);
        return;
    end
    vx = units(:,1); vy = units(:,2); vz = units(:,3);
    phi = atan2(vy, vx);
    phi(phi < 0) = phi(phi < 0) + 2*pi;
    r = sqrt(vx.^2 + vy.^2 + vz.^2);
    r(r < 1e-10) = 1e-10;
    theta = acos(max(-1, min(1, vz ./ r)));
    bins = zeros(N_theta, N_phi);
    for i = 1:size(units, 1)
        ip = sum(phi(i) >= phi_edges(1:end-1));
        ip = min(max(1, ip), N_phi);
        it = sum(theta(i) >= theta_edges(1:end-1));
        it = min(it, N_theta);
        if it < 1, it = 1; end
        w = 1;
        if nargin >= 2 && ~isempty(weights) && numel(weights) >= i
            w = weights(i);
        end
        bins(it, ip) = bins(it, ip) + w;
    end
end

%% 本地函数：在当前轴绘制球面玫瑰图（线段终点带箭头）
function draw_spherical_rose(bins, N_phi, N_theta, use_equal_area, view_az, view_el, rose_color, rose_headsize, scale_max_count, rose_alpha, line_smooth)
    if nargin < 4, use_equal_area = false; end
    if nargin < 5, view_az = 30; end
    if nargin < 6, view_el = 25; end
    if nargin < 7, rose_color = [0, 0, 1]; end
    if nargin < 8, rose_headsize = 0.4; end
    if nargin < 9 || isempty(scale_max_count)
        scale_max_count = max(bins(:));
        if scale_max_count < 1e-10, scale_max_count = 1; end
    end
    if nargin < 10 || isempty(rose_alpha), rose_alpha = 1; end
    if nargin < 11, line_smooth = true; end
    % 颜色转为 RGB，并组成带透明度的四元组 [R,G,B,A]
    if ischar(rose_color) || (isstring(rose_color) && isscalar(rose_color))
        switch char(rose_color)
            case 'r', rgb = [1 0 0]; case 'g', rgb = [0 1 0]; case 'b', rgb = [0 0 1];
            case 'k', rgb = [0 0 0]; case 'y', rgb = [1 1 0]; case 'm', rgb = [1 0 1]; case 'c', rgb = [0 1 1];
            otherwise, rgb = [0 0 1];
        end
    else
        rgb = rose_color(1:min(3,end));
    end
    color_alpha = [rgb(:)', rose_alpha];
    phi_edges = linspace(0, 2*pi, N_phi+1);
    if use_equal_area
        cos_edges = 1 - 2*(0:N_theta)/N_theta;
        theta_edges = acos(max(-1, min(1, cos_edges)));
    else
        theta_edges = linspace(0, pi, N_theta+1);
    end
    phi_c = (phi_edges(1:end-1) + phi_edges(2:end)) / 2;
    theta_c = (theta_edges(1:end-1) + theta_edges(2:end)) / 2;
    scale = 0.8 / scale_max_count;  % 柱长尺度（统一时由外部传入 scale_max_count）
    % 3D 锥体箭头（任意视角可见）：锥高 = cone_height_ratio * rose_headsize
    cone_height_ratio = 0.08;   % 锥高相对比例，可调
    cone_radius_ratio  = 0.5;   % 锥底面半径/锥高，可调
    n_cone_faces = 12;          % 锥体侧面数（越大越圆滑，越慢）
    hold on;
    for it = 1:N_theta
        for ip = 1:N_phi
            f = bins(it, ip);
            if f < 1e-10, continue; end
            ph = phi_c(ip); th = theta_c(it);
            ux = sin(th) * cos(ph);
            uy = sin(th) * sin(ph);
            uz = cos(th);
            r = f * scale;
            % 线段（带透明度）；多段插值 + 略粗线宽 减轻锯齿
            if line_smooth
                n_pts = 64;
                t = linspace(0, 1, n_pts);
                xx = t * (r*ux); yy = t * (r*uy); zz = t * (r*uz);
                plot3(xx, yy, zz, 'Color', color_alpha, 'LineWidth', 3);
            else
                plot3([0, r*ux], [0, r*uy], [0, r*uz], 'Color', color_alpha, 'LineWidth', 3);
            end
            % 终点处 3D 锥体箭头（锥尖在终点，锥轴沿方向，带透明度）
            cone_h = cone_height_ratio * rose_headsize;
            cone_r = cone_h * cone_radius_ratio;
            draw_cone_3d(r*ux, r*uy, r*uz, ux, uy, uz, cone_h, cone_r, n_cone_faces, rgb, rose_alpha);
        end
    end
    axis equal;
    grid off;
    xlabel('x'); ylabel('y'); zlabel('z');
    view(view_az, view_el);
end

%% 在 (tx,ty,tz) 处绘制 3D 锥体：底面在线段末端 (tx,ty,tz)，锥尖沿 (dx,dy,dz) 朝外
function draw_cone_3d(tx, ty, tz, dx, dy, dz, h, r, n_faces, clr, face_alpha)
    [X, Y, Z] = cylinder([0 1], n_faces);  % 锥：锥尖 Z=0，底面 Z=h，轴 +Z
    X = X * r; Y = Y * r; Z = Z * h;
    % 局部 Z 轴 [0,0,1] -> 世界 -k，使底面(Z=h)贴线段末端、锥尖(Z=0)朝外
    k = [dx; dy; dz];
    k = k / (norm(k) + 1e-10);
    if abs(k(2)) < 0.99
        u = cross([0;1;0], k); u = u / (norm(u) + 1e-10);
    else
        u = cross([1;0;0], k); u = u / (norm(u) + 1e-10);
    end
    v = cross(k, u); v = v / (norm(v) + 1e-10);
    R = [u, v, -k];  % 局部 [0,0,1] -> 世界 -k
    % 平移：底面(Z=h) -> (tx,ty,tz)，故锥尖(Z=0) -> (tx,ty,tz)+h*k
    T = [tx; ty; tz] + h * k;
    for i = 1:size(X, 1)
        for j = 1:size(X, 2)
            p = R * [X(i,j); Y(i,j); Z(i,j)] + T;
            X(i,j) = p(1); Y(i,j) = p(2); Z(i,j) = p(3);
        end
    end
    if nargin < 10, face_alpha = 1; end
    surf(X, Y, Z, 'FaceColor', clr, 'EdgeColor', 'none', 'FaceAlpha', face_alpha);
end