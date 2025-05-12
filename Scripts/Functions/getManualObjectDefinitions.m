function manualObjectDefs = getManualObjectDefinitions(numTotalBoundaries)
% getManualObjectDefinitions: Handles user input for object definitions.
% Input:
%   numTotalBoundaries - Total number of boundaries found by bwboundaries.
% Output:
%   manualObjectDefs - Cell array of structs defining each object.

    disp('--- Manual Object and Hole Definition ---');
    manualObjectDefs = {};
    numUserDefinedObjectsStr = input('Enter the number of distinct objects (mesh groups) you want to define: ', 's');
    numUserDefinedObjects = str2double(numUserDefinedObjectsStr);
    
    if isnan(numUserDefinedObjects) || numUserDefinedObjects < 0 || floor(numUserDefinedObjects) ~= numUserDefinedObjects
        error('Invalid number of objects. Please enter a non-negative integer.');
    end

    for i = 1:numUserDefinedObjects
        fprintf('Defining Object %d:\n', i);
        validOuter = false; outerBoundaryIndex = -1;
        while ~validOuter
            outerBoundaryIndexStr = input(sprintf('  Enter the boundary index for the OUTER contour of object %d (from Figure 1): ', i), 's');
            outerBoundaryIndex = str2double(outerBoundaryIndexStr);
            if ~isnan(outerBoundaryIndex) && outerBoundaryIndex >= 1 && outerBoundaryIndex <= numTotalBoundaries
                validOuter = true;
            else
                fprintf('  Invalid index. Must be between 1 and %d.\n', numTotalBoundaries);
            end
        end
        
        validHoles = false; holeBoundaryIndices = [];
        while ~validHoles
            holeBoundaryIndicesStr = input(sprintf('  Enter boundary indices for HOLES in object %d (e.g., [2 3], or [] for none): ', i), 's');
            try
                if isempty(strtrim(holeBoundaryIndicesStr)) || strcmp(strtrim(holeBoundaryIndicesStr), '[]')
                    holeBoundaryIndices = []; 
                else
                    holeBoundaryIndices = str2num(holeBoundaryIndicesStr); %#ok<ST2NM>
                end
                if isempty(holeBoundaryIndices) || ...
                   (isvector(holeBoundaryIndices) && all(holeBoundaryIndices >= 1) && ...
                    all(holeBoundaryIndices <= numTotalBoundaries) && all(holeBoundaryIndices ~= outerBoundaryIndex) && ...
                    all(floor(holeBoundaryIndices) == holeBoundaryIndices)) 
                    validHoles = true;
                else
                    fprintf('  Invalid hole indices. Ensure valid integers, range [1 %d], distinct from outer %d.\n', numTotalBoundaries, outerBoundaryIndex);
                end
            catch ME_eval
                fprintf('  Invalid input format for hole indices. Use MATLAB array format e.g. [2 3] or []. Error: %s\n', ME_eval.message);
            end
        end
        manualObjectDefs{end+1} = struct('outerBoundaryIndex', outerBoundaryIndex, 'holeBoundaryIndices', holeBoundaryIndices);
    end
    disp('--- Manual definition complete. ---');
    if isempty(manualObjectDefs) && numUserDefinedObjects > 0
         error('No objects defined manually, but a number > 0 was specified. Stopping.');
    elseif isempty(manualObjectDefs) && numUserDefinedObjects == 0
        disp('No objects defined. No Simscape data or STL files will be generated.');
    end
end
