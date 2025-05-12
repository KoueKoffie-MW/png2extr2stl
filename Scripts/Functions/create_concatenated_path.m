function [concatenatedPath, outer_part1, outer_part2, processedHoles] = create_concatenated_path(outer_loop, hole_loops, splitMethod, fallbackXMidRange)
% create_concatenated_path: Creates a continuous path with bridges.
% outer_loop: Nx2 matrix [X Y] for outer boundary (CCW, open)
% hole_loops: Cell array of Mx2 matrices [X Y] for holes (CW, open)
% splitMethod: 'minY', 'xMid', or 'minAvgDist'
% fallbackXMidRange: Percentage used only if splitMethod is 'xMid'
    
    concatenatedPath = [];
    outer_part1 = [];
    outer_part2 = [];
    processedHoles = {};

    if isempty(outer_loop) || size(outer_loop,1) < 3
        return; % Cannot process
    end

    % Find split point on the outer loop based on method
    if strcmpi(splitMethod, 'minY')
        [~, split_idx] = min(outer_loop(:,2)); % Find index of min Y
    elseif strcmpi(splitMethod, 'xMid')
        minX = min(outer_loop(:,1));
        maxX = max(outer_loop(:,1));
        midX = (minX + maxX) / 2;
        xWidth = maxX - minX;
        if xWidth < eps
             warning('Outer loop X-width is near zero. Reverting to min Y split for xMid.');
             [~, split_idx] = min(outer_loop(:,2));
        else
            searchMinX = midX - (xWidth * fallbackXMidRange / 2);
            searchMaxX = midX + (xWidth * fallbackXMidRange / 2);
            indices_in_range = find(outer_loop(:,1) >= searchMinX & outer_loop(:,1) <= searchMaxX);
            if isempty(indices_in_range)
                warning('Fallback split method: No points found in X midpoint range. Reverting to min Y split.');
                [~, split_idx] = min(outer_loop(:,2));
            else
                [~, min_y_idx_in_subset] = min(outer_loop(indices_in_range, 2));
                split_idx = indices_in_range(min_y_idx_in_subset);
            end
        end
    elseif strcmpi(splitMethod, 'minAvgDist')
         if isempty(hole_loops) % No holes, split point doesn't matter much
             [~, split_idx] = min(outer_loop(:,2)); % Default to min Y
         else
             avg_min_dists = zeros(size(outer_loop, 1), 1);
             for i = 1:size(outer_loop, 1)
                 outer_pt = outer_loop(i,:);
                 min_dists_to_holes = zeros(1, length(hole_loops));
                 for h_idx = 1:length(hole_loops)
                     current_hole_loop = hole_loops{h_idx}; % Renamed to avoid conflict
                     if isempty(current_hole_loop), min_dists_to_holes(h_idx) = Inf; continue; end % Handle empty holes
                     distances = sqrt(sum((current_hole_loop - outer_pt).^2, 2));
                     min_dists_to_holes(h_idx) = min(distances);
                 end
                 avg_min_dists(i) = mean(min_dists_to_holes);
             end
             [~, split_idx] = min(avg_min_dists);
         end
    else
        error('Invalid splitMethod specified.');
    end
        
    outer_part1 = outer_loop(1:split_idx, :);
    outer_part2 = outer_loop(split_idx+1:end, :); 
    
    concatenatedPath = [concatenatedPath; outer_part1];
    last_outer_point = outer_part1(end,:); 

    % Process Hole Boundaries
    for h_idx = 1:length(hole_loops)
        current_hole_loop = hole_loops{h_idx}; % Renamed to avoid conflict
        if isempty(current_hole_loop) || size(current_hole_loop,1) < 3 
            continue; % Skip invalid holes
        end

        % Find hole start point closest to outer split point
        hole_start_idx = find_closest_point_index(last_outer_point, current_hole_loop);
        
        shifted_hole_loop = circshift(current_hole_loop, [-(hole_start_idx-1), 0]);
        hole_entry_point = shifted_hole_loop(1,:); 

        % Add bridge: outer split point -> hole entry point
        concatenatedPath = [concatenatedPath; hole_entry_point];
        % Add hole loop points
        concatenatedPath = [concatenatedPath; shifted_hole_loop];
        % Add bridge back: hole entry point -> outer split point
        concatenatedPath = [concatenatedPath; hole_entry_point]; 
        concatenatedPath = [concatenatedPath; last_outer_point]; 

        processedHoles{end+1} = shifted_hole_loop; 
    end
        
    % Add the second part of the outer loop
    concatenatedPath = [concatenatedPath; outer_part2];
end
