function [x_out, y_out] = force_orientation_custom(x_in, y_cartesian_in, target_is_cw) % Handles open loop
% force_orientation_custom: Forces a polygon to a specific orientation.
    if numel(x_in) < 3 
        x_out = x_in; y_out = y_cartesian_in;
        return;
    end
    current_is_cw = is_clockwise_custom(x_in, y_cartesian_in); 
    if current_is_cw ~= target_is_cw
        x_out = flipud(x_in(:)); % Flip the open loop
        y_out = flipud(y_cartesian_in(:));
    else
        x_out = x_in(:); 
        y_out = y_cartesian_in(:); 
    end
end
