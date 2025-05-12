% Main script for PNG to Simscape Extrusion Data and Individual STLs
% Date: 2025-05-09
% Description: This script processes a PNG image, allows the user to define
% objects and holes, and then generates data for Simscape
% Multibody's "Extruded Solid" block (WIP: , as well as optional individual
% STL files.)

clear;
clc;
close all;

% --- Configuration ---
imageFilepath = 'MATLAB.png'; % Replace with your image path
outputMatFilepath = 'MATLAB_extrusion_data_final_v8.mat'; % Desired .mat filename for Simscape data

% STL Output Settings
saveIndividualStlFiles = false; % Set to true to save individual STL files
outputStlFileBaseName = 'MATLAB_object_v8_'; % Base name for STL files, e.g., 'object_' -> object_1.stl
extrusionDistance = 10; % Extrusion height for STL (e.g., in mm)
stlFileFormat = 'text'; % 'binary' or 'text' for STL file
resamplePathForSTL = true; % Set to true to resample the path before STL generation
minSegmentLengthToleranceSTL = 0.1; % Minimum segment length for resampling, avoids too many points.

% Buffer Settings
addBuffer = true; % Set to true to add a buffer, false to skip
bufferThickness = 10; % Thickness of the buffer in pixels
bufferColor = 'black'; % 'white' or 'black'

% Threshold for defining "black" (0-1 scale after normalization)
colorBlackThreshold = 0.05; 
smoothingWindowSize = 7; % Window size for smoothdata (e.g., 3, 5, 7).

% Downsampling Settings
downsamplingMethod = 'windowedCurvature'; % Choose: 'curvature', 'reducepoly', 'nthPoint', 'windowedCurvature', 'none'
curvatureAngleThresholdDegrees = 1.05; % Used if downsamplingMethod = 'curvature'.
reducepolyTolerance = 0.00005; % Used if downsamplingMethod = 'reducepoly'.
nthPointStep = 2;          % Used if downsamplingMethod = 'nthPoint'.
nthPointKeepBuffer = 10;   % Used if downsamplingMethod = 'nthPoint'.
curvatureWindowSize = 5;  % Used if downsamplingMethod = 'windowedCurvature'. Must be odd.
cumulativeAngleThresholdDegrees = 4; % Used if downsamplingMethod = 'windowedCurvature'.

% Bridge Logic Settings
primaryBridgeMethod = 'minAvgDist'; % 'minAvgDist', 'minY', 'xMid'
fallbackBridgeMethod1 = 'minY';     % 'minAvgDist', 'minY', 'xMid'
fallbackBridgeMethod2 = 'xMid';     % 'minAvgDist', 'minY', 'xMid'
fallbackXMidRange = 0.1; % Percentage of X-width around midpoint to search for lowest Y point

% Polyshape settings (used for STL generation)
polyshapeSimplifyForSTL = true; 
polyshapeKeepCollinearForSTL = false;

% --- Main Script Logic ---
try
    % --- Step 1: Load Image and Apply Buffer ---
    [imgData, ~] = loadImageAndApplyBuffer(imageFilepath, addBuffer, bufferThickness, bufferColor);

    % --- Step 2: Create Binary Mask ---
    finalBinaryMask = createFinalBinaryMask(imgData, colorBlackThreshold);

    % --- Step 3: Find and Preprocess Boundaries ---
    if ~license('test', 'image_toolbox') && ~license('test','Image_Toolbox') % Check for both casing
        error('Image Processing Toolbox (for bwboundaries) is required and not found.');
    end
    [B_raw, ~, ~, ~] = bwboundaries(finalBinaryMask, 8, 'holes');
    
    processedBoundaries = preprocessAllBoundaries(B_raw, smoothingWindowSize);

    % --- Step 4: Display Initial Boundaries for User Selection ---
    figureHandleOriginal = figure;
    displayInitialBoundaries(figureHandleOriginal, finalBinaryMask, processedBoundaries, B_raw);
    
    % --- Step 5: Get Manual Object Definitions from User ---
    manualObjectDefs = getManualObjectDefinitions(length(B_raw));
    if isempty(manualObjectDefs)
        disp('No objects defined. Exiting script.');
        if exist('figureHandleOriginal', 'var') && ishandle(figureHandleOriginal), close(figureHandleOriginal); end
        return;
    end

    % --- Step 6a: Generate Simscape Path Data ---
    figureHandleSimscapePath = figure; % Create figure for plotting final paths
    [simscapeExtrusionData, allFinalIntersectionStatuses] = generateSimscapePaths(manualObjectDefs, processedBoundaries, ...
                                                       finalBinaryMask, primaryBridgeMethod, ...
                                                       fallbackBridgeMethod1, fallbackBridgeMethod2, fallbackXMidRange, ...
                                                       figureHandleSimscapePath, downsamplingMethod, ... 
                                                       curvatureAngleThresholdDegrees, reducepolyTolerance, ...
                                                       nthPointStep, nthPointKeepBuffer, ...
                                                       curvatureWindowSize, cumulativeAngleThresholdDegrees);
    
    % --- Step 6b: Generate Individual STL Files (if requested) ---
    if saveIndividualStlFiles
        % *** MODIFIED CALL: Added processedBoundaries and finalBinaryMask ***
        generateStlFilesFromPaths(simscapeExtrusionData, allFinalIntersectionStatuses, manualObjectDefs, ...
                                 outputStlFileBaseName, extrusionDistance, stlFileFormat, ...
                                 polyshapeSimplifyForSTL, polyshapeKeepCollinearForSTL, ...
                                 processedBoundaries, finalBinaryMask, ... % Added these two
                                 resamplePathForSTL, minSegmentLengthToleranceSTL); 
    end
                                                       
    % --- Step 7: Output Simscape Data ---
    disp('--- Simscape Extrusion Data ---');
    disp('Variable ''simscapeExtrusionData'' contains the boundary data.');
    disp('Each cell corresponds to an object defined manually.');
    disp('Within each cell is a single [X Y] matrix representing a continuous path');
    disp('using bridges to connect holes. Consecutive duplicates REMOVED and path DOWNSAMPLED.');
    disp('WARNINGS may indicate self-intersections.');
    disp('Coordinates are Cartesian (Y-up).');
    
    try
        save(outputMatFilepath, 'simscapeExtrusionData');
        disp(['Simscape extrusion data saved to: ', outputMatFilepath]);
    catch ME_save
        warning('Could not save Simscape data to MAT file: %s', ME_save.message);
    end
    
    disp('--- Script Finished ---');

catch ME
    fprintf(2, 'An error occurred:\n%s\n', ME.message);
    fprintf(2, 'Error ID: %s\n', ME.identifier);
    if isfield(ME, 'stack') && ~isempty(ME.stack)
        disp('Stack trace:');
        for s_idx = 1:length(ME.stack)
            fprintf(2, '  File: %s, Name: %s, Line: %d\n', ME.stack(s_idx).file, ME.stack(s_idx).name, ME.stack(s_idx).line);
        end
    end
    % Close figures if they exist on error
    if exist('figureHandleOriginal', 'var') && ishandle(figureHandleOriginal), close(figureHandleOriginal); end
    if exist('figureHandleSimscapePath', 'var') && ishandle(figureHandleSimscapePath), close(figureHandleSimscapePath); end
end
