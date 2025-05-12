function displayInitialBoundaries(figureHandle, finalBinaryMask, processedBoundaries, B_raw)
% displayInitialBoundaries: Displays the initial, preprocessed boundaries.
% Inputs:
%   figureHandle - Handle to the figure to plot on.
%   finalBinaryMask - The binary mask (for background and size).
%   processedBoundaries - Cell array of preprocessed, open boundaries.
%   B_raw - Original cell array from bwboundaries (for count).

    figure(figureHandle); 
    imshow(finalBinaryMask); 
    title({'Review Boundaries, Indices, and Original Orientations (Preprocessed)'; sprintf('%d Total Contours Found', length(B_raw))}); 
    hold on;
    
    if ~isempty(processedBoundaries)
        colors = lines(length(processedBoundaries)); 
        for k = 1:length(processedBoundaries)
            boundary_data = processedBoundaries{k};
            if ~isempty(boundary_data)
                processed_x_px = boundary_data(:,2);
                processed_y_px_img = boundary_data(:,1);

                if length(processed_x_px) >= 3 
                    cartesian_y_coords = size(finalBinaryMask,1) - processed_y_px_img + 1; 
                    is_cw = is_clockwise_custom(processed_x_px, cartesian_y_coords); 
                    orientation_str = sprintf('(Original: %s)', M_IIF(is_cw, 'CW', 'CCW'));
                else
                    orientation_str = '(Too short for orient.)';
                end
                
                plot(processed_x_px, processed_y_px_img, 'Color', colors(k,:), 'LineWidth', 1.5); 
                text(processed_x_px(1)+0.5, processed_y_px_img(1)+0.5, sprintf('%d %s', k, orientation_str), ...
                     'Color', colors(k,:), 'FontSize', 8, ...
                     'VerticalAlignment', 'bottom', 'HorizontalAlignment', 'left', ...
                     'BackgroundColor', 'w', 'EdgeColor', 'k', 'Margin', 1);
            end
        end
        disp(['Plotted ', num2str(length(processedBoundaries)), ' total contours (preprocessed) with their original orientations. Review the figure.']);
    else
        title(figureHandle.CurrentAxes, 'Final Binary Mask (No boundaries found by bwboundaries)');
        disp('No boundaries found by bwboundaries to process.');
    end
    hold off;
end
