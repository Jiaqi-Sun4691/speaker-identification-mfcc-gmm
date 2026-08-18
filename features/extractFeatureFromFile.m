function mc = extractFeatureFromFile(file)
% Extract the same feature used by database training and recognition.

options = voiceFeatureOptions;
filt = melfilter(150,300,15);
fr = frm(file,16,8000,1);
mc2 = train(fr,filt,20);
mc2 = mc2(3:18,:);
mc = banshengsin(mc2);
if options.useCmvn
    mc = applyCmvn(mc);
end

[pathname,name,ext] = fileparts(file);
if isempty(pathname)
    pathname = '';
else
    pathname = [pathname filesep];
end
pitchValue = pitch(pathname,[name ext]);

a = length(pitchValue);
b = length(mc(1,:));
if a > b
    pitchValue(b+1:a) = [];
else
    pitchValue(a+1:b) = 0;
end
pitchValue = options.pitchWeight * pitchValue;
mc = [mc;pitchValue];
end
