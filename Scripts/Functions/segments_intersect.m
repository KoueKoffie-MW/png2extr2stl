function intersect = segments_intersect(p1, p2, p3, p4)
% segments_intersect: Checks if line segment p1p2 intersects line segment p3p4.
% Uses orientation test based on cross products.
% Excludes intersections ONLY at endpoints.
    
    % Calculate orientations
    o1 = orientation(p1, p2, p3);
    o2 = orientation(p1, p2, p4);
    o3 = orientation(p3, p4, p1);
    o4 = orientation(p3, p4, p2);
    
    % General case: segments cross each other (strict intersection)
    if o1 ~= 0 && o2 ~= 0 && o3 ~= 0 && o4 ~= 0 && o1 ~= o2 && o3 ~= o4
        intersect = true;
        return;
    end
    
    % Special Cases (Collinear points) - Check for overlap excluding endpoints
    % Check if p3 lies strictly between p1 and p2
    if o1 == 0 && on_segment(p1, p3, p2) && ~isequal(p3,p1) && ~isequal(p3,p2), intersect = true; return; end
    % Check if p4 lies strictly between p1 and p2
    if o2 == 0 && on_segment(p1, p4, p2) && ~isequal(p4,p1) && ~isequal(p4,p2), intersect = true; return; end
    % Check if p1 lies strictly between p3 and p4
    if o3 == 0 && on_segment(p3, p1, p4) && ~isequal(p1,p3) && ~isequal(p1,p4), intersect = true; return; end
    % Check if p2 lies strictly between p3 and p4
    if o4 == 0 && on_segment(p3, p2, p4) && ~isequal(p2,p3) && ~isequal(p2,p4), intersect = true; return; end
    
    intersect = false; % Doesn't intersect (or only intersects at endpoints)
end
