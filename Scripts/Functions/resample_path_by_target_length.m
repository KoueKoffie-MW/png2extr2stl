function resampledPath = resample_path_by_target_length(originalPath, targetSpacing)
% resample_path_by_target_length: Resamples a 2D path to have segments
% approximately equal to targetSpacing. Shorter segments are kept.
% Longer segments are subdivided. Original vertices are preserved.
% Inputs:
%   originalPath - Nx2 matrix of [X, Y] coordinates (open loop).
%   targetSpacing - Scalar, the desired approximate length for new segments.
% Output:
%   resampledPath - Mx2 matrix of resampled [X, Y] coordinates.

    if isempty(originalPath) || size(originalPath,1) < 2 || targetSpacing <= eps
        resampledPath = originalPath;
        return;
    end

    resampledPath = originalPath(1,:); % Start with the first point

    for i = 1:(size(originalPath, 1) - 1)
        p1 = originalPath(i,:);
        p2 = originalPath(i+1,:);
        
        segmentVector = p2 - p1;
        segmentLength = norm(segmentVector);
        
        if segmentLength > targetSpacing
            % Subdivide this segment
            numSubSegments = ceil(segmentLength / targetSpacing); % Number of new, smaller segments
            unitVector = segmentVector / segmentLength; % Direction of the segment
            
            for j = 1:(numSubSegments - 1) % Insert points between p1 and p2
                newPoint = p1 + j * (segmentLength / numSubSegments) * unitVector;
                resampledPath = [resampledPath; newPoint]; %#ok<AGROW>
            end
        end
        resampledPath = [resampledPath; p2]; %#ok<AGROW> % Always add the original next point
    end
    
    % Remove consecutive duplicates that might have been introduced
    if size(resampledPath,1) >= 2
        resampledPath = remove_consecutive_duplicates(resampledPath);
    end
end
