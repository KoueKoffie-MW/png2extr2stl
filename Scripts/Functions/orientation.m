function val = orientation(p, q, r)
% orientation: Determines orientation of ordered triplet (p, q, r).
% 0 --> p, q and r are collinear
% 1 --> Clockwise
% -1 --> Counterclockwise (using standard math convention)
    val = sign((q(2) - p(2)) * (r(1) - q(1)) - ...
               (q(1) - p(1)) * (r(2) - q(2)));
end
