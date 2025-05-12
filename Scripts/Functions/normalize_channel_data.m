function normalized_data = normalize_channel_data(channel_data)
% normalize_channel_data: Normalizes data to [0, 1] based on its original class type.
    if isa(channel_data, 'uint8')
        normalized_data = double(channel_data) / 255.0;
    elseif isa(channel_data, 'uint16')
        normalized_data = double(channel_data) / 65535.0;
    elseif isa(channel_data, 'logical')
        normalized_data = double(channel_data); % Already 0 or 1
    elseif isfloat(channel_data) % single or double
        % Check if it looks like 0-255 range float
        if any(channel_data(:) > 1.0) && all(channel_data(:) <= 255.0) && all(channel_data(:) >= 0.0)
             normalized_data = double(channel_data) / 255.0;
        else % Assume it's already 0-1 or some other float range
             normalized_data = double(channel_data);
        end
    else % Other integer types? (less common for images)
        try
            normalized_data = double(channel_data) / double(intmax(class(channel_data)));
        catch
            warning('Unsupported image data type for normalization: %s. Attempting direct conversion to double.', class(channel_data));
            normalized_data = double(channel_data); % Fallback
        end
    end
    % Ensure output is double for calculations
    normalized_data = double(normalized_data);
end
