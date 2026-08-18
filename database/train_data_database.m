function train_data_database
% Build speech_database.dat from the wav files under data.
clc;

root = fileparts(fileparts(mfilename('fullpath')));
addpath(fullfile(root,'features'));
addpath(fullfile(root,'preprocessing'));
addpath(fullfile(root,'models'));
cd(root);

speakers = struct('name',{},'trainDirs',{},'excludeContains',{});
maxFilesPerSpeaker = 20;

speakers(1).name = 'lc';
speakers(1).trainDirs = {fullfile(root,'data','voice_lc (2)','voice_lc'), ...
                         fullfile(root,'data','train','leican'), ...
                         fullfile(root,'data','add_lc','add_lc')};
speakers(1).excludeContains = {'test'};

speakers(2).name = 'jlw';
speakers(2).trainDirs = {fullfile(root,'data','jlw-cn+en-individual'), ...
                         fullfile(root,'data','train','liwei')};
speakers(2).excludeContains = {};

speakers(3).name = 'zzh';
speakers(3).trainDirs = {fullfile(root,'data','voice_zzh','voice_zzh'), ...
                         fullfile(root,'data','train','zzh')};
speakers(3).excludeContains = {'test'};

liveTrainRoot = fullfile(root,'data','live_train');
if exist(liveTrainRoot,'dir') == 7
    liveDirs = dir(liveTrainRoot);
    for i = 1:length(liveDirs)
        if ~liveDirs(i).isdir || strcmp(liveDirs(i).name,'.') || strcmp(liveDirs(i).name,'..')
            continue;
        end

        speakerName = liveDirs(i).name;
        speakerDir = fullfile(liveTrainRoot, speakerName);
        idx = find(strcmp({speakers.name}, speakerName), 1);
        if isempty(idx)
            idx = length(speakers) + 1;
            speakers(idx).name = speakerName;
            speakers(idx).trainDirs = {speakerDir};
            speakers(idx).excludeContains = {};
        else
            speakers(idx).trainDirs = [{speakerDir} speakers(idx).trainDirs];
        end
    end
end

if exist('speech_database.dat','file') == 2
    backup = ['speech_database_backup_' datestr(now,'yyyymmdd_HHMMSS') '.dat'];
    copyfile('speech_database.dat', backup);
    fprintf('Old database backed up to %s\n', backup);
end

data = struct('name',{},'means',{},'cov',{},'prob',{},'pitch',{});
speaker_number = length(speakers);

for s = 1:speaker_number
    files = {};
    for d = 1:length(speakers(s).trainDirs)
        files = [files collectWavFiles(speakers(s).trainDirs{d}, speakers(s).excludeContains)];
    end

    if isempty(files)
        error('No training wav files found for speaker %s.', speakers(s).name);
    end
    if length(files) > maxFilesPerSpeaker
        files = files(1:maxFilesPerSpeaker);
    end

    fprintf('Training %s with %d files...\n', speakers(s).name, length(files));
    mcAll = [];
    pitchAll = [];
    for i = 1:length(files)
        fprintf('  %s\n', files{i});
        mc = extractFeatureFromFile(files{i});
        mcAll = [mcAll mc];
        pitchAll = [pitchAll mc(end,:)];
    end

    [im,is,ip] = init(mcAll,16);
    [nim1,nis1,nip1,times] = gmm(im,is,ip,mcAll);

    data(s).name = speakers(s).name;
    data(s).means = nim1;
    data(s).cov = readcov(nis1);
    data(s).prob = nip1;
    data(s).pitch = pitchAll;
end

save('speech_database.dat','data','speaker_number');
fprintf('Done. Created %s with %d speakers.\n', fullfile(root,'speech_database.dat'), speaker_number);
end

function files = collectWavFiles(folder, excludeContains)
files = {};
if exist(folder,'dir') ~= 7
    return;
end

items = dir(folder);
for i = 1:length(items)
    name = items(i).name;
    if strcmp(name,'.') || strcmp(name,'..')
        continue;
    end

    full = fullfile(folder,name);
    if items(i).isdir
        files = [files collectWavFiles(full, excludeContains)];
    else
        [pathstr,base,ext] = fileparts(full);
        if strcmpi(ext,'.wav') && ~shouldExclude(lower(full), excludeContains)
            files{end+1} = full;
        end
    end
end
end

function tf = shouldExclude(name, words)
tf = 0;
for k = 1:length(words)
    if ~isempty(strfind(name, lower(words{k})))
        tf = 1;
        return;
    end
end
end
