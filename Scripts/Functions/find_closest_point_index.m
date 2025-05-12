function idx = find_closest_point_index(point, loop_points)
% find_closest_point_index: Finds the index of the closest point in a list.
    distances = sum((loop_points - point).^2, 2); % Squared Euclidean distance
    [~, idx] = min(distances);
end
