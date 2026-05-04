function DeleteFace(personName)
% DeleteFace
% Delete one resident and retrain the face model when needed.

scriptDir = fileparts(mfilename('fullpath'));
if ~isempty(scriptDir)
    addpath(scriptDir);
    addpath(fileparts(scriptDir));
    cd(scriptDir);
end

if nargin < 1 || strlength(string(personName)) == 0
    personName = input('Enter person name to delete: ', 's');
end

FaceAccessControl("delete", string(personName));
end
