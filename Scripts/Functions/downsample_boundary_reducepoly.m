function [x_downsampled, y_downsampled] = downsample_boundary_reducepoly(x_in, y_in, tolerance)
% downsample_boundary_reducepoly: Downsamples boundary using reducepoly.
    x_in_col = x_in(:);
    y_in_col = y_in(:);
    if (~license('test', 'MAP_Toolbox') && ~license('test','Mapping_Toolbox'))
        x_downsampled = x_in_col;
        y_downsampled = y_in_col;
        if tolerance > 0 
             disp('Mapping Toolbox (for reducepoly) not found. Downsampling skipped.');
        end
        return;
    end
    if isempty(x_in_col) || numel(x_in_col) < 3 
        x_downsampled = x_in_col;
        y_downsampled = y_in_col;
        return;
    end
    
    xy_in_matrix = [x_in_col, y_in_col];
    xy_reduced_matrix = reducepoly(xy_in_matrix, tolerance); 
    
    if ~isempty(xy_reduced_matrix) && size(xy_reduced_matrix, 2) == 2
        x_downsampled = xy_reduced_matrix(:,1);
        y_downsampled = xy_reduced_matrix(:,2);
    else
        x_downsampled = x_in_col; 
        y_downsampled = y_in_col;
    end
end
