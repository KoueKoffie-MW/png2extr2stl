function [x_smoothed_final_middle, y_smoothed_final_middle] = smooth_boundary_fwd_bwd_custom(x_in, y_in, window)
% smooth_boundary_fwd_bwd_custom: Smooths boundary coordinates using a 
% two-pass moving average on a tripled version of the input line to reduce 
% endpoint effects for open polylines.
% Inputs:
%   x_in, y_in - Column vectors of coordinates for the open polyline.
%   window     - Scalar, window size for the 'movmean' filter.
% Outputs:
%   x_smoothed_final_middle, y_smoothed_final_middle - Smoothed coordinates 
%                                                      of the original middle section.

    num_original_points = numel(x_in);

    % Check if smoothing is feasible or if Signal Processing Toolbox is available
    if num_original_points < 3 || window < 3 || num_original_points < window || (~license('test','Signal_Toolbox') && ~license('test','Signal_Processing_Toolbox'))
        x_smoothed_final_middle = x_in;
        y_smoothed_final_middle = y_in;
        if num_original_points >= window && (~license('test','Signal_Toolbox') && ~license('test','Signal_Processing_Toolbox'))
             disp('Signal Processing Toolbox (for smoothdata) not found. Smoothing skipped.');
        elseif num_original_points < 3
            % disp('Too few points (<3) for smoothing. Smoothing skipped.'); % Optional: more verbose
        elseif window < 3
            % disp('Smoothing window is too small (<3). Smoothing skipped.'); % Optional
        else
            % disp('Not enough points for the given smoothing window. Smoothing skipped.'); % Optional
        end
        return;
    end
    
    x_in_col = x_in(:); 
    y_in_col = y_in(:);
    
    % Create the tripled line: [P; P; P]
    % This helps to mitigate edge effects when smoothing the "middle" P.
    x_tripled = [x_in_col; x_in_col; x_in_col];
    y_tripled = [y_in_col; y_in_col; y_in_col];
    
    % Forward pass smoothing on the tripled line
    x_smoothed_fwd_tripled = smoothdata(x_tripled, 'movmean', window);
    y_smoothed_fwd_tripled = smoothdata(y_tripled, 'movmean', window);
    
    % Backward pass smoothing on the tripled line
    x_smoothed_bwd_tripled = flipud(smoothdata(flipud(x_smoothed_fwd_tripled), 'movmean', window));
    y_smoothed_bwd_tripled = flipud(smoothdata(flipud(y_smoothed_fwd_tripled), 'movmean', window));
    
    % Extract the middle section, which corresponds to the smoothed original line
    % The original line was the second block in the tripled line.
    start_index_middle = num_original_points + 1;
    end_index_middle = 2 * num_original_points;
    
    x_smoothed_final_middle = x_smoothed_bwd_tripled(start_index_middle:end_index_middle);
    y_smoothed_final_middle = y_smoothed_bwd_tripled(start_index_middle:end_index_middle);
    
    % Ensure the output has the same number of points as the input if something went wrong with indexing
    if numel(x_smoothed_final_middle) ~= num_original_points
        warning('Mismatch in point count after tripled-line smoothing. Returning original unsmoothed data.');
        x_smoothed_final_middle = x_in;
        y_smoothed_final_middle = y_in;
    end
end
