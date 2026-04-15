function OutputName = Recognition(TestImage, m, A, Eigenfaces)


ProjectedImages = [];
Train_Number = size(Eigenfaces,2);
for i = 1 : Train_Number
    temp = Eigenfaces'*A(:,i); %eProject each sample onto the feature space.
    ProjectedImages = [ProjectedImages temp]; 
end

% Features are extracted from the test face database.
InputImage = imread(TestImage);
temp = InputImage(:,:,1);

[irow icol] = size(temp);
InImage = reshape(temp',irow*icol,1);
Difference = double(InImage)-m; 
ProjectedTestImage = Eigenfaces'*Difference; % Project the sample to be tested onto the feature space.

% The matching face is obtained by minimizing the Euclidean distance.


Euc_dist = [];
for i = 1 : Train_Number
    q = ProjectedImages(:,i);
    temp = ( norm( ProjectedTestImage - q ) )^2;
    Euc_dist = [Euc_dist temp];
end
%Select the face with the minimum Euclidean distance
[Euc_dist_min , Recognized_index] = min(Euc_dist);
%Obtain the digital code of the face
OutputName = strcat(int2str(Recognized_index),'.jpg');


