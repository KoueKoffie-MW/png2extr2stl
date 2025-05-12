function [simscapeExtrusionData, allFinalIntersectionStatuses] = generateSimscapePaths(manualObjectDefs, processedBoundaries, ...
                                                       finalBinaryMask, primaryBridgeMethod, ...
                                                       fallbackBridgeMethod1, fallbackBridgeMethod2, fallbackXMidRange, ...
                                                       figureHandleSimscapePath, downsamplingMethod, ...
                                                       curvatureAngleThresholdDegrees, reducepolyTolerance, ...
                                                       nthPointStep, nthPointKeepBuffer, ...
                                                       curvatureWindowSize, cumulativeAngleThresholdDegrees)
% generateSimscapePaths: Generates concatenated and downsampled path data for Simscape.
% Inputs:
%   manualObjectDefs - Cell array of structs defining objects and holes.
%   processedBoundaries - Cell array of preprocessed (simplified & smoothed), open boundary coordinates.
%   finalBinaryMask - The binary mask (for plotting context and Y-conversion).
%   ... (bridge and downsampling parameters) ...
%   figureHandleSimscapePath - Handle to the figure for plotting paths.
% Outputs:
%   simscapeExtrusionData - Cell array, each cell contains an Nx2 matrix for an object's path.
%   allFinalIntersectionStatuses - Logical array indicating if self-intersection was detected for each object.

    figure(figureHandleSimscapePath); % Activate the figure
    imshow(finalBinaryMask); 
    hold on;
    % Title will be updated per object

    simscapeExtrusionData = cell(1, length(manualObjectDefs)); 
    allFinalIntersectionStatuses = true(1, length(manualObjectDefs)); % Assume intersection initially

    for obj_def_idx = 1:length(manualObjectDefs)
        currentDef = manualObjectDefs{obj_def_idx};
        
        % --- Get Outer Boundary Data ---
        outer_boundary_data_img_coords = processedBoundaries{currentDef.outerBoundaryIndex}; 
        if isempty(outer_boundary_data_img_coords) || size(outer_boundary_data_img_coords,1) < 3 
             disp(['Object ', num2str(obj_def_idx), ' (Outer B{', num2str(currentDef.outerBoundaryIndex), '}): Skipped (processed outer boundary < 3 points or empty).']);
             simscapeExtrusionData{obj_def_idx} = []; 
             allFinalIntersectionStatuses(obj_def_idx) = true; 
             continue; 
        end
        outer_X_px = outer_boundary_data_img_coords(:,2);
        outer_Y_px_img = outer_boundary_data_img_coords(:,1);
        outer_Y_cart = size(finalBinaryMask, 1) - outer_Y_px_img + 1; 
        [outer_X_ccw, outer_Y_ccw] = force_orientation_custom(outer_X_px, outer_Y_cart, false); 
        outer_loop = [outer_X_ccw, outer_Y_ccw]; 

        % --- Get Hole Boundary Data ---
        hole_loops = {}; 
        valid_hole_indices = []; 
        for hole_original_idx_in_B = currentDef.holeBoundaryIndices
            hole_boundary_data_img_coords = processedBoundaries{hole_original_idx_in_B}; 
            if isempty(hole_boundary_data_img_coords) || size(hole_boundary_data_img_coords,1) < 3 
                disp(['Object ', num2str(obj_def_idx), ', Hole B{', num2str(hole_original_idx_in_B), '}: Skipped (processed hole boundary < 3 points or empty).']);
                continue; 
            end
            hole_X_px = hole_boundary_data_img_coords(:,2);
            hole_Y_px_img = hole_boundary_data_img_coords(:,1);
            hole_Y_cart = size(finalBinaryMask, 1) - hole_Y_px_img + 1; 
            [hole_X_cw, hole_Y_cw] = force_orientation_custom(hole_X_px, hole_Y_cart, true); 
            hole_loops{end+1} = [hole_X_cw, hole_Y_cw]; 
            valid_hole_indices(end+1) = hole_original_idx_in_B; 
        end

        % --- Attempt Bridge Concatenation with Fallback ---
        methodsToTry = {primaryBridgeMethod, fallbackBridgeMethod1, fallbackBridgeMethod2};
        methodsToTry = unique(methodsToTry, 'stable'); 
        
        concatenatedPathRaw = []; 
        finalIntersectionStatusThisObject = true; 
        plotData = {};
        plotMethodString = 'FAILED ALL METHODS';
        
        for method_idx = 1:length(methodsToTry)
            currentMethod = methodsToTry{method_idx};
            disp(['Object ', num2str(obj_def_idx), ': Attempting bridge concatenation (Method: ', currentMethod, ')...']);
            [currentPath, currentOuter1, currentOuter2, currentHoles] = ...
                create_concatenated_path(outer_loop, hole_loops, currentMethod, fallbackXMidRange);
            
            disp(['Object ', num2str(obj_def_idx), ': Self-intersection check (Method: ', currentMethod, ')...']);
            currentIntersectionStatus = check_self_intersection_custom(currentPath); 

            if ~currentIntersectionStatus
                disp(['Object ', num2str(obj_def_idx), ': Method ', currentMethod, ' SUCCEEDED.']);
                concatenatedPathRaw = currentPath;
                finalIntersectionStatusThisObject = false;
                plotData = {currentOuter1, currentOuter2, currentHoles};
                plotMethodString = currentMethod;
                break; 
            else
                warning('Object %d (Outer B{%d}, Holes B{%s}): Concatenated path (%s) SELF-INTERSECTS!', ...
                         obj_def_idx, currentDef.outerBoundaryIndex, mat2str(valid_hole_indices), currentMethod);
                 concatenatedPathRaw = currentPath; 
                 plotData = {currentOuter1, currentOuter2, currentHoles};
                 plotMethodString = [currentMethod, ' (FAILED)'];
            end
        end
        
        allFinalIntersectionStatuses(obj_def_idx) = finalIntersectionStatusThisObject;

        if finalIntersectionStatusThisObject 
             warning('Object %d (Outer B{%d}, Holes B{%s}): ALL bridge methods resulted in self-intersections! Using last attempt''s data.', ...
                         obj_def_idx, currentDef.outerBoundaryIndex, mat2str(valid_hole_indices));
        end

        % --- Clean the raw path (remove consecutive duplicates) ---
        if ~isempty(concatenatedPathRaw)
            concatenatedPathCleaned = remove_consecutive_duplicates(concatenatedPathRaw);
            fprintf('  After initial duplicate removal: points = %d (from %d)\n', size(concatenatedPathCleaned,1), size(concatenatedPathRaw,1)); 
        else
            concatenatedPathCleaned = []; 
        end

        % --- Apply Downsampling to the Cleaned, Concatenated Path ---
        concatenatedPathFinal = concatenatedPathCleaned; % Start with cleaned path
        if ~finalIntersectionStatusThisObject && ~isempty(concatenatedPathCleaned) % Only downsample if no intersection and path exists
            path_x_for_ds = concatenatedPathCleaned(:,1);
            path_y_for_ds = concatenatedPathCleaned(:,2);
            original_ds_count = size(path_x_for_ds,1);

            if strcmpi(downsamplingMethod, 'curvature')
                if curvatureAngleThresholdDegrees > 0 && length(path_x_for_ds) >= 3
                    fprintf('  Applying FINAL curvature downsampling (Threshold=%.1f deg)...\n', curvatureAngleThresholdDegrees); 
                    [path_x_for_ds, path_y_for_ds] = downsample_boundary_curvature(path_x_for_ds, path_y_for_ds, curvatureAngleThresholdDegrees);
                end
            elseif strcmpi(downsamplingMethod, 'reducepoly')
                if reducepolyTolerance > 0 && length(path_x_for_ds) >= 3
                    [path_x_for_ds, path_y_for_ds] = downsample_boundary_reducepoly(path_x_for_ds, path_y_for_ds, reducepolyTolerance);
                end
            elseif strcmpi(downsamplingMethod, 'nthPoint')
                 if nthPointStep > 1 && length(path_x_for_ds) > (2 * nthPointKeepBuffer)
                    [path_x_for_ds, path_y_for_ds] = downsample_boundary_nth_point(path_x_for_ds, path_y_for_ds, nthPointStep, nthPointKeepBuffer);
                 end
            elseif strcmpi(downsamplingMethod, 'windowedCurvature') 
                if cumulativeAngleThresholdDegrees > 0 && length(path_x_for_ds) >= 3 && mod(curvatureWindowSize, 2) == 1
                    [path_x_for_ds, path_y_for_ds] = downsample_boundary_windowed_curvature(path_x_for_ds, path_y_for_ds, curvatureWindowSize, cumulativeAngleThresholdDegrees);
                end
            end
            concatenatedPathFinal = [path_x_for_ds, path_y_for_ds];
            fprintf('  After FINAL downsampling (%s): points = %d (from %d)\n', downsamplingMethod, size(concatenatedPathFinal,1), original_ds_count);
        elseif finalIntersectionStatusThisObject
            disp('  Final downsampling skipped due to self-intersection.');
        end
        
        % --- Plot the final chosen path (RAW path before cleaning for visual debug of bridges) ---
        cla(figureHandleSimscapePath.CurrentAxes); 
        imshow(finalBinaryMask, 'Parent', figureHandleSimscapePath.CurrentAxes); 
        hold(figureHandleSimscapePath.CurrentAxes, 'on');

        plotLineStyle = M_IIF(finalIntersectionStatusThisObject, 'r--', 'r:'); 
        imgHeight = size(finalBinaryMask, 1);
        if ~isempty(concatenatedPathRaw) 
            concatenatedPathPlotY = imgHeight - concatenatedPathRaw(:,2) + 1; 
            plot(figureHandleSimscapePath.CurrentAxes, concatenatedPathRaw(:,1), concatenatedPathPlotY, plotLineStyle, 'LineWidth', 1.5); 
            if ~isempty(plotData)
                outer_p1 = plotData{1};
                outer_p2 = plotData{2};
                holes_p = plotData{3};
                plot(figureHandleSimscapePath.CurrentAxes, outer_p1(:,1), imgHeight - outer_p1(:,2) + 1, 'g-', 'LineWidth', 1); 
                plot(figureHandleSimscapePath.CurrentAxes, outer_p2(:,1), imgHeight - outer_p2(:,2) + 1, 'g-', 'LineWidth', 1);
                for h_idx = 1:length(holes_p)
                     plot(figureHandleSimscapePath.CurrentAxes, holes_p{h_idx}(:,1), imgHeight - holes_p{h_idx}(:,2) + 1, 'm-', 'LineWidth', 1); 
                end
            end
            plot(figureHandleSimscapePath.CurrentAxes, concatenatedPathRaw(1,1), concatenatedPathPlotY(1), 'go', 'MarkerFaceColor', 'g'); 
            plot(figureHandleSimscapePath.CurrentAxes, concatenatedPathRaw(end,1), concatenatedPathPlotY(end), 'rs', 'MarkerFaceColor', 'r'); 
        end

        if finalIntersectionStatusThisObject
             title(figureHandleSimscapePath.CurrentAxes, {'Simscape Extrusion Path (Concatenated with Bridges)'; sprintf('Object %d - WARNING: SELF-INTERSECTION DETECTED (Method: %s)', obj_def_idx, plotMethodString)});
        else
             title(figureHandleSimscapePath.CurrentAxes, {'Simscape Extrusion Path (Concatenated with Bridges)'; sprintf('Object %d - OK (Method: %s, Downsampled: %s)', obj_def_idx, plotMethodString, downsamplingMethod)});
        end
        drawnow; 

        simscapeExtrusionData{obj_def_idx} = concatenatedPathFinal; 
        disp(['Object ', num2str(obj_def_idx), ' (Outer B{', num2str(currentDef.outerBoundaryIndex), '}) processed for Simscape data. Final points: ', num2str(size(concatenatedPathFinal,1))]); 
    end
    
    figure(figureHandleSimscapePath); 
    hold off; 
end
