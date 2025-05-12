function [x_simplified, y_simplified] = simplify_boundary_custom(x_in, y_in)
% simplify_boundary_custom: Removes consecutive duplicate points from a boundary.
    if numel(x_in) < 2
        x_simplified = x_in; 
        y_simplified = y_in; 
        return; 
    end
    x_in_col = x_in(:); y_in_col = y_in(:);
    keep_indices = [true; (diff(x_in_col) ~= 0) | (diff(y_in_col) ~= 0)];
    x_simplified = x_in_col(keep_indices);
    y_simplified = y_in_col(keep_indices);
end
