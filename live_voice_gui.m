function live_voice_gui
% Live voiceprint recognition GUI.

root = fileparts(mfilename('fullpath'));
addpath(root);
addpath(fullfile(root,'features'));
addpath(fullfile(root,'preprocessing'));
addpath(fullfile(root,'recognition'));
addpath(fullfile(root,'models'));
addpath(fullfile(root,'database'));
cd(root);

app.root = root;
app.fs = 16000;
app.bits = 16;
app.channels = 1;
app.duration = 4;
app.rejectThreshold = -22;
app.marginThreshold = 1.0;
app.recorder = [];
app.lastFile = '';
app.lastFeature = [];
app.tempDir = fullfile(root,'live_recordings');
app.trainDir = fullfile(root,'data','live_train');
if exist(app.tempDir,'dir') ~= 7
    mkdir(app.tempDir);
end
if exist(app.trainDir,'dir') ~= 7
    mkdir(app.trainDir);
end

app.fig = figure('Name','现场声纹识别','NumberTitle','off', ...
    'MenuBar','none','ToolBar','none','Color',[0.95 0.96 0.97], ...
    'Position',[120 80 1180 720],'Resize','on');

app.status = uicontrol(app.fig,'Style','text','String','准备就绪', ...
    'Units','normalized','Position',[0.02 0.94 0.58 0.04], ...
    'BackgroundColor',[0.95 0.96 0.97],'HorizontalAlignment','left', ...
    'FontSize',12,'FontWeight','bold');

app.result = uicontrol(app.fig,'Style','text','String','识别结果：-', ...
    'Units','normalized','Position',[0.62 0.94 0.36 0.04], ...
    'BackgroundColor',[0.95 0.96 0.97],'HorizontalAlignment','left', ...
    'FontSize',12,'FontWeight','bold','ForegroundColor',[0.10 0.25 0.45]);

uicontrol(app.fig,'Style','text','String','录音时长(秒)', ...
    'Units','normalized','Position',[0.02 0.885 0.10 0.035], ...
    'BackgroundColor',[0.95 0.96 0.97],'HorizontalAlignment','left');
app.durationEdit = uicontrol(app.fig,'Style','edit','String',num2str(app.duration), ...
    'Units','normalized','Position',[0.12 0.885 0.06 0.04], ...
    'BackgroundColor','white');
uicontrol(app.fig,'Style','text','String','陌生人阈值', ...
    'Units','normalized','Position',[0.02 0.835 0.10 0.035], ...
    'BackgroundColor',[0.95 0.96 0.97],'HorizontalAlignment','left');
app.thresholdEdit = uicontrol(app.fig,'Style','edit','String',num2str(app.rejectThreshold), ...
    'Units','normalized','Position',[0.12 0.835 0.06 0.04], ...
    'BackgroundColor','white');
uicontrol(app.fig,'Style','text','String','分数差阈值', ...
    'Units','normalized','Position',[0.20 0.835 0.10 0.035], ...
    'BackgroundColor',[0.95 0.96 0.97],'HorizontalAlignment','left');
app.marginEdit = uicontrol(app.fig,'Style','edit','String',num2str(app.marginThreshold), ...
    'Units','normalized','Position',[0.30 0.835 0.06 0.04], ...
    'BackgroundColor','white');

app.recordBtn = uicontrol(app.fig,'Style','pushbutton','String','录音', ...
    'Units','normalized','Position',[0.20 0.875 0.09 0.055], ...
    'FontSize',11,'Callback',@recordCallback);
app.playBtn = uicontrol(app.fig,'Style','pushbutton','String','播放', ...
    'Units','normalized','Position',[0.30 0.875 0.09 0.055], ...
    'FontSize',11,'Callback',@playCallback);
app.identifyBtn = uicontrol(app.fig,'Style','pushbutton','String','识别', ...
    'Units','normalized','Position',[0.40 0.875 0.09 0.055], ...
    'FontSize',11,'Callback',@identifyCallback);
