% Pitch period by autocorrelation after shared preprocessing.
function s=pitch(x,y)
fs=8000;
signal=preprocessSpeech(strcat(x,y),fs,1);

FrameLen = 450;
FrameInc = 128;
if length(signal) < FrameLen
    s = 0;
    return;
end

temp = enframe(signal, FrameLen, FrameInc);
[m,n] = size(temp);
s = zeros(1,m);

for t=1:m
    newsignal=temp(t,:);

    f=900;
    [B,A]=butter(30,2*f/fs);
    newsignal=filter(B,A,newsignal);

    amax=max(abs(newsignal(1:100)));
    bmax=max(abs(newsignal(n-99:n)));
    cl=0.68*min(amax,bmax);

    for i=1:n
        if newsignal(i)>cl
            newsignal(i)=newsignal(i)-cl;
        elseif newsignal(i)<-cl
            newsignal(i)=newsignal(i)+cl;
        else
            newsignal(i)=0;
        end
    end
    newsignal0=sign(newsignal);

    Rk=zeros(1,150);
    for i=21:300
        Rk(1)=Rk(1)+newsignal(i)*newsignal0(i);
    end

    for i=20:150
        for j=21:300
            Rk(i)=Rk(i)+newsignal(j)*newsignal0(j+i);
        end
    end

    Rmax=max(Rk(20:150));
    if Rmax<0.25*Rk(1)
        p=0;
    else
        [dummy,p]=max(Rk(20:150));
    end
    s(t)=p;
end
s=s*1/fs;
