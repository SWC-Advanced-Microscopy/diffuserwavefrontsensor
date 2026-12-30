% Check that wavefronts are recovered from their gradients, and that tilt can be subtracted
%
% From the "matlab" directory: runtests('tests')

% The code is in the directory above this one
addpath(fileparts(fileparts(mfilename('fullpath'))))

axisVals = ((1:128)-0.5)*2/128-1;
[X,Y] = meshgrid(axisVals,axisVals);
stepSize = 2/128;
inCircle = X.^2+Y.^2<=1;
removeMean = @(im) im-mean(im(:));

% Each row is: name, surface, x gradient, y gradient
R2 = X.^2+Y.^2;
surfaces = { ...
    'horizontal tilt',       X,          ones(size(X)),     zeros(size(X)); ...
    'vertical tilt',         Y,          zeros(size(X)),    ones(size(X)); ...
    'defocus',               2*R2-1,     4*X,               4*Y; ...
    'oblique astigmatism',   2*X.*Y,     2*Y,               2*X; ...
    'vertical astigmatism',  X.^2-Y.^2,  2*X,               -2*Y; ...
    'horizontal coma',       X.*(3*R2-2), 9*X.^2+3*Y.^2-2,  6*X.*Y};

%% Every surface is recovered
for ii=1:size(surfaces,1)
    recovered = dws.integrateGradients(cat(3,surfaces{ii,3},surfaces{ii,4})*stepSize);
    difference = removeMean(recovered)-removeMean(surfaces{ii,2});
    assert(max(abs(difference(inCircle)))<0.05, '%s is not recovered', surfaces{ii,1})
end

%% Only the tilt is subtracted
coma = surfaces{6,2};
cleaned = dws.subtractTilt(coma + 5*X - 3*Y);
assert(max(abs(cleaned(:)-coma(:)))<0.05)