app.enrollBtn = uicontrol(app.fig,'Style','pushbutton','String','录入/更新说话人', ...
    'Units','normalized','Position',[0.50 0.875 0.13 0.055], ...
    'FontSize',11,'Callback',@enrollCallback);
app.rebuildBtn = uicontrol(app.fig,'Style','pushbutton','String','用 data 重建数据库', ...
    'Units','normalized','Position',[0.64 0.875 0.14 0.055], ...
    'FontSize',11,'Callback',@rebuildCallback);
app.loadBtn = uicontrol(app.fig,'Style','pushbutton','String','选择 wav', ...
    'Units','normalized','Position',[0.79 0.875 0.09 0.055], ...
    'FontSize',11,'Callback',@loadWavCallback);
app.saveTrainBtn = uicontrol(app.fig,'Style','pushbutton','String','保存训练样本', ...
    'Units','normalized','Position',[0.39 0.815 0.13 0.05], ...
    'FontSize',11,'Callback',@saveTrainingCallback);

app.speakerList = uicontrol(app.fig,'Style','listbox','String',databaseNames(root), ...
    'Units','normalized','Position',[0.89 0.58 0.09 0.35], ...
    'BackgroundColor','white','FontSize',10);
uicontrol(app.fig,'Style','text','String','数据库', ...
    'Units','normalized','Position',[0.89 0.535 0.09 0.035], ...
    'BackgroundColor',[0.95 0.96 0.97],'HorizontalAlignment','center');

app.waveAx = axes('Parent',app.fig,'Units','normalized','Position',[0.06 0.59 0.77 0.24]);
title(app.waveAx,'波形');
xlabel(app.waveAx,'时间 / s');
ylabel(app.waveAx,'幅度');
grid(app.waveAx,'on');

app.specAx = axes('Parent',app.fig,'Units','normalized','Position',[0.06 0.33 0.77 0.20]);
title(app.specAx,'频谱声纹');
xlabel(app.specAx,'时间帧');
ylabel(app.specAx,'频率');

app.mfccAx = axes('Parent',app.fig,'Units','normalized','Position',[0.06 0.08 0.77 0.20]);
title(app.mfccAx,'MFCC 声纹');
xlabel(app.mfccAx,'时间帧');
ylabel(app.mfccAx,'系数');

guidata(app.fig, app);

function recordCallback(src,evt)
app = guidata(src);
duration = str2double(get(app.durationEdit,'String'));
if isnan(duration) || duration <= 0
    duration = app.duration;
    set(app.durationEdit,'String',num2str(duration));
end

setStatus(app,'正在录音，请开始说话...');
drawnow;
rec = audiorecorder(app.fs, app.bits, app.channels);
recordblocking(rec, duration);
x = getaudiodata(rec);

file = fullfile(app.tempDir, ['live_' datestr(now,'yyyymmdd_HHMMSS') '.wav']);
audiowrite(file, x, app.fs);
app.lastFile = file;
app.lastFeature = [];
guidata(src, app);

setStatus(app, ['录音完成：' file]);
drawVoice(app, file, []);
end

function playCallback(src,evt)
app = guidata(src);
if isempty(app.lastFile) || exist(app.lastFile,'file') ~= 2
    setStatus(app,'还没有录音或选择 wav。');
    return;
end
[x,fs] = audioread(app.lastFile);
sound(x,fs);
setStatus(app,'正在播放当前录音。');
end

function identifyCallback(src,evt)
app = guidata(src);
if isempty(app.lastFile) || exist(app.lastFile,'file') ~= 2
    setStatus(app,'请先录音或选择 wav。');
    return;
end
db = fullfile(app.root,'speech_database.dat');
if exist(db,'file') ~= 2
    setStatus(app,'没有找到 speech_database.dat，请先录入说话人或重建数据库。');
    return;
end

