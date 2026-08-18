function sig = preprocessSpeech(file, targetFs, doTrim)
% Read microphone/test wav files in a consistent way.

if nargin < 2
    targetFs = 8000;
end
if nargin < 3
    doTrim = 1;
end

try
    [sig, fs0] = audioread(file);
catch
    [sig, fs0] = wavread(file);
end
if size(sig, 2) > 1
    sig = mean(sig, 2);
end
sig = sig(:);
sig = sig - mean(sig);

mx = max(abs(sig));
if mx > 0
    sig = sig / mx;
end

if fs0 ~= targetFs
    try
        sig = resample(sig, targetFs, fs0);
    catch
        t0 = (0:length(sig) - 1) / fs0;
        t1 = 0:1 / targetFs:t0(end);
        sig = interp1(t0, sig, t1, 'linear')';
    end
end

try
    [b, a] = butter(4, [80 3400] / (targetFs / 2), 'bandpass');
    sig = filter(b, a, sig);
catch
end

if doTrim
    sig = trim(sig, targetFs);
end

sig = sig - mean(sig);
mx = max(abs(sig));
if mx > 0
    sig = sig / mx;
end
