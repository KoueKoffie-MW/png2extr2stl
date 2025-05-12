function [x_downsampled, y_downsampled] = downsample_boundary_windowed_curvature(x_in, y_in, window_size, cum_angle_threshold_degrees)
% downsample_boundary_windowed_curvature: Downsamples based on cumulative curvature in a window.
    num_pts = numel(x_in);
    if num_pts < 3 || cum_angle_threshold_degrees <= 0 || mod(window_size,2) == 0 || window_size < 3
        x_downsampled = x_in;
        y_downsampled = y_in;
        return;
    end
    
    cum_angle_threshold_rad = deg2rad(cum_angle_threshold_degrees);
    half_window = floor(window_size / 2);
    keep_mask = false(num_pts, 1);
    keep_mask(1) = true; 
    keep_mask(end) = true; 
    x_in_col = x_in(:);
    y_in_col = y_in(:);
    angle_deviations_rad = zeros(num_pts, 1); 

    for i = 2:(num_pts - 1)
        p_prev = [x_in_col(i-1), y_in_col(i-1)];
        p_curr = [x_in_col(i),   y_in_col(i)];
        p_next = [x_in_col(i+1), y_in_col(i+1)];
        v_prev = p_curr - p_prev;
        v_next = p_next - p_curr;
        norm_v_prev = norm(v_prev);
        norm_v_next = norm(v_next);
        if norm_v_prev > eps && norm_v_next > eps 
            v_prev_norm = v_prev / norm_v_prev;
            v_next_norm = v_next / norm_v_next;
            cos_angle = dot(v_prev_norm, v_next_norm);
            angle_deviations_rad(i) = acos(max(-1, min(1, cos_angle))); 
        else
            angle_deviations_rad(i) = pi; 
        end
    end

    padded_deviations = [zeros(half_window, 1); abs(angle_deviations_rad); zeros(half_window, 1)];
    window_filter = ones(window_size, 1);
    cumulative_deviation_sum = conv(padded_deviations, window_filter, 'valid'); 

    for i = (1+half_window):(num_pts-half_window) 
         center_point_idx = i; 
         if cumulative_deviation_sum(center_point_idx) > cum_angle_threshold_rad
             keep_mask(center_point_idx) = true;
         end
    end
    
    keep_mask(2:half_window) = true; 
    keep_mask((num_pts-half_window+1):(num_pts-1)) = true;

    x_downsampled = x_in_col(keep_mask);
    y_downsampled = y_in_col(keep_mask);
end