try
    dbVars = load(db,'-mat');
    data = dbVars.data;
    setStatus(app,'正在提取声纹并识别...');
    drawnow;
    mc = extractFeatureFromFile(app.lastFile);
    threshold = str2double(get(app.thresholdEdit,'String'));
    if isnan(threshold)
        threshold = app.rejectThreshold;
        set(app.thresholdEdit,'String',num2str(threshold));
    end
    marginThreshold = str2double(get(app.marginEdit,'String'));
    if isnan(marginThreshold)
        marginThreshold = app.marginThreshold;
        set(app.marginEdit,'String',num2str(marginThreshold));
    end
    [name, speakerIndex, score, accepted, candidateName, allScores, rejectReason, secondName, margin] = identifyFeature(mc, data, threshold, marginThreshold);
    app.lastFeature = mc;
    guidata(src, app);
    scoreText = formatScores(data, allScores);
    if accepted
        set(app.result,'String',sprintf('识别结果：%s    score=%.4f', name, score));
        setStatus(app, ['识别完成。' scoreText]);
    elseif strcmp(rejectReason,'small_margin')
        set(app.result,'String',sprintf('识别结果：不确定    可能是 %s 或 %s    差值=%.4f', candidateName, secondName, margin));
        setStatus(app, ['一二名分数太接近，建议重录或增加训练样本。' scoreText]);
    else
        set(app.result,'String',sprintf('识别结果：陌生人    最近=%s score=%.4f', candidateName, score));
        setStatus(app, ['拒识为陌生人。' scoreText]);
    end
    drawVoice(app, app.lastFile, mc);
catch err
    setStatus(app, ['识别失败：' err.message]);
end
end

function enrollCallback(src,evt)
app = guidata(src);
if isempty(app.lastFile) || exist(app.lastFile,'file') ~= 2
    setStatus(app,'请先录一段要录入的声音。');
    return;
end

answer = inputdlg({'说话人名称'},'录入/更新说话人',1,{''});
if isempty(answer) || isempty(strtrim(answer{1}))
    return;
end
speakerName = strtrim(answer{1});

try
    setStatus(app,'正在训练当前说话人模型...');
    drawnow;
    mc = extractFeatureFromFile(app.lastFile);
    model = trainSpeakerModel(speakerName, mc);
    db = fullfile(app.root,'speech_database.dat');
    if exist(db,'file') == 2
        dbVars = load(db,'-mat');
        data = dbVars.data;
    else
        data = struct('name',{},'means',{},'cov',{},'prob',{},'pitch',{});
        speaker_number = 0;
    end

    idx = find(strcmp({data.name}, speakerName), 1);
    if isempty(idx)
        speaker_number = length(data) + 1;
        data(speaker_number) = model;
        msg = ['已录入新说话人：' speakerName];
    else
        choice = questdlg(['说话人 "' speakerName '" 已存在，是否用当前录音更新模型？'], ...
            '更新说话人','更新','取消','更新');
        if ~strcmp(choice,'更新')
            setStatus(app,'已取消更新。');
            return;
        end
        data(idx) = model;
        speaker_number = length(data);
        msg = ['已更新说话人：' speakerName];
    end
    save(db,'data','speaker_number');
    app.lastFeature = mc;
    set(app.speakerList,'String',databaseNames(app.root));
    guidata(src, app);
    setStatus(app,msg);
    drawVoice(app, app.lastFile, mc);
catch err
    setStatus(app, ['录入失败：' err.message]);
end
end

function rebuildCallback(src,evt)
app = guidata(src);
choice = questdlg('这会用 data 目录重新生成 speech_database.dat，旧库会备份。继续吗？', ...
    '重建数据库','继续','取消','继续');
if ~strcmp(choice,'继续')
    return;
end
try
    setStatus(app,'正在用 data 目录重建数据库，可能需要一两分钟...');
    drawnow;
    train_data_database;
    set(app.speakerList,'String',databaseNames(app.root));
    setStatus(app,'数据库重建完成。');
catch err
    setStatus(app, ['重建失败：' err.message]);
end
end

function loadWavCallback(src,evt)
app = guidata(src);
[name,path] = uigetfile({'*.wav','WAV 文件 (*.wav)'},'选择 wav');
if isequal(name,0)
    return;
