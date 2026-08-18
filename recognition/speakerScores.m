function scores = speakerScores(mc, data)
% Average log likelihood for every speaker model.

nosp = length(data);
nFrames = length(mc(1,:));
scores = zeros(nosp,1);

for s = 1:nosp
    means = data(s).means;
    covs = data(s).cov;
    weights = data(s).prob(:);
    nMix = length(weights);
    frameScores = zeros(1,nFrames);

    for t = 1:nFrames
        logMix = zeros(nMix,1);
        x = mc(:,t);
        for j = 1:nMix
            v = diag(covs(:,:,j));
            v(v < 0.01) = 0.01;
            diff = x - means(:,j);
            logGauss = -0.5 * (sum(log(2*pi*v)) + sum((diff.^2)./v));
            logMix(j) = log(max(weights(j),eps)) + logGauss;
        end
        m = max(logMix);
        frameScores(t) = m + log(sum(exp(logMix - m)));
    end

    scores(s) = mean(frameScores);
end
end 
