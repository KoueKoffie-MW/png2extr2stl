function [imgData, originalDataType] = loadImageAndApplyBuffer(imageFilepath, addBuffer, bufferThickness, bufferColor)
% loadImageAndApplyBuffer: Loads an image and optionally applies a buffer.
% Inputs:
%   imageFilepath - String, path to the image file.
%   addBuffer - Logical, true to add buffer, false otherwise.
%   bufferThickness - Scalar, thickness of buffer in pixels.
%   bufferColor - String, 'white' or 'black'.
% Outputs:
%   imgData - The image data (possibly buffered), as a matrix.
%   originalDataType - String, the original data type of the image.

    [imgDataRaw, map, ~] = imread(imageFilepath);
    if ~isempty(map) 
        rgbImageOrig = ind2rgb(imgDataRaw, map);
    elseif size(imgDataRaw, 3) == 1 
        rgbImageOrig = repmat(imgDataRaw, [1, 1, 3]); 
    elseif size(imgDataRaw,3) == 3 
        rgbImageOrig = imgDataRaw;
    else
        error('Image format not supported. Must be indexed, grayscale, or RGB.');
    end
    
    originalDataType = class(rgbImageOrig); 

    if addBuffer && bufferThickness > 0
        disp(['Adding a ', num2str(bufferThickness), ' pixel buffer with color: ', bufferColor]);
        originalHeight = size(rgbImageOrig, 1);
        originalWidth = size(rgbImageOrig, 2);
        numChannels = size(rgbImageOrig, 3);
        newHeight = originalHeight + 2 * bufferThickness;
        newWidth = originalWidth + 2 * bufferThickness;

        if strcmpi(bufferColor, 'black')
            bufferValue = 0;
        else 
            bufferValue = 1; 
            if ~isfloat(rgbImageOrig) 
                 bufferValue = intmax(originalDataType); 
            end
        end

        if isfloat(rgbImageOrig)
             bufferedImage = ones(newHeight, newWidth, numChannels, originalDataType) * bufferValue;
        else 
             bufferedImage = zeros(newHeight, newWidth, numChannels, originalDataType) + cast(bufferValue, originalDataType);
        end
        rowStart = bufferThickness + 1;
        rowEnd = rowStart + originalHeight - 1;
        colStart = bufferThickness + 1;
        colEnd = colStart + originalWidth - 1;
        bufferedImage(rowStart:rowEnd, colStart:colEnd, :) = rgbImageOrig;
        imgData = bufferedImage; 
        disp('Buffer added successfully.');
    else
        imgData = rgbImageOrig; 
        disp('Buffer not added (addBuffer is false or bufferThickness is 0).');
    end
end
