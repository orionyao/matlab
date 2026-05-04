% StartFaceRecognition
% Boot the facial-recognition service and wait for bridge triggers.

scriptDir = fileparts(mfilename('fullpath'));
if ~isempty(scriptDir)
    cd(scriptDir);
end

FaceAccessControl("recognize");
