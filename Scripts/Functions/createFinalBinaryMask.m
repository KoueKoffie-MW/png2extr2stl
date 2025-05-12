function finalBinaryMask = createFinalBinaryMask(imgData, colorBlackThreshold)
% createFinalBinaryMask: Creates a binary mask from the image data.
% Inputs:
%   imgData - Image data matrix (RGB).
%   colorBlackThreshold - Threshold for black.
% Output:
%   finalBinaryMask - Logical matrix, the final binary mask.

    rgbImageNormalized = normalize_channel_data(imgData); 
    isRedLow = rgbImageNormalized(:,:,1) < colorBlackThreshold;
    isGreenLow = rgbImageNormalized(:,:,2) < colorBlackThreshold;
    isBlueLow = rgbImageNormalized(:,:,3) < colorBlackThreshold;
    isPixelBlack = isRedLow & isGreenLow & isBlueLow;
    finalBinaryMask = ~isPixelBlack;

    if license('test', 'image_toolbox') || license('test', 'Image_Toolbox') % Check both casings
        finalBinaryMask = bwareaopen(finalBinaryMask, 10); 
        disp('Mask cleanup (bwareaopen) applied.');
    else
        disp('Image Processing Toolbox not found. bwareaopen cleanup skipped.');
    end
end
