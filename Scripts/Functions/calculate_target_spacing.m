function target_spacing = calculate_target_spacing(pathPoints, minSegmentLengthToleranceSTL)
% calculate_target_spacing: Calculates the target spacing for resampling
% based on the minimum non-zero segment length in the path.
% Inputs:
%   pathPoints - Nx2 matrix of [X,Y] coordinates.
%   minSegmentLengthToleranceSTL - Scalar, a fallback minimum if all segments are too short or path is too short.
% Output:
%   target_spacing - Scalar, the calculated target spacing.

    if size(pathPoints, 1) < 2
        target_spacing = minSegmentLengthToleranceSTL; % Not enough points to calculate
        % fprintf('DEBUG: calculate_target_spacing - Path too short, using tolerance: %.4f\n', target_spacing);
        return;
    end

    diffs = diff(pathPoints, 1, 1);
    segment_lengths = sqrt(sum(diffs.^2, 2));
    
    % Filter out zero-length segments before taking the minimum
    valid_segment_lengths = segment_lengths(segment_lengths > eps); % eps is a small positive number
    
    if isempty(valid_segment_lengths)
        min_dist = []; % No valid non-zero segments
    else
        min_dist = min(valid_segment_lengths);
    end
    
    if isempty(min_dist) || min_dist < minSegmentLengthToleranceSTL
        target_spacing = minSegmentLengthToleranceSTL; 
        % fprintf('DEBUG: calculate_target_spacing - Min_dist (%.4f) too small or empty, using tolerance: %.4f\n', M_IIF(isempty(min_dist),NaN,min_dist), target_spacing);
    else
        target_spacing = min_dist;
        % fprintf('DEBUG: calculate_target_spacing - Using calculated min_dist: %.4f\n', target_spacing);
    end
end
