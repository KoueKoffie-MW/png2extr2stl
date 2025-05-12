function simscapeExtrusionData = generateSimscapeDataAndStls(manualObjectDefs, processedBoundaries, ...
                                                       finalBinaryMask, primaryBridgeMethod, ...
                                                       fallbackBridgeMethod1, fallbackBridgeMethod2, fallbackXMidRange, ...
                                                       saveIndividualStlFiles, outputStlFileBaseName, extrusionDistance, stlFileFormat, ...
                                                       polyshapeSimplifyForSTL, polyshapeKeepCollinearForSTL, figureHandleSimscapePath)
% generateSimscapeDataAndStls: Generates Simscape data and optional STLs.
% ... (Inputs as in main script) ...
% Output:
%   simscapeExtrusionData - Cell array of concatenated paths.

    figure(figureHandleSimscapePath); % Activate the figure
    imshow(finalBinaryMask); 
    hold on;
    % Title will be updated per object

    simscapeExtrusionData = cell(1, length(manualObjectDefs)); 

    for obj_def_idx = 1:length(manualObjectDefs)
        currentDef = manualObjectDefs{obj_def_idx};
        
        % --- Get Outer Boundary Data ---
        outer_boundary_data_img_coords = processedBoundaries{currentDef.outerBoundaryIndex}; 
        if isempty(outer_boundary_data_img_coords) || size(outer_boundary_data_img_coords,1) < 3 
             disp(['Object ', num2str(obj_def_idx), ' (Outer B{', num2str(currentDef.outerBoundaryIndex), '}): Skipped (processed outer boundary < 3 points or empty).']);
             simscapeExtrusionData{obj_def_idx} = []; 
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
        finalIntersectionStatus = true; 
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
                finalIntersectionStatus = false;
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
        
        if finalIntersectionStatus 
             warning('Object %d (Outer B{%d}, Holes B{%s}): ALL bridge methods resulted in self-intersections! Using last attempt''s data.', ...
                         obj_def_idx, currentDef.outerBoundaryIndex, mat2str(valid_hole_indices));
        end

        % --- Clean the final path (remove consecutive duplicates) ---
        if ~isempty(concatenatedPathRaw)
            concatenatedPathFinal = remove_consecutive_duplicates(concatenatedPathRaw);
            fprintf('  After duplicate removal: points = %d (from %d)\n', size(concatenatedPathFinal,1), size(concatenatedPathRaw,1)); 
        else
            concatenatedPathFinal = []; 
        end

        % --- Plot the final chosen path (RAW path before cleaning for visual debug) ---
        figure(figureHandleSimscapePath); 
        plotLineStyle = M_IIF(finalIntersectionStatus, 'r--', 'r:'); 
        imgHeight = size(finalBinaryMask, 1);
        if ~isempty(concatenatedPathRaw) % Plot only if there is data
            concatenatedPathPlotY = imgHeight - concatenatedPathRaw(:,2) + 1; 
            plot(concatenatedPathRaw(:,1), concatenatedPathPlotY, plotLineStyle, 'LineWidth', 1.5); 
            if ~isempty(plotData)
                outer_p1 = plotData{1};
                outer_p2 = plotData{2};
                holes_p = plotData{3};
                plot(outer_p1(:,1), imgHeight - outer_p1(:,2) + 1, 'g-', 'LineWidth', 1); 
                plot(outer_p2(:,1), imgHeight - outer_p2(:,2) + 1, 'g-', 'LineWidth', 1);
                for h_idx = 1:length(holes_p)
                     plot(holes_p{h_idx}(:,1), imgHeight - holes_p{h_idx}(:,2) + 1, 'm-', 'LineWidth', 1); 
                end
            end
            plot(concatenatedPathRaw(1,1), concatenatedPathPlotY(1), 'go', 'MarkerFaceColor', 'g'); 
            plot(concatenatedPathRaw(end,1), concatenatedPathPlotY(end), 'rs', 'MarkerFaceColor', 'r'); 
        end

        if finalIntersectionStatus
             title(figureHandleSimscapePath.CurrentAxes, {'Simscape Extrusion Path (Concatenated with Bridges)'; sprintf('Object %d - WARNING: SELF-INTERSECTION DETECTED (Method: %s)', obj_def_idx, plotMethodString)});
        else
             title(figureHandleSimscapePath.CurrentAxes, {'Simscape Extrusion Path (Concatenated with Bridges)'; sprintf('Object %d - OK (Method: %s)', obj_def_idx, plotMethodString)});
        end

        % Store the final CLEANED concatenated matrix for this object
        simscapeExtrusionData{obj_def_idx} = concatenatedPathFinal; 
        disp(['Object ', num2str(obj_def_idx), ' (Outer B{', num2str(currentDef.outerBoundaryIndex), '}) processed for Simscape data. Final unique points: ', num2str(size(concatenatedPathFinal,1))]); 
    
        % --- START: STL Generation for this object ---
        if saveIndividualStlFiles && ~isempty(concatenatedPathFinal) && ~finalIntersectionStatus 
            disp(['  Attempting STL generation for Object ', num2str(obj_def_idx), '...']);
            pathForStl = concatenatedPathFinal; 
            if any(~isfinite(pathForStl(:)))
                warning('  STL Gen Obj %d: pathForStl contains NaN or Inf values BEFORE polyshape for STL. STL not saved.', obj_def_idx);
                save('problematic_path_for_stl.mat', 'pathForStl', 'obj_def_idx', 'currentDef');
                warning('  Problematic pathForStl for Object %d saved to problematic_path_for_stl.mat for debugging.', obj_def_idx);
                continue; 
            end
            if size(pathForStl,1) < 3
                 warning('  STL Gen Obj %d: pathForStl has < 3 points. STL not saved.', obj_def_idx);
                 continue;
            end
            try
                pgon_for_stl = polyshape(pathForStl(:,1), pathForStl(:,2), ...
                                        'Simplify', polyshapeSimplifyForSTL, ...
                                        'KeepCollinearPoints', polyshapeKeepCollinearForSTL);
                if isempty(pgon_for_stl.Vertices) || any(~isfinite(pgon_for_stl.Vertices(:)))
                    warning('  STL Gen Obj %d: Polyshape for STL resulted in empty or non-finite vertices. STL not saved.', obj_def_idx);
                    save('problematic_pgon_for_stl.mat', 'pathForStl', 'pgon_for_stl', 'obj_def_idx', 'currentDef');
                    warning('  Input path and problematic pgon_for_stl for Object %d saved to problematic_pgon_for_stl.mat for debugging.', obj_def_idx);
                    continue;
                end
                if pgon_for_stl.NumRegions > 0
                    pgon_3D_vertices = pgon_for_stl.Vertices;
                    numPgon3DVertices = size(pgon_3D_vertices, 1);
                    TR_stl = triangulation(pgon_for_stl);
                    top_bottom_stl_faces_local = TR_stl.ConnectivityList;
                    if isempty(top_bottom_stl_faces_local)
                        warning('  STL Gen Obj %d: Triangulation of polyshape for STL failed. STL not saved.', obj_def_idx);
                        continue; 
                    end
                    obj_bottom_verts = [pgon_3D_vertices, zeros(numPgon3DVertices, 1)];
                    obj_top_verts    = [pgon_3D_vertices, ones(numPgon3DVertices, 1) * extrusionDistance];
                    current_obj_all_3D_verts = [obj_bottom_verts; obj_top_verts];
                    faces_bottom_stl = top_bottom_stl_faces_local(:,[1 3 2]); 
                    faces_top_stl    = top_bottom_stl_faces_local + numPgon3DVertices;
                    current_obj_all_3D_faces = [faces_bottom_stl; faces_top_stl];
                    for loop_s_idx = 1:pgon_for_stl.NumBoundaries 
                        [loop_X_s, loop_Y_s] = boundary(pgon_for_stl, loop_s_idx);
                        loop_pts_2D_s = [loop_X_s, loop_Y_s];
                        if size(loop_pts_2D_s,1) > 1 && ~isequal(loop_pts_2D_s(1,:), loop_pts_2D_s(end,:))
                            loop_pts_2D_s = [loop_pts_2D_s; loop_pts_2D_s(1,:)];
                        end
                        num_loop_pts_s = size(loop_pts_2D_s, 1);
                        if num_loop_pts_s <= 3, continue; end 
                        F_sides_loop_s = [];
                        for pt_s_idx = 1:(num_loop_pts_s - 1) 
                            [lia_curr, locb_curr] = ismember(loop_pts_2D_s(pt_s_idx,:), pgon_3D_vertices, 'rows');
                            [lia_next, locb_next] = ismember(loop_pts_2D_s(pt_s_idx+1,:), pgon_3D_vertices, 'rows');
                            if lia_curr && lia_next
                                b1_s = locb_curr;
                                b2_s = locb_next;
                                t1_s = locb_curr + numPgon3DVertices;
                                t2_s = locb_next + numPgon3DVertices;
                                if loop_s_idx <= pgon_for_stl.NumSolidRegions 
                                    F_sides_loop_s = [F_sides_loop_s; b1_s, b2_s, t1_s; b2_s, t2_s, t1_s];
                                else 
                                    F_sides_loop_s = [F_sides_loop_s; b1_s, t1_s, b2_s; b2_s, t1_s, t2_s];
                                end
                            else
                                warning('  STL Gen Obj %d, Loop %d: Could not map all side wall points to polyshape vertices.', obj_def_idx, loop_s_idx);
                            end
                        end
                        current_obj_all_3D_faces = [current_obj_all_3D_faces; F_sides_loop_s];
                    end
                    stl_filename = [outputStlFileBaseName, num2str(obj_def_idx), '.stl'];
                    disp(['  Writing STL file: ', stl_filename]);
                    stlwrite(triangulation(current_obj_all_3D_faces, current_obj_all_3D_verts), stl_filename, stlFileFormat);
                    disp(['  STL for Object ', num2str(obj_def_idx), ' saved.']);
                else
                    warning('  STL Gen Obj %d: Polyshape created from concatenated path has no regions. STL not saved.', obj_def_idx);
                end
            catch ME_stl
                warning('  STL Gen Obj %d: Error during STL generation: %s. STL not saved.', obj_def_idx, ME_stl.message);
                 if strcmp(ME_stl.identifier, 'MATLAB:triangulation:NonFiniteInputPtsErrId') || contains(ME_stl.message, 'finite values')
                    if exist('problematic_path_for_stl.mat', 'file')
                        warning('  A previous problematic_path_for_stl.mat exists. It will be overwritten if this is the first error in this run.');
                    end
                    save('problematic_path_for_stl.mat', 'pathForStl', 'obj_def_idx', 'currentDef', 'ME_stl');
                    warning('  Problematic pathForStl for Object %d (which caused NaN/Inf in polyshape) saved to problematic_path_for_stl.mat for debugging.', obj_def_idx);
                 end
            end
        elseif saveIndividualStlFiles && finalIntersectionStatus
            warning('  STL Gen Obj %d: Skipped due to detected self-intersection in concatenated path.', obj_def_idx);
        elseif saveIndividualStlFiles && isempty(concatenatedPathFinal)
             warning('  STL Gen Obj %d: Skipped because concatenated path is empty.', obj_def_idx);
        end
    end
    
    figure(figureHandleSimscapePath); 
    hold off; 
end
