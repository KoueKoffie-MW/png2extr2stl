function [x_downsampled, y_downsampled] = downsample_boundary_curvature(x_in, y_in, angle_threshold_degrees)
% downsample_boundary_curvature: Downsamples boundary based on angle change.
    num_pts = numel(x_in);
    if num_pts < 3 || angle_threshold_degrees <= 0 
        x_downsampled = x_in;
        y_downsampled = y_in;
        return;
    end
    
    angle_threshold_rad = deg2rad(angle_threshold_degrees);
    keep_mask = false(num_pts, 1);
    keep_mask(1) = true; 
    x_in_col = x_in(:);
    y_in_col = y_in(:);
    
    % printed_angles_count = 0; % For debugging
    % max_angles_to_print_debug = 5; % For debugging

    for i = 2:(num_pts - 1)
        p_prev = [x_in_col(i-1), y_in_col(i-1)];
        p_curr = [x_in_col(i),   y_in_col(i)];
        p_next = [x_in_col(i+1), y_in_col(i+1)];
        
        v_prev = p_curr - p_prev;
        v_next = p_next - p_curr;
        norm_v_prev = norm(v_prev);
        norm_v_next = norm(v_next);
        
        if norm_v_prev < eps || norm_v_next < eps 
            keep_mask(i) = true; 
            continue;
        end
        
        v_prev_norm = v_prev / norm_v_prev;
        v_next_norm = v_next / norm_v_next;
        cos_angle = dot(v_prev_norm, v_next_norm);
        angle_deviation_rad = acos(max(-1, min(1, cos_angle))); 
        
        % if printed_angles_count < max_angles_to_print_debug
        %      fprintf('    Point %d: Angle Deviation = %.2f deg\n', i, rad2deg(angle_deviation_rad));
        %      printed_angles_count = printed_angles_count + 1;
        % end

        if angle_deviation_rad > angle_threshold_rad
            keep_mask(i) = true;
        end
    end
    keep_mask(end) = true; 
    
    x_downsampled = x_in_col(keep_mask);
    y_downsampled = y_in_col(keep_mask);
end