end
app.lastFile = fullfile(path,name);
app.lastFeature = [];
guidata(src, app);
setStatus(app, ['已选择：' app.lastFile]);
drawVoice(app, app.lastFile, []);
end

function saveTrainingCallback(src,evt)
app = guidata(src);
if isempty(app.lastFile) || exist(app.lastFile,'file') ~= 2
    setStatus(app,'请先录音或选择 wav，再保存训练样本。');
    return;
end

defaultName = '';
names = get(app.speakerList,'String');
if iscell(names) && ~isempty(names)
    value = get(app.speakerList,'Value');
    if value >= 1 && value <= length(names)
        defaultName = names{value};
        if strcmp(defaultName,'无数据库') || strcmp(defaultName,'空数据库') || strcmp(defaultName,'数据库读取失败')
            defaultName = '';
        end
    end
end

answer = inputdlg({'说话人名称'},'保存训练样本',1,{defaultName});
if isempty(answer) || isempty(strtrim(answer{1}))
    return;
end

speakerName = sanitizeSpeakerName(strtrim(answer{1}));
speakerDir = fullfile(app.trainDir, speakerName);
if exist(speakerDir,'dir') ~= 7
    mkdir(speakerDir);
end

targetFile = fullfile(speakerDir, [speakerName '_' datestr(now,'yyyymmdd_HHMMSS') '.wav']);
copyfile(app.lastFile, targetFile);
setStatus(app, ['已保存训练样本：' targetFile '。多录几条后点击“用 data 重建数据库”。']);
end

function drawVoice(app, file, mc)
try
    [x,fs] = audioread(file);
    if size(x,2) > 1
        x = mean(x,2);
    end
    t = (0:length(x)-1) / fs;
    axes(app.waveAx);
    cla(app.waveAx);
    plot(app.waveAx,t,x,'Color',[0.12 0.32 0.55]);
    grid(app.waveAx,'on');
    title(app.waveAx,'波形');
    xlabel(app.waveAx,'时间 / s');
    ylabel(app.waveAx,'幅度');

    y = preprocessSpeech(file,8000,1);
    axes(app.specAx);
    cla(app.specAx);
    [s,f,tt] = spectrogram(y,hamming(256),160,512,8000);
    imagesc(app.specAx,tt,f,20*log10(abs(s)+eps));
    axis(app.specAx,'xy');
    title(app.specAx,'频谱声纹');
    xlabel(app.specAx,'时间 / s');
    ylabel(app.specAx,'频率 / Hz');
    colormap(app.specAx, parula);
    colorbar(app.specAx);

    if isempty(mc)
        mc = extractFeatureFromFile(file);
    end
    axes(app.mfccAx);
    cla(app.mfccAx);
    imagesc(app.mfccAx,mc(1:end-1,:));
    axis(app.mfccAx,'xy');
    title(app.mfccAx,'MFCC 声纹');
    xlabel(app.mfccAx,'时间帧');
    ylabel(app.mfccAx,'系数');
    colormap(app.mfccAx, hot);
    colorbar(app.mfccAx);
catch err
    setStatus(app, ['显示声纹失败：' err.message]);
end
end

function names = databaseNames(root)
db = fullfile(root,'speech_database.dat');
if exist(db,'file') ~= 2
    names = {'无数据库'};
    return;
end
try
    s = load(db,'-mat');
    if isfield(s,'data') && ~isempty(s.data)
        names = {s.data.name};
    else
        names = {'空数据库'};
    end
catch
    names = {'数据库读取失败'};
end
end

function name = sanitizeSpeakerName(name)
name = regexprep(name,'[\\/:*?"<>|]','_');
name = strtrim(name);
if isempty(name)
    name = 'speaker';
end
end

function setStatus(app, text)
set(app.status,'String',text);
drawnow;
end

function text = formatScores(data, scores)
[sortedScores, order] = sort(scores, 'descend');
parts = cell(1,length(order));
for i = 1:length(order)
    parts{i} = sprintf('%s %.2f', data(order(i)).name, sortedScores(i));
end
text = [' 分数：' strjoin(parts, ' | ')];
end
end
