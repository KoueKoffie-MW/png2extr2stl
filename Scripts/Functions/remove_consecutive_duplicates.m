function pathOut = remove_consecutive_duplicates(pathIn)
% remove_consecutive_duplicates: Removes consecutive duplicate points from a path.
    if size(pathIn, 1) < 2
        pathOut = pathIn;
        return;
    end
    keep_mask = [true; any(diff(pathIn) ~= 0, 2)];
    pathOut = pathIn(keep_mask,:);
end
