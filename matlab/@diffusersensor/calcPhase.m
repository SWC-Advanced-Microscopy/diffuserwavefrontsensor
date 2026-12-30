function calcPhase(obj)
    % Obtain the phase plot (wavefront plot) based on the current reference and test images
    %
    % diffusersensor.calcphase
    %
    % Calculate the phase plot and fit Zernike polynomials to it

    if isempty(obj.refImage)
        return
    end

    %Stop the acquisition if it's running (and restart at the end)
    vidRunning=obj.cam.isrunning;
    if vidRunning
        obj.cam.stopVideo
    end
    verbose=true;

    % Convert to meters
    pixSize = obj.pixSize * 1E-6;
    lambda  = obj.lambda  * 1E-9; 
    camDistance= obj.camDistance * 1E-3;

    testImage=obj.testImage;
    refImage =obj.refImage;


    if isa(obj.hRect,'imrect') && isvalid(obj.hRect)
        pos = obj.hRect.getPosition;
        imCols = round(pos(1):pos(3)+pos(1));
        imRows = round(pos(2):pos(4)+pos(2));
        testImage = testImage(imRows,imCols);
        refImage  = refImage(imRows,imCols);
    end

    if obj.fastCalc && size(testImage,1)>obj.fastCalcMinImSize
        fprintf('Running quick and dirty phase calc\n')
        frameDownscaleFactor = obj.frameDownscaleFactor;
        gradientImDownscaleFactor = obj.gradientImDownscaleFactor;
    else
        frameDownscaleFactor=1;
        gradientImDownscaleFactor=1;
    end

    if frameDownscaleFactor>1 || frameDownscaleFactor<0.01
        fprintf('frameDownscaleFactor out of range. Setting it to 1\n')
        frameDownscaleFactor=1;
    end
    if gradientImDownscaleFactor>1 || gradientImDownscaleFactor<0.01
        fprintf('gradientImDownscaleFactor out of range. Setting it to 1\n')
        gradientImDownscaleFactor=1;
    end


    if obj.frameDownscaleFactor<=1 && obj.frameDownscaleFactor>0.01
        pixSize = pixSize / obj.frameDownscaleFactor; %Correct the pixel size
        testImage = imresize(testImage,obj.frameDownscaleFactor);
        refImage = imresize(refImage,obj.frameDownscaleFactor);
    end

    if obj.transCor
        if verbose
            t=tic;
            fprintf('Doing translation correction...')
        end
        origImageSize = size(testImage);
        [testImage,shiftBy]=dws.apply_ffttrans(testImage,refImage);
        cropBy = ceil(max(abs(shiftBy)));
        if cropBy>1
            testImage = testImage(cropBy:end-cropBy,cropBy:end-cropBy);
            refImage= refImage(cropBy:end-cropBy,cropBy:end-cropBy);
            %Plot it so we know for sure what we're doing
            tmp = repmat(refImage,[1,1,3]);
            tmp(:,:,2) = testImage; %which has been registered
            tmp(:,:,3) = 0;
            obj.hImLive.CData = tmp;

            %How much overlap is there between the registered and original images?
            overlap=round((prod(size(testImage))/prod(origImageSize))*100);
            obj.hTitle.String = sprintf('OVERLAY OF REGISTERED IMAGE: %d%% overlap',overlap);
            drawnow
        end
        if verbose
            fprintf('done: %0.1f s\n',toc(t))
        end
    else
        obj.updateLiveImage
    end





    %----------  non-rigid image registration  ----------
    PL=3;
    if verbose
        t=tic;
        fprintf('Running demon registration....')
    end
    obj.gradients=imregdemons(testImage,refImage,10*ones(PL,1), ...
        'AccumulatedFieldSmoothing',3,'PyramidLevels',PL,'DisplayWaitbar',false);
    % obj.gradients is the displacement field along rows and columns used to align the fixed to the moving image
    if verbose
        fprintf('done: %0.1f s\n',toc(t))
    end

    % We can resize the gradient images further, as they should be smooth
    if obj.gradientImDownscaleFactor<1 && obj.gradientImDownscaleFactor>0.01
        pixSize = pixSize / obj.gradientImDownscaleFactor;
        obj.gradients = imresize(obj.gradients,obj.gradientImDownscaleFactor);
    end

    %----------   Fourier integration   ----------
    if verbose
        t=tic;
        fprintf('Fourier integration...')
    end

    integrated = dws.integrateGradients(obj.gradients);

    if verbose
        fprintf('done: %0.1f s\n',toc(t))
    end
    % ----------   phase scaling factor   ----------
    SF=obj.gradientImDownscaleFactor*2*pi*pixSize^2/(lambda*camDistance); %scaling factor
    obj.phaseImage=SF*integrated;


    % Get rid of most of the piston, since our sensor can't measure this
    obj.phaseImage=obj.phaseImage-mean(obj.phaseImage(:));

    if obj.subtractTilt
        obj.phaseImage=dws.subtractTilt(obj.phaseImage);
    end


    % Fit Zernikes
    if obj.doFitZernike
        obj.calcZernike
    else
        obj.zernCoefs=[];
        obj.zernNames=[];
    end

    obj.lastPhaseImTime = now; %Update the time at which the phase image was last calculated

    if vidRunning
        obj.cam.startVideo
    end
end
