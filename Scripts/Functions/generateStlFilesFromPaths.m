function generateStlFilesFromPaths(simscapeExtrusionData, allFinalIntersectionStatuses, manualObjectDefs, ...
                                 outputStlFileBaseName, extrusionDistance, stlFileFormat, ... 
                                 polyshapeSimplifyForSTL, polyshapeKeepCollinearForSTL, ...
                                 processedBoundaries, finalBinaryMask, resamplePathForSTL, minSegmentLengthToleranceSTL)
% generateStlFilesFromPaths: Generates individual 2D surface or extruded STL files from path data.
% Uses cell array input for polyshape for STL generation.
% Inputs:
%   simscapeExtrusionData - Cell array of Nx2 path matrices (for Simscape).
%   allFinalIntersectionStatuses - Logical array indicating self-intersection for each Simscape path.
%   manualObjectDefs - Cell array of structs defining objects (for context in warnings).
%   outputStlFileBaseName - Base name for STL files.
%   extrusionDistance - Extrusion height (used if > 0 for 3D, ignored for 2D surface).
%   stlFileFormat - 'binary' or 'text'.
%   polyshapeSimplifyForSTL, polyshapeKeepCollinearForSTL - Polyshape options.
%   processedBoundaries - Cell array of preprocessed (simplified, smoothed, downsampled individually) OPEN boundaries.
%   finalBinaryMask - The binary mask (for Y-coordinate conversion).
%   resamplePathForSTL - Logical, whether to resample the individual boundaries before polyshape for STL.
%   minSegmentLengthToleranceSTL - Minimum segment length for resampling.
% Outputs:
%   None (saves files directly).

    % Assertion for resamplePathForSTL type 
    assert(islogical(resamplePathForSTL) && isscalar(resamplePathForSTL), ...
        'Input ''resamplePathForSTL'' must be a logical scalar (true or false). Check its definition in the main script.');

    if isempty(simscapeExtrusionData) 
        disp('No Simscape data provided; STL generation will also be skipped.');
        return;
    end

    if extrusionDistance > 0
        disp('--- 3D Extruded STL File Generation ---');
    else
        disp('--- 2D Surface STL File Generation ---');
    end


    for obj_def_idx = 1:length(manualObjectDefs) 
        currentDef = manualObjectDefs{obj_def_idx};
        
        finalIntersectionStatus = allFinalIntersectionStatuses(obj_def_idx); 

        if ~isempty(simscapeExtrusionData{obj_def_idx}) && ~finalIntersectionStatus 
            concatenatedPathFinal = simscapeExtrusionData{obj_def_idx}; 
            disp(['  Attempting STL generation for Object ', num2str(obj_def_idx), ' using separate boundaries for polyshape...']);

            % --- Prepare boundaries for polyshape (cell array input) ---
            polyShapeInputX_stl = {};
            polyShapeInputY_stl = {};

            % Outer boundary
            outer_boundary_data_img_coords = processedBoundaries{currentDef.outerBoundaryIndex}; 
            if isempty(outer_boundary_data_img_coords) || size(outer_boundary_data_img_coords,1) < 3 
                 warning('  STL Gen Obj %d: Outer boundary B{%d} has < 3 points or is empty after preprocessing. STL not saved.', obj_def_idx, currentDef.outerBoundaryIndex);
                 continue; 
            end
            outer_X_px_current = outer_boundary_data_img_coords(:,2);
            outer_Y_px_current = outer_boundary_data_img_coords(:,1);
            
            % Resample if requested
            if resamplePathForSTL && size(outer_X_px_current, 1) >= 2
                fprintf('    Resampling outer boundary for STL (Object %d). Original points: %d.\n', obj_def_idx, size(outer_X_px_current,1));
                target_spacing_outer = calculate_target_spacing([outer_X_px_current, outer_Y_px_current], minSegmentLengthToleranceSTL);
                
                % *** MODIFIED: Handle single output from resample_path_by_target_length ***
                resampled_outer_path = resample_path_by_target_length([outer_X_px_current, outer_Y_px_current], target_spacing_outer);
                outer_X_px_current = resampled_outer_path(:,1);
                outer_Y_px_current = resampled_outer_path(:,2);
                % *** END MODIFICATION ***

                fprintf('    Outer boundary for STL after resampling: %d points.\n', size(outer_X_px_current,1));
                if size(outer_X_px_current,1) < 3
                     warning('  STL Gen Obj %d: Outer boundary B{%d} has < 3 points after resampling. STL not saved.', obj_def_idx, currentDef.outerBoundaryIndex);
                     continue;
                end
            end

            outer_Y_cart = size(finalBinaryMask, 1) - outer_Y_px_current + 1; 
            [outer_X_oriented_cart, outer_Y_oriented_cart] = force_orientation_custom(outer_X_px_current, outer_Y_cart, false); % CCW
            polyShapeInputX_stl{end+1} = outer_X_oriented_cart;
            polyShapeInputY_stl{end+1} = outer_Y_oriented_cart;

            % Hole boundaries
            for hole_original_idx_in_B = currentDef.holeBoundaryIndices
                hole_boundary_data_img_coords = processedBoundaries{hole_original_idx_in_B}; 
                if isempty(hole_boundary_data_img_coords) || size(hole_boundary_data_img_coords,1) < 3 
                    warning('  STL Gen Obj %d, Hole B{%d}: Skipped (processed hole boundary < 3 points or empty).', obj_def_idx, hole_original_idx_in_B);
                    continue; 
                end
                hole_X_px_current = hole_boundary_data_img_coords(:,2);
                hole_Y_px_current = hole_boundary_data_img_coords(:,1);

                % Resample if requested
                if resamplePathForSTL && size(hole_X_px_current, 1) >= 2
                    fprintf('    Resampling hole boundary B{%d} for STL (Object %d). Original points: %d.\n', hole_original_idx_in_B, obj_def_idx, size(hole_X_px_current,1));
                    target_spacing_hole = calculate_target_spacing([hole_X_px_current, hole_Y_px_current], minSegmentLengthToleranceSTL);
                    
                    % *** MODIFIED: Handle single output from resample_path_by_target_length ***
                    resampled_hole_path = resample_path_by_target_length([hole_X_px_current, hole_Y_px_current], target_spacing_hole);
                    hole_X_px_current = resampled_hole_path(:,1);
                    hole_Y_px_current = resampled_hole_path(:,2);
                    % *** END MODIFICATION ***

                    fprintf('    Hole boundary B{%d} for STL after resampling: %d points.\n', hole_original_idx_in_B, size(hole_X_px_current,1));
                     if size(hole_X_px_current,1) < 3
                        warning('  STL Gen Obj %d, Hole B{%d}: Has < 3 points after resampling. Skipping this hole for STL.', obj_def_idx, hole_original_idx_in_B);
                        continue;
                     end
                end

                hole_Y_cart = size(finalBinaryMask, 1) - hole_Y_px_current + 1; 
                [hole_X_oriented_cart, hole_Y_oriented_cart] = force_orientation_custom(hole_X_px_current, hole_Y_cart, true); % CW
                polyShapeInputX_stl{end+1} = hole_X_oriented_cart;
                polyShapeInputY_stl{end+1} = hole_Y_oriented_cart;
            end
            % --- End boundary preparation for polyshape ---

            if isempty(polyShapeInputX_stl) % Check if outer boundary was valid
                warning('  STL Gen Obj %d: No valid outer boundary for polyshape. STL not saved.', obj_def_idx);
                continue;
            end
                
            try 
                assert(islogical(polyshapeSimplifyForSTL) && isscalar(polyshapeSimplifyForSTL), ...
                    'polyshapeSimplifyForSTL must be a logical scalar.');
                assert(islogical(polyshapeKeepCollinearForSTL) && isscalar(polyshapeKeepCollinearForSTL), ...
                    'polyshapeKeepCollinearForSTL must be a logical scalar.');

                pgon_for_stl = polyshape(polyShapeInputX_stl, polyShapeInputY_stl, ...
                                        'Simplify', polyshapeSimplifyForSTL, ...
                                        'KeepCollinearPoints', polyshapeKeepCollinearForSTL);

                if isempty(pgon_for_stl.Vertices) || any(~isfinite(pgon_for_stl.Vertices(:)))
                    warning('  STL Gen Obj %d: Polyshape for STL resulted in empty or non-finite vertices. STL not saved.', obj_def_idx);
                    
                    fh_debug_ps = figure;
                    plot(polyShapeInputX_stl{1}, polyShapeInputY_stl{1}, 'b-o', 'DisplayName', 'Input Outer Boundary'); 
                    hold on;
                    for h_debug_idx = 2:length(polyShapeInputX_stl)
                        plot(polyShapeInputX_stl{h_debug_idx}, polyShapeInputY_stl{h_debug_idx}, 'c-o', 'DisplayName', sprintf('Input Hole %d', h_debug_idx-1)); 
                    end
                    if ~isempty(pgon_for_stl.Vertices) && any(isfinite(pgon_for_stl.Vertices(:))) 
                        plot(pgon_for_stl.Vertices(:,1), pgon_for_stl.Vertices(:,2), 'r.-.', 'DisplayName', 'pgon_for_stl.Vertices (problematic)');
                    elseif isempty(pgon_for_stl.Vertices)
                         text(mean(polyShapeInputX_stl{1}), mean(polyShapeInputY_stl{1}), 'pgon_for_stl.Vertices is EMPTY', 'Color', 'red', 'FontSize',12);
                    else
                         text(mean(polyShapeInputX_stl{1}), mean(polyShapeInputY_stl{1}), 'pgon_for_stl.Vertices contains ONLY NaN/Inf', 'Color', 'red', 'FontSize',12);
                    end
                    axis equal;
                    title(sprintf('Debug: Polyshape Input vs Output for Object %d', obj_def_idx));
                    legend show;
                    hold off;
                    disp(['  DEBUG PLOT created for problematic polyshape of Object ', num2str(obj_def_idx)]);

                    problematic_data.polyShapeInputX_stl = polyShapeInputX_stl;
                    problematic_data.polyShapeInputY_stl = polyShapeInputY_stl;
                    problematic_data.pgon_for_stl = pgon_for_stl; 
                    problematic_data.obj_def_idx = obj_def_idx;
                    problematic_data.currentDef = currentDef;
                    save('problematic_pgon_for_stl.mat', 'problematic_data');
                    warning('  Input boundaries and problematic pgon_for_stl for Object %d saved to problematic_pgon_for_stl.mat for debugging.', obj_def_idx);
                    continue;
                end

                if pgon_for_stl.NumRegions > 0
                    pgon_2D_vertices = pgon_for_stl.Vertices; 
                    TR_stl = triangulation(pgon_for_stl);
                    surface_faces = TR_stl.ConnectivityList; 

                    if isempty(surface_faces)
                        warning('  STL Gen Obj %d: Triangulation of polyshape for STL failed (no faces). STL not saved.', obj_def_idx);
                        continue; 
                    end
                    
                    if extrusionDistance > 0 
                        numPgonVertices = size(pgon_2D_vertices, 1);
                        obj_bottom_verts = [pgon_2D_vertices, zeros(numPgonVertices, 1)];
                        obj_top_verts    = [pgon_2D_vertices, ones(numPgonVertices, 1) * extrusionDistance];
                        current_obj_all_3D_verts = [obj_bottom_verts; obj_top_verts];
                        
                        faces_bottom_stl = surface_faces(:,[1 3 2]); 
                        faces_top_stl    = surface_faces + numPgonVertices;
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
                                [lia_curr, locb_curr] = ismember(loop_pts_2D_s(pt_s_idx,:), pgon_2D_vertices, 'rows');
                                [lia_next, locb_next] = ismember(loop_pts_2D_s(pt_s_idx+1,:), pgon_2D_vertices, 'rows');
                                if lia_curr && lia_next
                                    b1_s = locb_curr;
                                    b2_s = locb_next;
                                    t1_s = locb_curr + numPgonVertices;
                                    t2_s = locb_next + numPgonVertices;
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
                        tri_to_write = triangulation(current_obj_all_3D_faces, current_obj_all_3D_verts);
                        disp(['  Writing 3D Extruded STL file: ', stl_filename]);
                    else 
                        stl_filename = [outputStlFileBaseName, num2str(obj_def_idx), '_2D_surface.stl'];
                        tri_to_write = triangulation(surface_faces, pgon_2D_vertices); 
                        disp(['  Writing 2D Surface STL file: ', stl_filename]);
                    end
                                        
                    stlwrite(tri_to_write, stl_filename, stlFileFormat);
                    disp(['  STL for Object ', num2str(obj_def_idx), ' saved.']);

                else
                    warning('  STL Gen Obj %d: Polyshape created from input boundaries has no regions. STL not saved.', obj_def_idx);
                end
            catch ME_stl
                warning('  STL Gen Obj %d: Error during STL generation: %s. STL not saved.', obj_def_idx, ME_stl.message);
                 if strcmp(ME_stl.identifier, 'MATLAB:triangulation:NonFiniteInputPtsErrId') || contains(ME_stl.message, 'finite values') || contains(ME_stl.message, 'Parameter name must be') || strcmp(ME_stl.identifier, 'MATLAB:invalidConversion')
                    problematic_data.polyShapeInputX_stl = polyShapeInputX_stl; % Save the input to polyshape
                    problematic_data.polyShapeInputY_stl = polyShapeInputY_stl;
                    problematic_data.obj_def_idx = obj_def_idx;
                    problematic_data.currentDef = currentDef;
                    problematic_data.ME_stl = ME_stl;
                    problematic_data.polyshapeSimplifyForSTL = polyshapeSimplifyForSTL;
                    problematic_data.polyshapeKeepCollinearForSTL = polyshapeKeepCollinearForSTL;
                    save('problematic_path_for_stl.mat', 'problematic_data');
                    warning('  Problematic input boundaries for Object %d (which caused error in polyshape/triangulation) saved to problematic_path_for_stl.mat for debugging.', obj_def_idx);
                 end
            end % This is the end of the try-catch block for STL generation
        
        elseif saveIndividualStlFiles && finalIntersectionStatus 
            warning('  STL Gen Obj %d: Skipped due to detected self-intersection in the Simscape concatenated path.', obj_def_idx);
        elseif saveIndividualStlFiles && isempty(concatenatedPathFinal)
             warning('  STL Gen Obj %d: Skipped because Simscape path is empty.', obj_def_idx);
        end % This is the end of the main if-elseif-elseif block for STL generation decision
    
    end % This is the end of the "for obj_def_idx" loop
end % This is the end of the function
