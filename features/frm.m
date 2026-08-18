% Preprocessing: read wav, denoise, endpoint detection, and frame signal.
function fr=frm(file,duration,fs,x)
if nargin < 4
    x = 1;
end

sig = preprocessSpeech(file, fs, 1);
if length(sig)>400000
    sig=sig(1:400000);
end

% x is kept for compatibility with old calls. Do not truncate recognition
% audio here; training and live recognition must use the same speech region.

try
    [thr,sorh,keepapp] = ddencmp('den','wv',sig);
    sig = wdencmp('gbl',sig,'db3',2,thr,sorh,keepapp);
catch
end

l=length(sig);
width=round(fs*duration/1000);
if l < width
    fr(width-1,1)=0;
    fr(1:l,1)=sig(:);
    return;
end

nframes=floor((3*l/(2*width))-2);
if nframes < 1
    nframes = 1;
end

h=hamming(width-1);
numf=1;
crossperfrm=max(14, round(0.12*(width-1)));
fr(width-1,1)=0;

for i=1:nframes
    t=floor((i-1)*2*width/3)+1;
    stopIndex=min(t+width-2,l);
    frame=sig(t:stopIndex);
    if length(frame) < width-1
        frame(width-1)=0;
    end

    count=sum(abs(diff(sign(frame))))/2;
    if count < crossperfrm
        fr(:,numf)=frame(:).*h;
        numf=numf+1;
    end
end

if numf == 1
    fr(:,1)=sig(1:width-1).*h;
end
