function [x_downsampled, y_downsampled] = downsample_boundary_nth_point(x_in, y_in, step, keep_buffer)
% downsample_boundary_nth_point: Keeps every 'step'-th point, with buffers.
    num_pts = numel(x_in);
    actual_keep_buffer = min(keep_buffer, floor(num_pts / 2)); 
    if actual_keep_buffer < 1 && num_pts > 0 
        actual_keep_buffer = 1;
    end
    
    if step <= 1 || num_pts <= (2 * actual_keep_buffer) 
        x_downsampled = x_in;
        y_downsampled = y_in;
        return;
    end

    x_in_col = x_in(:);
    y_in_col = y_in(:);
    keep_indices = [];
    keep_indices = [keep_indices; (1:actual_keep_buffer)'];
    middle_start_idx = actual_keep_buffer + 1;
    middle_end_idx = num_pts - actual_keep_buffer;
    if middle_start_idx <= middle_end_idx
        nth_indices = (middle_start_idx:step:middle_end_idx)';
        keep_indices = [keep_indices; nth_indices];
    end
    keep_indices = [keep_indices; ((num_pts - actual_keep_buffer + 1):num_pts)'];
    keep_indices = unique(keep_indices);
    x_downsampled = x_in_col(keep_indices);
    y_downsampled = y_in_col(keep_indices);
end
