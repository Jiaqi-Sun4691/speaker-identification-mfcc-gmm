function trimmedX = trim(x, Fs)
% Endpoint detection for noisy microphone recordings.
% Keeps the main speech region and removes leading/trailing silence.

if nargin < 2
    Fs = 8000;
end

if isempty(x)
    trimmedX = x;
    return;
end

if size(x, 2) > 1
    x = mean(x, 2);
end
x = x(:);
x = x - mean(x);

mx = max(abs(x));
if mx > 0
    x = x / mx;
end

frameLen = max(1, round(0.025 * Fs));
frameInc = max(1, round(0.010 * Fs));
if length(x) <= frameLen
    trimmedX = x;
    return;
end

win = hamming(frameLen);
nFrames = floor((length(x) - frameLen) / frameInc) + 1;
energy = zeros(1, nFrames);
zcr = zeros(1, nFrames);

for i = 1:nFrames
    idx = (i - 1) * frameInc + 1;
    frame = x(idx:idx + frameLen - 1) .* win;
    energy(i) = log(sum(frame .^ 2) + eps);
    zcr(i) = sum(abs(diff(sign(frame)))) / (2 * frameLen);
end

noiseFrames = max(3, min(round(0.20 * Fs / frameInc), floor(nFrames / 3)));
noiseEnergy = energy(1:noiseFrames);
noiseZcr = zcr(1:noiseFrames);

energyThr = median(noiseEnergy) + max(0.6, 2.5 * std(noiseEnergy));
energyThr = min(energyThr, max(energy) - 0.15);
zcrThr = median(noiseZcr) + 3 * std(noiseZcr);

speech = (energy > energyThr) | ((energy > median(noiseEnergy) + 0.25) & (zcr < zcrThr));
speech = smoothVadMask(speech, round(0.030 * Fs / frameInc), round(0.120 * Fs / frameInc));

idx = find(speech);
if isempty(idx)
    trimmedX = x;
    return;
end

padFrames = round(0.080 * Fs / frameInc);
startFrame = max(1, idx(1) - padFrames);
finishFrame = min(nFrames, idx(end) + padFrames);
xStart = (startFrame - 1) * frameInc + 1;
xFinish = min(length(x), (finishFrame - 1) * frameInc + frameLen);
trimmedX = x(xStart:xFinish);
end

function y = smoothVadMask(x, minSpeech, minSilence)
y = x(:)';
if minSpeech < 1
    minSpeech = 1;
end
if minSilence < 1
    minSilence = 1;
end

d = diff([0 y 0]);
starts = find(d == 1);
stops = find(d == -1) - 1;
for k = 1:length(starts)
    if stops(k) - starts(k) + 1 < minSpeech
        y(starts(k):stops(k)) = 0;
    end
end

d = diff([1 y 1]);
starts = find(d == -1);
stops = find(d == 1) - 1;
for k = 1:length(starts)
    if stops(k) - starts(k) + 1 < minSilence
        y(starts(k):stops(k)) = 1;
    end
end
end
