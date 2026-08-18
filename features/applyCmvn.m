function y = applyCmvn(x)
% Cepstral mean and variance normalization per utterance.

mu = mean(x, 2);
sigma = std(x, 0, 2);
sigma(sigma < 1e-6) = 1;
y = (x - repmat(mu, 1, size(x, 2))) ./ repmat(sigma, 1, size(x, 2));
end
