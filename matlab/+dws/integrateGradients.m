function surfaceIm = integrateGradients(gradients)
    % Integrate a gradient field to obtain the surface which has those gradients
    %
    % surfaceIm = dws.integrateGradients(gradients)
    %
    % Purpose
    % Fourier integration needs a periodic image, so the field is first mirrored to twice its
    % size. When a surface is mirrored left/right its x gradient changes sign, and when it is
    % mirrored up/down its y gradient changes sign. Without these sign changes the tilt and the
    % oblique astigmatism are lost, and coma produces a false tilt.
    %
    % Inputs
    % gradients - rows by columns by 2 array. The first plane is the gradient along x (columns)
    %             and the second is the gradient along y (rows).
    %
    % Outputs
    % surfaceIm - The surface (rows by columns). The mean (piston) is arbitrary.


    M=size(gradients,1);
    N=size(gradients,2);

    gradX = gradients(:,:,1);
    gradY = gradients(:,:,2);

    mirroredX = [gradX, -fliplr(gradX); flipud(gradX), -rot90(gradX,2)];
    mirroredY = [gradY, fliplr(gradY); -flipud(gradY), -rot90(gradY,2)];

    [Kx,Ky]=meshgrid(-N:N-1,-M:M-1);
    S=Kx*pi/N + 1i*Ky*pi/M;
    Ks=zeros(2*M,2*N);
    Ks(S~=0)=1./S(S~=0);

    prov=real( dws.IFFT( -1i*Ks.*dws.FFT(mirroredX+1i*mirroredY) ) );
    surfaceIm=prov(1:M,1:N);

end
