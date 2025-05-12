function intersects = check_self_intersection_custom(pathData)
% check_self_intersection_custom: Checks if any non-adjacent segments in the path intersect.
% pathData: Nx2 matrix of [X, Y] coordinates (open loop).
    n = size(pathData, 1);
    intersects = false;
    if n < 4
        return; % Need at least 4 points for a potential intersection
    end
    
    % Iterate through all pairs of non-adjacent segments
    for i = 1:(n-1) % First segment is from point i to i+1
        p1 = pathData(i,:);
        p2 = pathData(i+1,:);
        
        for j = (i+2):(n-1) % Second segment is from point j to j+1
            % Skip checking segment i against segment i+1 (adjacent)
            % Also skip checking the last segment against the first for open loop
            if j+1 == i % This condition should not be met due to loop bounds
                continue;
            end
             % Skip checking segment i against segment j if j is i+1 (adjacent)
             if j == i+1
                 continue;
             end

            p3 = pathData(j,:);
            p4 = pathData(j+1,:);
            
            if segments_intersect(p1, p2, p3, p4)
                fprintf('      Intersection found between segment %d-%d and segment %d-%d\n', i, i+1, j, j+1); % DEBUG
                intersects = true;
                return; % Found an intersection, no need to check further
            end
        end
    end
end
