function processedBoundaries = preprocessAllBoundaries(B_raw, smoothingWindowSize)
% preprocessAllBoundaries: Performs initial simplification and smoothing on raw boundaries.
% Downsampling is handled later on the concatenated path.
% Inputs:
%   B_raw - Cell array of raw boundaries from bwboundaries.
%   smoothingWindowSize - Window size for smoothdata.
% Output:
%   processedBoundaries - Cell array of simplified and smoothed, open boundaries.

    processedBoundaries = cell(size(B_raw));
    if isempty(B_raw)
        return;
    end
    
    disp('--- Boundary Preprocessing (Simplify & Smooth Only) ---');
    for k = 1:length(B_raw)
        boundary_px_orig = B_raw{k}; 
        if ~isempty(boundary_px_orig) && size(boundary_px_orig,1) > 0
            fprintf('Boundary %d: Initial points = %d\n', k, size(boundary_px_orig,1)); 
            
            % Step 1: Simplify (remove consecutive duplicates)
            [simple_x_px, simple_y_px_img] = simplify_boundary_custom(boundary_px_orig(:,2), boundary_px_orig(:,1));
            fprintf('  After simplify_custom: points = %d\n', length(simple_x_px)); 
            
            % Step 2: Smooth the simplified boundary (Forward-Backward)
            if length(simple_x_px) > smoothingWindowSize 
                [smoothed_x_px, smoothed_y_px_img] = smooth_boundary_fwd_bwd_custom(simple_x_px, simple_y_px_img, smoothingWindowSize);
                fprintf('  After smoothing (Window=%d): points = %d\n', smoothingWindowSize, length(smoothed_x_px)); 
            else
                smoothed_x_px = simple_x_px; 
                smoothed_y_px_img = simple_y_px_img;
                fprintf('  Smoothing skipped (too few points).\n'); 
            end
                                
            processedBoundaries{k} = [smoothed_y_px_img, smoothed_x_px]; % Store image coords (row, col) - OPEN loop
        else
             processedBoundaries{k} = [];
             fprintf('Boundary %d: Skipped (empty).\n', k);
        end
    end
end
