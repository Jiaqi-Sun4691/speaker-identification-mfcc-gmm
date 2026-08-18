function model = trainSpeakerModel(name, mc)
% Train one speaker model from an extracted feature matrix.

[im,is,ip] = init(mc,16);
[nim1,nis1,nip1,times] = gmm(im,is,ip,mc);

model.name = name;
model.means = nim1;
model.cov = readcov(nis1);
model.prob = nip1;
model.pitch = mc(end,:);
end
