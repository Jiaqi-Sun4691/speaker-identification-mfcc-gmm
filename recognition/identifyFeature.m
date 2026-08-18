function [name, speakerIndex, score, accepted, candidateName, allScores, rejectReason, secondName, margin] = identifyFeature(mc, data, threshold, marginThreshold)
% Identify one feature matrix and optionally reject weak matches.

if nargin < 3
    threshold = -22;
end
if nargin < 4
    marginThreshold = 1.0;
end

allScores = speakerScores(mc, data);
[sortedScores, order] = sort(allScores, 'descend');
speakerIndex = order(1);
score = sortedScores(1);
candidateName = data(speakerIndex).name;
if length(sortedScores) > 1
    margin = sortedScores(1) - sortedScores(2);
    secondName = data(order(2)).name;
else
    margin = inf;
    secondName = '';
end

accepted = (score > threshold) && (margin >= marginThreshold);
if accepted
    name = candidateName;
    rejectReason = '';
elseif score <= threshold
    name = '陌生人';
    rejectReason = 'low_score';
else
    name = '不确定';
    rejectReason = 'small_margin';
end
end
