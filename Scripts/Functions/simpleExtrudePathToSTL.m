function simpleExtrudePathToSTL(path_2d, extrusion_distance, stl_filename, stl_file_format)
% simpleExtrudePathToSTL Extrudes a single 2D path to create a 3D STL file.
%
% Inputs:
%   path_2d          - Nx2 matrix of [x, y] coordinates defining the 2D path.
%                      It's assumed to be a single, closed, counter-clockwise (CCW)
%                      oriented path for the outer boundary.
%   extrusion_distance - Scalar, the height of the extrusion along the Z-axis.
%                      Must be positive.
%   stl_filename     - String, the name of the output STL file (e.g., 'myobject.stl').
%   stl_file_format  - (Optional) String, format of the STL file.
%                      Can be 'binary' (default) or 'text'.
%
% Example:
%   % Define a square path
%   square_path = [0 0; 1 0; 1 1; 0 1; 0 0]; % CCW order, explicitly closed
%   extrusion_height = 0.5;
%   output_file = 'extruded_square.stl';
%   simpleExtrudePathToSTL(square_path, extrusion_height, output_file, 'binary');
%   disp(['STL file ' output_file ' created.']);
%
%   % Define a circular path
%   theta = linspace(0, 2*pi, 50)'; % Column vector for theta
%   theta = theta(1:end-1); % Remove duplicate end point for polyshape
%   radius = 2;
%   circle_path = [radius * cos(theta), radius * sin(theta)];
%   simpleExtrudePathToSTL(circle_path, 1.0, 'extruded_circle.stl');


    % --- Input Validation ---
    if nargin < 3
        error('simpleExtrudePathToSTL:NotEnoughInputs', ...
              'At least 3 inputs are required: path_2d, extrusion_distance, stl_filename.');
    end
    if nargin < 4 || isempty(stl_file_format)
        stl_file_format = 'binary'; % Default to binary format
    end

    if ~ismatrix(path_2d) || size(path_2d,2) ~= 2 || size(path_2d,1) < 3
        error('simpleExtrudePathToSTL:InvalidPath', ...
              'Input ''path_2d'' must be an Nx2 matrix with at least 3 points.');
    end
    if ~isscalar(extrusion_distance) || ~isnumeric(extrusion_distance) || extrusion_distance <= 0
        error('simpleExtrudePathToSTL:InvalidExtrusion', ...
              'Input ''extrusion_distance'' must be a positive scalar number.');
    end
    if ~ischar(stl_filename) && ~isstring(stl_filename)
        error('simpleExtrudePathToSTL:InvalidFilename', ...
              'Input ''stl_filename'' must be a character array or string.');
    end
    if ~ismember(lower(stl_file_format), {'binary', 'text'})
        error('simpleExtrudePathToSTL:InvalidFormat', ...
              'Input ''stl_file_format'' must be either ''binary'' or ''text''.');
    end

    disp(['--- Generating STL file: ', stl_filename, ' ---']);

    % --- Prepare Polyshape from the 2D path ---
    % Polyshape handles self-intersections and can simplify the polygon.
    % It also ensures the vertices are ordered.
    try
        % Create polyshape. It's good practice to remove duplicate end points if the path is
        % given as explicitly closed (e.g. first and last point are identical).
        % Polyshape handles this, but being explicit can be clearer.
        if isequal(path_2d(1,:), path_2d(end,:)) && size(path_2d,1) > 1
            pgon_input_verts = path_2d(1:end-1, :);
        else
            pgon_input_verts = path_2d;
        end
        
        pgon = polyshape(pgon_input_verts(:,1), pgon_input_verts(:,2));
        
        % Optional: Simplify the polygon if it might have issues.
        % pgon = simplify(pgon, 'KeepCollinearPoints', false); % Example simplification
        
        if pgon.NumRegions == 0
            warning('simpleExtrudePathToSTL:NoRegions', ...
                    'The input path resulted in a polyshape with no regions. STL not generated.');
            return;
        elseif pgon.NumRegions > 1
             warning('simpleExtrudePathToSTL:MultipleRegions', ...
                    'The input path resulted in a polyshape with multiple regions. Extruding the largest region.');
             pgon = regions(pgon); % Get all regions
             % Find the largest region by area
             areas = area(pgon);
             [~, max_idx] = max(areas);
             pgon = pgon(max_idx);
        end
        if pgon.NumHoles > 0
            warning('simpleExtrudePathToSTL:PathHasHoles', ...
                    'The input path resulted in a polyshape with holes. Holes will also be extruded.');
        end

    catch ME_pgon
        warning('simpleExtrudePathToSTL:PolyshapeError', ...
                'Error creating polyshape from input path: %s. STL not generated.', ME_pgon.message);
        return;
    end

    % --- Get 2D Vertices and Triangulation for Top/Bottom Faces ---
    pgon_vertices_2d = pgon.Vertices; % These are the vertices of the (outer) boundary
    if size(pgon_vertices_2d,1) < 3
        warning('simpleExtrudePathToSTL:NotEnoughVerticesAfterPolyshape', ...
                'Polyshape resulted in fewer than 3 vertices. STL not generated.');
        return;
    end

    try
        TR = triangulation(pgon); % Triangulate the 2D polygon
        surface_faces_2d = TR.ConnectivityList; % Connectivity list for the 2D triangulation
    catch ME_tri
         warning('simpleExtrudePathToSTL:TriangulationError', ...
                'Error triangulating the 2D polyshape: %s. STL not generated.', ME_tri.message);
        return;
    end

    if isempty(surface_faces_2d)
        warning('simpleExtrudePathToSTL:NoFaces', ...
                'Triangulation of the 2D path yielded no faces. STL not generated.');
        return;
    end

    % --- Create 3D Vertices ---
    num_pgon_vertices = size(pgon_vertices_2d, 1);

    % Bottom vertices (Z = 0)
    bottom_vertices_3d = [pgon_vertices_2d, zeros(num_pgon_vertices, 1)];
    % Top vertices (Z = extrusion_distance)
    top_vertices_3d    = [pgon_vertices_2d, ones(num_pgon_vertices, 1) * extrusion_distance];

    % Combine all 3D vertices
    all_3d_vertices = [bottom_vertices_3d; top_vertices_3d];

    % --- Create 3D Faces ---
    % Top faces: Use original 2D face connectivity, offset by num_pgon_vertices
    % (Assumes triangulation(pgon) gives CCW faces when viewed from +Z)
    faces_top = surface_faces_2d + num_pgon_vertices;

    % Bottom faces: Flip the winding order of 2D faces for CCW when viewed from -Z
    faces_bottom = surface_faces_2d(:, [1 3 2]); % Swap 2nd and 3rd vertex

    % Side faces: Iterate along the boundary of the polygon
    faces_sides = zeros((num_pgon_vertices) * 2, 3); % Preallocate
    face_idx = 0;
    for k = 1:num_pgon_vertices
        idx_curr_bottom = k;
        idx_next_bottom = mod(k, num_pgon_vertices) + 1; % Next vertex, wraps around (e.g., N -> 1)

        idx_curr_top = k + num_pgon_vertices;
        idx_next_top = mod(k, num_pgon_vertices) + 1 + num_pgon_vertices;

        % Create two triangles for each side segment, ensuring CCW order from outside
        faces_sides(face_idx + 1, :) = [idx_curr_bottom, idx_next_bottom, idx_curr_top];
        faces_sides(face_idx + 2, :) = [idx_next_bottom, idx_next_top, idx_curr_top];
        face_idx = face_idx + 2;
    end

    % Combine all faces
    all_3d_faces = [faces_top; faces_bottom; faces_sides];

    % --- Write to STL File ---
    try
        final_triangulation = triangulation(all_3d_faces, all_3d_vertices);
        stlwrite(final_triangulation, stl_filename, stl_file_format);
        disp(['Successfully wrote STL file: ', stl_filename]);
    catch ME_stlwrite
        warning('simpleExtrudePathToSTL:StlWriteError', ...
                'Error writing STL file: %s.', ME_stlwrite.message);
    end
end
