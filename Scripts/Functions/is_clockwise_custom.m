function is_cw = is_clockwise_custom(x_coords, y_cartesian_coords) % Handles open or closed
% is_clockwise_custom: Determines if a polygon is clockwise.
    if numel(x_coords) < 3
        is_cw = false; 
        return; 
    end 
    xf = x_coords(:);
    yf = y_cartesian_coords(:);
    % Close loop for calculation if it's open
    xf_closed = [xf; xf(1)];
    yf_closed = [yf; yf(1)];
    
    if numel(xf_closed) <= 3 % After closing, still need >3 unique points for a polygon
        is_cw = false; 
        return; 
    end 
    area = 0;
    for i = 1:(length(xf_closed)-1) 
        area = area + (xf_closed(i) * yf_closed(i+1)) - (xf_closed(i+1) * yf_closed(i));
    end
    area = area / 2;
    is_cw = area < 0; 
end
