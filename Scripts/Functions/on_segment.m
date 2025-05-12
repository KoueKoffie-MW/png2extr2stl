function on = on_segment(p, q, r)
% on_segment: Checks if point q lies on line segment pr.
    on = (q(1) <= max(p(1), r(1)) + eps && q(1) >= min(p(1), r(1)) - eps && ...
          q(2) <= max(p(2), r(2)) + eps && q(2) >= min(p(2), r(2)) - eps);
end
