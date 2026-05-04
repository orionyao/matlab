function EnrollFace(personName)
% EnrollFace
% Enroll one resident and automatically retrain the face model.

scriptDir = fileparts(mfilename('fullpath'));
if ~isempty(scriptDir)
    addpath(scriptDir);
    addpath(fileparts(scriptDir));
    cd(scriptDir);
end

if nargin < 1 || strlength(string(personName)) == 0
    personName = input('Enter person name to enroll: ', 's');
end

FaceAccessControl("enroll", string(personName));
end
