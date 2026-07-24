for i = 1:1:10
    load(['./interp_wl',num2str(i-1),'_at_wl0_idx0.mat']);
    disp(['./interp_wl',num2str(i-1),'_at_wl0_idx0.mat'])
    if i == 1
        recondata_stack(i,:,:,:) = recondata;
        disp(1)
    else
        recondata_stack(i,:,:,:) = interpolated_data;
        disp(2)
    end
end
% load("reg_nii_rs4.mat");

%%
for i = 1:1:11
    info = load_nii(['./result_20251105_ph2-',num2str(i),'.nii']);
    recondata = info.img;
    recondata_stack(i,:,:,:) = recondata;
end

%%
% ob_curve = [0.6, 0.75, 0.85, 1., 0.8, 0.5, 0.36, 0.2, 0.1, 0.0];
ob_curve =  [0.423116683002697, 0.625826889590711, 0.908266700250239, 0.980300152001318, 0.732792411428187, 0.360122640898141, 0.138993938731835, 0.06, 0.00001, 0.00001];
bl_curve = [1.39263671780924	1.68460511205472	2.11340967865909	2.04497114697658	1.52236605228582	0.693305723987761	-0.335154346164063	-0.779969568438598	-0.86373007730682	-0.95553187846867];
% bl_curve = log(ob_curve);
figure(2)
clf
hold on
for bl_spd = 0.000:0.3:1.5
%     st_curve = bleach_curve'.*exp(bl_spd*bl_curve);
    st_curve = ob_curve.*exp(-bl_spd*bl_curve);
    plot(st_curve)
end
%%
figure(3)
clf
hold on
bleach_cp = zeros(10,1);
test_spec = [];
for x_it = 128:1:128
    for y_it = 142
        bleach_curve = recondata_stack(:,x_it,y_it,128);
    %     bleach_curve = bleach_curve - min(bleach_curve)+0.1*(max(bleach_curve) - min(bleach_curve));
    %     bleach_curve = bleach_curve/max(bleach_curve);
    %     disp(min(bleach_curve))
    %     bleach_curve = abs(bleach_curve);
%         bleach_cp = bleach_cp+bleach_curve;
    %     unknown_spec = bleach_curve'./ob_curve;
%         unknown_spec = ob_curve./bleach_curve';
%         unknown_spec = log(unknown_spec);
        plot(bleach_curve)
%         unknown_spec = unknown_spec/sum(unknown_spec);
%         test_spec = [test_spec;unknown_spec];
    %     plot(740:15:875,bleach_curve)
    end
end

%%

clear mask
fname='Y:\HD1\chen_yw\experiment\2024-12-11\B1-REG\B1-H0_5_0.labels.tif';
info = imfinfo(fname);
num_images = numel(info); 
for i=1:num_images
a= imread(fname,i);
mask(:,:,i)=a;
end
mask = double(permute(mask,[2 1 3]));

%%

% 自定义文件序号范围
startIdx = 11; % 起始序号
IdxLength = 6;   % 文件数量
startWavelength = 740;
stepWavelength = 15;
baseDir = 'Z:\tmp'; % 文件所在目录
% baseDir = 'Y:\HD2\chen_yw\tmp'; % 文件所在目录

outputBaseName = 'm3-7-w'; % 输出文件名的基础部分

for idx = startIdx:(startIdx + IdxLength-1)
    % 生成输入文件路径
    inputFilePath = fullfile(baseDir, sprintf('reImg_%d.h5', idx));
    % 读取数据
    recondata = h5read(inputFilePath, '/reImg');
%     recondata = squeeze(recondata);
    % 对数据取负
    recondata = -recondata;
    
    % 生成输出文件名
    outputFileName = sprintf('%s%d.mat', outputBaseName, startWavelength + (idx-startIdx) * stepWavelength)
    % 保存为.mat文件
    save(outputFileName, 'recondata');
end

%%
project_name = 'm1';
mkdir(['REG_',project_name]);
projnames = dir([project_name,'*']);
my_threshold = 0.72;
% my_threshold = 0.88;

% 提取文件名中 "-" 后的第一个数字段（例如从 "M2-12_0" 提取 12）
numeric_parts = zeros(1, length(projnames));
for i = 1:length(projnames)
    % 使用正则表达式匹配 "-" 后的第一个连续数字
    match = regexp(projnames(i).name, '-(\d+)', 'tokens');
    if ~isempty(match)
        numeric_parts(i) = str2double(match{1}{1});
    else
        numeric_parts(i) = Inf;  % 若未匹配到数字，则放到最后
    end
end

% 根据数字部分排序
[~, sorted_indices] = sort(numeric_parts);
projnames = projnames(sorted_indices);

% for dir_it = 4

for dir_it = 1:length(projnames)
    projname = projnames(dir_it).name
    load(['./',projname,'/corr_img_test.mat'])
    temp_mask = rcorr_img > my_threshold;
    se = strel('sphere',2);
    temp_mask = imopen(temp_mask,se);
    temp_mask = imclose(temp_mask,se);


    flu = temp_mask.*ramp_img;
    recondata_stack(i,:,:,:) = flu;
    nii = make_nii(flu);
    save_nii(nii,['./REG_',project_name,'/flu_',num2str(dir_it),'.nii'])
end


%%

project_name = 'm1';
mkdir(['REG_',project_name]);
projnames = dir([project_name,'*']);

% 提取文件名中 "-" 后的第一个数字段（例如从 "M2-12_0" 提取 12）
numeric_parts = zeros(1, length(projnames));
for i = 1:length(projnames)
    % 使用正则表达式匹配 "-" 后的第一个连续数字
    match = regexp(projnames(i).name, '-(\d+)', 'tokens');
    if ~isempty(match)
        numeric_parts(i) = str2double(match{1}{1});
    else
        numeric_parts(i) = Inf;  % 若未匹配到数字，则放到最后
    end
end

% 根据数字部分排序
[~, sorted_indices] = sort(numeric_parts);
projnames = projnames(sorted_indices);

% my_threshold = 0.92;

for dir_it = 1:length(projnames)
    projname = projnames(dir_it).name
    source_data = ['./',projname,'/','reg_nii_0.nii'];
    target_data = ['./REG_',project_name,'/',project_name, '_', num2str(dir_it),'.nii'];
    copyfile(source_data, target_data)
end