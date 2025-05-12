function result = M_IIF(condition, true_val, false_val)
% M_IIF: Inline If-statement.
    if condition
        result = true_val;
    else
        result = false_val;
    end
end
