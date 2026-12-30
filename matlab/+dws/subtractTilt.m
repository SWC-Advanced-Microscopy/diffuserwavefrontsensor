function phaseImage = subtractTilt(phaseImage)
    % Subtract the tilt from a phase image
    %
    % phaseImage = dws.subtractTilt(phaseImage)
    %
    % The plane is fitted within the inscribed circle, as this is the area over which the
    % Zernike polynomials are defined. The tilt then does not mix with the coma.

    [nRows,nCols] = size(phaseImage);
    [X,Y] = meshgrid( ((1:nCols)-0.5)*2/nCols-1, ((1:nRows)-0.5)*2/nRows-1 );
    inCircle = (X.^2 + Y.^2) <= 1;

    plane = [ones(nnz(inCircle),1), X(inCircle), Y(inCircle)] \ phaseImage(inCircle);
    phaseImage = phaseImage - plane(2)*X - plane(3)*Y;

end
